/*
 * TestSSL.m
 * Test LibreSSL connectivity directly
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o TestSSL TestSSL.m
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <netdb.h>
#import <unistd.h>
#include <tls.h>

void testLibreSSLDirect(const char *hostname, int port) {
    NSLog(@"\n=== Testing LibreSSL Direct Connection ===");
    NSLog(@"Host: %s:%d", hostname, port);
    
    // Initialize LibreSSL
    NSLog(@"Initializing LibreSSL...");
    if (tls_init() != 0) {
        NSLog(@"ERROR: tls_init() failed");
        return;
    }
    NSLog(@"LibreSSL initialized successfully");
    
    // Create socket
    NSLog(@"Creating socket...");
    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0) {
        NSLog(@"ERROR: socket() failed: %s", strerror(errno));
        return;
    }
    NSLog(@"Socket created: %d", sock);
    
    // Resolve hostname
    NSLog(@"Resolving hostname: %s", hostname);
    struct hostent *server = gethostbyname(hostname);
    if (server == NULL) {
        NSLog(@"ERROR: gethostbyname() failed: %s", hstrerror(h_errno));
        close(sock);
        return;
    }
    
    char ip_str[INET_ADDRSTRLEN];
    inet_ntop(AF_INET, server->h_addr, ip_str, INET_ADDRSTRLEN);
    NSLog(@"Resolved to IP: %s", ip_str);
    
    // Connect
    struct sockaddr_in serv_addr;
    memset(&serv_addr, 0, sizeof(serv_addr));
    serv_addr.sin_family = AF_INET;
    memcpy(&serv_addr.sin_addr.s_addr, server->h_addr, server->h_length);
    serv_addr.sin_port = htons(port);
    
    NSLog(@"Connecting to %s:%d...", ip_str, port);
    if (connect(sock, (struct sockaddr *)&serv_addr, sizeof(serv_addr)) < 0) {
        NSLog(@"ERROR: connect() failed: %s", strerror(errno));
        close(sock);
        return;
    }
    NSLog(@"TCP connection established");
    
    // Create TLS context
    NSLog(@"Creating TLS context...");
    struct tls_config *config = tls_config_new();
    if (config == NULL) {
        NSLog(@"ERROR: tls_config_new() failed");
        close(sock);
        return;
    }
    NSLog(@"TLS config created");
    
    // Configure TLS
    NSLog(@"Configuring TLS...");
    
    // For testing - try with and without verification
    tls_config_insecure_noverifycert(config);
    tls_config_insecure_noverifyname(config);
    NSLog(@"TLS configured (certificate verification disabled for testing)");
    
    // Set protocols - try to use TLS 1.0 for compatibility
    if (tls_config_set_protocols(config, TLS_PROTOCOL_TLSv1_0 | TLS_PROTOCOL_TLSv1_1 | TLS_PROTOCOL_TLSv1_2) != 0) {
        NSLog(@"WARNING: Could not set TLS protocols");
    }
    
    struct tls *ctx = tls_client();
    if (ctx == NULL) {
        NSLog(@"ERROR: tls_client() failed");
        tls_config_free(config);
        close(sock);
        return;
    }
    NSLog(@"TLS client context created");
    
    if (tls_configure(ctx, config) != 0) {
        NSLog(@"ERROR: tls_configure() failed: %s", tls_error(ctx));
        tls_free(ctx);
        tls_config_free(config);
        close(sock);
        return;
    }
    NSLog(@"TLS configured successfully");
    
    // TLS handshake
    NSLog(@"Starting TLS handshake with hostname: %s", hostname);
    if (tls_connect_socket(ctx, sock, hostname) != 0) {
        NSLog(@"ERROR: tls_connect_socket() failed: %s", tls_error(ctx));
        
        // Try without SNI
        NSLog(@"Retrying without SNI...");
        if (tls_connect_socket(ctx, sock, NULL) != 0) {
            NSLog(@"ERROR: tls_connect_socket(NULL) also failed: %s", tls_error(ctx));
            tls_free(ctx);
            tls_config_free(config);
            close(sock);
            return;
        }
    }
    
    // Perform handshake
    int ret;
    do {
        ret = tls_handshake(ctx);
    } while (ret == TLS_WANT_POLLIN || ret == TLS_WANT_POLLOUT);
    
    if (ret != 0) {
        NSLog(@"ERROR: TLS handshake failed: %s", tls_error(ctx));
        tls_close(ctx);
        tls_free(ctx);
        tls_config_free(config);
        close(sock);
        return;
    }
    
    NSLog(@"SUCCESS: TLS handshake completed!");
    
    // Get connection info
    const char *version = tls_conn_version(ctx);
    const char *cipher = tls_conn_cipher(ctx);
    if (version) NSLog(@"TLS Version: %s", version);
    if (cipher) NSLog(@"Cipher Suite: %s", cipher);
    
    // Send HTTP request
    const char *request = "GET / HTTP/1.0\r\nHost: %s\r\nConnection: close\r\n\r\n";
    char request_buf[512];
    snprintf(request_buf, sizeof(request_buf), request, hostname);
    
    NSLog(@"Sending HTTP request...");
    ssize_t written = tls_write(ctx, request_buf, strlen(request_buf));
    if (written < 0) {
        NSLog(@"ERROR: tls_write() failed: %s", tls_error(ctx));
    } else {
        NSLog(@"Sent %zd bytes", written);
        
        // Read response
        char response[1024];
        ssize_t nread = tls_read(ctx, response, sizeof(response) - 1);
        if (nread > 0) {
            response[nread] = '\0';
            NSLog(@"Received %zd bytes", nread);
            NSLog(@"Response preview:\n%.500s", response);
        } else if (nread == 0) {
            NSLog(@"Connection closed by server");
        } else {
            NSLog(@"ERROR: tls_read() failed: %s", tls_error(ctx));
        }
    }
    
    // Cleanup
    tls_close(ctx);
    tls_free(ctx);
    tls_config_free(config);
    close(sock);
    
    NSLog(@"Test completed\n");
}

void testNEURLConnection(NSString *urlString) {
    NSLog(@"\n=== Testing NEURLConnection ===");
    NSLog(@"URL: %@", urlString);
    
    NEURL *url = [NEURL URLWithString:urlString];
    if (!url) {
        NSLog(@"ERROR: Failed to create NEURL");
        return;
    }
    
    NSLog(@"NEURL created:");
    NSLog(@"  Scheme: %@", [url scheme]);
    NSLog(@"  Host: %@", [url host]);
    NSLog(@"  Port: %@", [url port]);
    NSLog(@"  Path: %@", [url path]);
    
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    if (!request) {
        NSLog(@"ERROR: Failed to create NEURLRequest");
        return;
    }
    NSLog(@"NEURLRequest created");
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    
    NSLog(@"Sending synchronous request...");
    NSData *data = [NEURLConnection sendSynchronousRequest:request 
                                          returningResponse:&response 
                                                      error:&error];
    
    if (error) {
        NSLog(@"ERROR: Request failed: %@", [error localizedDescription]);
        NSLog(@"  Domain: %@", [error domain]);
        NSLog(@"  Code: %ld", (long)[error code]);
    } else if (!data) {
        NSLog(@"ERROR: No data received");
    } else {
        NSLog(@"SUCCESS: Received %lu bytes", (unsigned long)[data length]);
        
        if ([response isKindOfClass:[NEHTTPURLResponse class]]) {
            NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
            NSLog(@"HTTP Status: %ld", (long)[httpResponse statusCode]);
            NSLog(@"Headers: %@", [httpResponse allHeaderFields]);
        }
        
        // Show first 500 bytes
        NSString *preview = [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] autorelease];
        if (preview) {
            NSLog(@"Response preview:\n%.500s", [preview UTF8String]);
        }
    }
    
    NSLog(@"Test completed\n");
}

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"LibreSSL/NENetwork SSL Test");
    NSLog(@"============================");
    
    // Test 1: Direct LibreSSL connection to known good servers
    NSLog(@"\nTest 1: Direct LibreSSL connections");
    testLibreSSLDirect("www.google.com", 443);
    testLibreSSLDirect("httpbin.org", 443);
    
    // Test 2: NEURLConnection with HTTP
    NSLog(@"\nTest 2: NEURLConnection with HTTP");
    testNEURLConnection(@"http://httpbin.org/get");
    
    // Test 3: NEURLConnection with HTTPS  
    NSLog(@"\nTest 3: NEURLConnection with HTTPS");
    testNEURLConnection(@"https://httpbin.org/get");
    
    NSLog(@"\n============================");
    NSLog(@"All tests completed");
    
    [pool drain];
    return 0;
}