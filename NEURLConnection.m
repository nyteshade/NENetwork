//
//  NEURLConnection.m
//  NENetwork
//
//  Modern URL Connection handling with LibreSSL for legacy Mac OS X systems
//

#import "NEURLConnection.h"
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <netdb.h>
#import <unistd.h>
#include <tls.h>

@interface NEURLConnection ()
- (void)_performRequest;
- (BOOL)_connectToHost:(NSString *)host port:(int)port;
- (BOOL)_sendHTTPRequest;
- (void)_readResponse;
- (void)_parseResponseHeaders:(NSString *)headerString;
- (void)_cleanup;
@end

@implementation NEURLConnection

// Properties implemented as methods below

+ (NSData *)sendSynchronousRequest:(NEURLRequest *)request returningResponse:(NEURLResponse **)response error:(NSError **)error {
    NEURLConnection *connection = [[NEURLConnection alloc] initWithRequest:request delegate:nil startImmediately:NO];
    
    [connection start];
    
    // Simple synchronous implementation - in production would use run loop
    while (connection->_isLoading) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    }
    
    if (response) {
        *response = [[connection->_response retain] autorelease];
    }
    
    if (error && !connection->_response) {
        *error = [NSError errorWithDomain:@"NEURLConnection" 
                                     code:-1 
                                 userInfo:[NSDictionary dictionaryWithObject:@"Connection failed" 
                                                                       forKey:NSLocalizedDescriptionKey]];
    }
    
    NSData *data = [[connection->_responseData copy] autorelease];
    [connection release];
    
    return data;
}

+ (NEURLConnection *)connectionWithRequest:(NEURLRequest *)request delegate:(id<NEURLConnectionDelegate>)delegate {
    return [[[self alloc] initWithRequest:request delegate:delegate] autorelease];
}

- (id)initWithRequest:(NEURLRequest *)request delegate:(id<NEURLConnectionDelegate>)delegate {
    return [self initWithRequest:request delegate:delegate startImmediately:YES];
}

- (id)initWithRequest:(NEURLRequest *)request delegate:(id<NEURLConnectionDelegate>)delegate startImmediately:(BOOL)startImmediately {
    if (self = [super init]) {
        _request = [request retain];
        _delegate = delegate;
        _responseData = [[NSMutableData alloc] init];
        _socket = -1;
        
        if (startImmediately) {
            [self start];
        }
    }
    return self;
}

- (void)dealloc {
    [self cancel];
    [_request release];
    [_response release];
    [_responseData release];
    [super dealloc];
}

- (void)start {
    if (_isLoading) return;
    
    _isLoading = YES;
    [self performSelector:@selector(_performRequest) withObject:nil afterDelay:0.0];
}

- (void)cancel {
    _isLoading = NO;
    [self _cleanup];
}

- (void)_performRequest {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NEURL *url = [_request URL];
    NSString *host = [url host];
    NSNumber *portNum = [url port];
    int port = portNum ? [portNum intValue] : 0;
    
    NSString *scheme = [[url scheme] lowercaseString];
    BOOL isHTTPS = [scheme isEqualToString:@"https"];
    
    if (port == 0) {
        port = isHTTPS ? 443 : 80;
    }
    
    if (![self _connectToHost:host port:port]) {
        if ([_delegate respondsToSelector:@selector(connection:didFailWithError:)]) {
            NSError *error = [NSError errorWithDomain:@"NEURLConnection" 
                                                 code:-1 
                                             userInfo:[NSDictionary dictionaryWithObject:@"Connection failed" 
                                                                                   forKey:NSLocalizedDescriptionKey]];
            [_delegate connection:self didFailWithError:error];
        }
        _isLoading = NO;
        [pool release];
        return;
    }
    
    if (isHTTPS) {
        struct tls_config *config = tls_config_new();
        if (config == NULL) {
            [self _cleanup];
            _isLoading = NO;
            [pool release];
            return;
        }
        
        // Configure TLS - for testing, allow self-signed certificates
        tls_config_insecure_noverifycert(config);
        tls_config_insecure_noverifyname(config);
        
        struct tls *ctx = tls_client();
        if (ctx == NULL) {
            tls_config_free(config);
            [self _cleanup];
            _isLoading = NO;
            [pool release];
            return;
        }
        
        if (tls_configure(ctx, config) != 0) {
            tls_free(ctx);
            tls_config_free(config);
            [self _cleanup];
            _isLoading = NO;
            [pool release];
            return;
        }
        
        if (tls_connect_socket(ctx, _socket, [host UTF8String]) != 0) {
            tls_free(ctx);
            tls_config_free(config);
            [self _cleanup];
            _isLoading = NO;
            [pool release];
            return;
        }
        
        _sslContext = ctx;
        tls_config_free(config);
    }
    
    if ([self _sendHTTPRequest]) {
        [self _readResponse];
    }
    
    [self _cleanup];
    
    if ([_delegate respondsToSelector:@selector(connectionDidFinishLoading:)]) {
        [_delegate connectionDidFinishLoading:self];
    }
    
    _isLoading = NO;
    [pool release];
}

- (BOOL)_connectToHost:(NSString *)host port:(int)port {
    struct hostent *server = gethostbyname([host UTF8String]);
    if (server == NULL) {
        return NO;
    }
    
    _socket = socket(AF_INET, SOCK_STREAM, 0);
    if (_socket < 0) {
        return NO;
    }
    
    struct sockaddr_in serv_addr;
    memset(&serv_addr, 0, sizeof(serv_addr));
    serv_addr.sin_family = AF_INET;
    memcpy(&serv_addr.sin_addr.s_addr, server->h_addr, server->h_length);
    serv_addr.sin_port = htons(port);
    
    if (connect(_socket, (struct sockaddr *)&serv_addr, sizeof(serv_addr)) < 0) {
        close(_socket);
        _socket = -1;
        return NO;
    }
    
    return YES;
}

- (BOOL)_sendHTTPRequest {
    NSMutableString *requestStr = [NSMutableString string];
    
    // Build HTTP request
    [requestStr appendFormat:@"%@ %@ HTTP/1.1\r\n", 
        [_request HTTPMethod] ?: @"GET",
        [[_request URL] path] ?: @"/"];
    
    [requestStr appendFormat:@"Host: %@\r\n", [[_request URL] host]];
    [requestStr appendString:@"Connection: close\r\n"];
    
    // Add custom headers
    NSDictionary *headers = [_request allHTTPHeaderFields];
    NSEnumerator *keyEnum = [headers keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        [requestStr appendFormat:@"%@: %@\r\n", key, [headers objectForKey:key]];
    }
    
    // Add body if present
    NSData *body = [_request HTTPBody];
    if (body) {
        [requestStr appendFormat:@"Content-Length: %lu\r\n", (unsigned long)[body length]];
    }
    
    [requestStr appendString:@"\r\n"];
    
    // Send request
    NSData *requestData = [requestStr dataUsingEncoding:NSUTF8StringEncoding];
    
    ssize_t written;
    if (_sslContext) {
        written = tls_write(_sslContext, [requestData bytes], [requestData length]);
    } else {
        written = write(_socket, [requestData bytes], [requestData length]);
    }
    
    if (written != [requestData length]) {
        return NO;
    }
    
    // Send body if present
    if (body) {
        if (_sslContext) {
            written = tls_write(_sslContext, [body bytes], [body length]);
        } else {
            written = write(_socket, [body bytes], [body length]);
        }
        
        if (written != [body length]) {
            return NO;
        }
    }
    
    return YES;
}

- (void)_readResponse {
    NSMutableData *responseBuffer = [NSMutableData data];
    char buffer[4096];
    ssize_t bytesRead;
    BOOL headersComplete = NO;
    NSRange headerEndRange = NSMakeRange(NSNotFound, 0);
    
    while (YES) {
        if (_sslContext) {
            bytesRead = tls_read(_sslContext, buffer, sizeof(buffer));
        } else {
            bytesRead = read(_socket, buffer, sizeof(buffer));
        }
        
        if (bytesRead <= 0) break;
        
        [responseBuffer appendBytes:buffer length:bytesRead];
        
        if (!headersComplete) {
            NSString *responseStr = [[NSString alloc] initWithData:responseBuffer encoding:NSUTF8StringEncoding];
            headerEndRange = [responseStr rangeOfString:@"\r\n\r\n"];
            
            if (headerEndRange.location != NSNotFound) {
                headersComplete = YES;
                
                NSString *headerString = [responseStr substringToIndex:headerEndRange.location];
                [self _parseResponseHeaders:headerString];
                
                if ([_delegate respondsToSelector:@selector(connection:didReceiveResponse:)]) {
                    [_delegate connection:self didReceiveResponse:_response];
                }
                
                // Get body data after headers
                NSUInteger bodyStart = headerEndRange.location + 4;
                if ([responseBuffer length] > bodyStart) {
                    NSData *bodyData = [responseBuffer subdataWithRange:NSMakeRange(bodyStart, [responseBuffer length] - bodyStart)];
                    [_responseData appendData:bodyData];
                    
                    if ([_delegate respondsToSelector:@selector(connection:didReceiveData:)]) {
                        [_delegate connection:self didReceiveData:bodyData];
                    }
                }
                
                [responseStr release];
                [responseBuffer setLength:0];
            } else {
                [responseStr release];
            }
        } else {
            NSData *data = [NSData dataWithBytes:buffer length:bytesRead];
            [_responseData appendData:data];
            
            if ([_delegate respondsToSelector:@selector(connection:didReceiveData:)]) {
                [_delegate connection:self didReceiveData:data];
            }
        }
    }
}

- (void)_parseResponseHeaders:(NSString *)headerString {
    NSArray *lines = [headerString componentsSeparatedByString:@"\r\n"];
    if ([lines count] == 0) return;
    
    // Parse status line
    NSString *statusLine = [lines objectAtIndex:0];
    NSArray *statusComponents = [statusLine componentsSeparatedByString:@" "];
    
    NSInteger statusCode = 200;
    NSString *httpVersion = @"HTTP/1.1";
    
    if ([statusComponents count] >= 2) {
        httpVersion = [statusComponents objectAtIndex:0];
        statusCode = [[statusComponents objectAtIndex:1] integerValue];
    }
    
    // Parse headers
    NSMutableDictionary *headers = [NSMutableDictionary dictionary];
    for (NSUInteger i = 1; i < [lines count]; i++) {
        NSString *line = [lines objectAtIndex:i];
        NSRange colonRange = [line rangeOfString:@":"];
        if (colonRange.location != NSNotFound) {
            NSString *key = [[line substringToIndex:colonRange.location] 
                           stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            NSString *value = [[line substringFromIndex:colonRange.location + 1] 
                            stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            [headers setObject:value forKey:key];
        }
    }
    
    _response = [[NEHTTPURLResponse alloc] initWithURL:[_request URL] 
                                            statusCode:statusCode 
                                           HTTPVersion:httpVersion 
                                          headerFields:headers];
}

- (void)_cleanup {
    if (_sslContext) {
        tls_close(_sslContext);
        tls_free(_sslContext);
        _sslContext = NULL;
    }
    
    if (_socket >= 0) {
        close(_socket);
        _socket = -1;
    }
}

- (NEURLRequest *)originalRequest {
    return [[_request retain] autorelease];
}

- (NEURLRequest *)currentRequest {
    return [[_request retain] autorelease];
}

@end