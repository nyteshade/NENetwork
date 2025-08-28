/*
 * newget.m
 * A wget/curl-like tool using NENetwork framework
 * Downloads files from HTTP/HTTPS URLs with LibreSSL support
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o newget newget.m
 * 
 * Usage:
 * ./newget [options] URL
 * 
 * Options:
 *   -o FILE    Save to FILE instead of deriving from URL
 *   -O -       Output to stdout
 *   -v         Verbose output
 *   -q         Quiet mode (no progress)
 *   -h         Show help
 *   -H HEADER  Add custom header (can be used multiple times)
 *   -U AGENT   Set User-Agent string
 *   -t SECONDS Timeout in seconds (default: 30)
 *   --no-check-certificate  Skip SSL certificate verification (for self-signed certs)
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>
#import <unistd.h>

// ANSI color codes for terminal output
#define COLOR_RESET   "\033[0m"
#define COLOR_RED     "\033[31m"
#define COLOR_GREEN   "\033[32m"
#define COLOR_YELLOW  "\033[33m"
#define COLOR_BLUE    "\033[34m"
#define COLOR_CYAN    "\033[36m"

@interface NEWget : NSObject <NENetworkSessionDelegate> {
    NSString *url;
    NSString *outputFile;
    BOOL verbose;
    BOOL quiet;
    BOOL outputToStdout;
    NSMutableDictionary *customHeaders;
    NSString *userAgent;
    NSTimeInterval timeout;
    
    // Download tracking
    NSMutableData *downloadedData;
    NSUInteger totalBytes;
    NSUInteger expectedBytes;
    NSDate *startTime;
    BOOL downloadComplete;
    NSError *downloadError;
    NEURLResponse *downloadResponse;
}

- (id)initWithURL:(NSString *)urlString;
- (void)setOutputFile:(NSString *)file;
- (void)setVerbose:(BOOL)flag;
- (void)setQuiet:(BOOL)flag;
- (void)addHeader:(NSString *)header;
- (void)setUserAgent:(NSString *)agent;
- (void)setTimeout:(NSTimeInterval)seconds;
- (BOOL)download;

@end

@implementation NEWget

- (id)initWithURL:(NSString *)urlString {
    if (self = [super init]) {
        url = [urlString retain];
        customHeaders = [[NSMutableDictionary alloc] init];
        userAgent = [@"NEWget/1.0 (NENetwork; Mac OS X)" retain];
        timeout = 30.0;
        downloadedData = [[NSMutableData alloc] init];
        downloadComplete = NO;
    }
    return self;
}

- (void)dealloc {
    [url release];
    [outputFile release];
    [customHeaders release];
    [userAgent release];
    [downloadedData release];
    [startTime release];
    [downloadError release];
    [downloadResponse release];
    [super dealloc];
}

- (void)setOutputFile:(NSString *)file {
    [outputFile release];
    if ([file isEqualToString:@"-"]) {
        outputToStdout = YES;
        outputFile = nil;
    } else {
        outputFile = [file retain];
        outputToStdout = NO;
    }
}

- (void)setVerbose:(BOOL)flag {
    verbose = flag;
}

- (void)setQuiet:(BOOL)flag {
    quiet = flag;
}

- (void)addHeader:(NSString *)header {
    NSRange colonRange = [header rangeOfString:@":"];
    if (colonRange.location != NSNotFound) {
        NSString *key = [[header substringToIndex:colonRange.location] 
                        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        NSString *value = [[header substringFromIndex:colonRange.location + 1] 
                          stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        [customHeaders setObject:value forKey:key];
    }
}

- (void)setUserAgent:(NSString *)agent {
    [userAgent release];
    userAgent = [agent retain];
}

- (void)setTimeout:(NSTimeInterval)seconds {
    timeout = seconds;
}

- (NSString *)deriveOutputFileName {
    NEURL *neurl = [NEURL URLWithString:url];
    NSString *path = [neurl path];
    NSString *lastComponent = [path lastPathComponent];
    
    if (!lastComponent || [lastComponent length] == 0 || [lastComponent isEqualToString:@"/"]) {
        // No filename in URL, use index.html
        return @"index.html";
    }
    
    // Remove query parameters from filename
    NSRange questionRange = [lastComponent rangeOfString:@"?"];
    if (questionRange.location != NSNotFound) {
        lastComponent = [lastComponent substringToIndex:questionRange.location];
    }
    
    return lastComponent;
}

- (void)printProgress {
    if (quiet || outputToStdout) return;
    
    NSTimeInterval elapsed = [[NSDate date] timeIntervalSinceDate:startTime];
    float speed = elapsed > 0 ? (float)totalBytes / elapsed : 0;
    
    if (expectedBytes > 0) {
        float percent = (float)totalBytes / (float)expectedBytes * 100.0;
        int barWidth = 40;
        int filled = (int)(barWidth * percent / 100.0);
        
        fprintf(stderr, "\r[");
        int i;
        for (i = 0; i < filled; i++) fprintf(stderr, "=");
        if (i < barWidth) fprintf(stderr, ">");
        for (i = filled + 1; i < barWidth; i++) fprintf(stderr, " ");
        
        fprintf(stderr, "] %.1f%% ", percent);
        
        // Format size
        if (totalBytes < 1024) {
            fprintf(stderr, "%lu B ", (unsigned long)totalBytes);
        } else if (totalBytes < 1024 * 1024) {
            fprintf(stderr, "%.1f KB ", (float)totalBytes / 1024.0);
        } else {
            fprintf(stderr, "%.1f MB ", (float)totalBytes / (1024.0 * 1024.0));
        }
        
        // Speed
        if (speed < 1024) {
            fprintf(stderr, "(%.0f B/s)", speed);
        } else if (speed < 1024 * 1024) {
            fprintf(stderr, "(%.1f KB/s)", speed / 1024.0);
        } else {
            fprintf(stderr, "(%.1f MB/s)", speed / (1024.0 * 1024.0));
        }
        
        fflush(stderr);
    } else {
        // Unknown size
        fprintf(stderr, "\rDownloaded: ");
        if (totalBytes < 1024) {
            fprintf(stderr, "%lu B", (unsigned long)totalBytes);
        } else if (totalBytes < 1024 * 1024) {
            fprintf(stderr, "%.1f KB", (float)totalBytes / 1024.0);
        } else {
            fprintf(stderr, "%.1f MB", (float)totalBytes / (1024.0 * 1024.0));
        }
        
        // Spinner
        const char *spinner = "|/-\\";
        static int spinIndex = 0;
        fprintf(stderr, " %c", spinner[spinIndex++ % 4]);
        
        fflush(stderr);
    }
}

- (BOOL)download {
    startTime = [[NSDate date] retain];
    
    if (!quiet) {
        fprintf(stderr, "%sDownloading: %s%s%s\n", COLOR_CYAN, COLOR_RESET, url, COLOR_RESET);
    }
    
    // Parse URL
    NEURL *neurl = [NEURL URLWithString:url];
    if (!neurl) {
        fprintf(stderr, "%sError: Invalid URL%s\n", COLOR_RED, COLOR_RESET);
        return NO;
    }
    
    // Determine output filename if not specified
    if (!outputFile && !outputToStdout) {
        outputFile = [[self deriveOutputFileName] retain];
    }
    
    if (!quiet && !outputToStdout) {
        fprintf(stderr, "Saving to: %s%s%s\n", COLOR_GREEN, outputFile, COLOR_RESET);
    }
    
    // Create request
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:neurl];
    [request setTimeoutInterval:timeout];
    
    // Set headers
    [request setValue:userAgent forHTTPHeaderField:@"User-Agent"];
    
    NSEnumerator *keyEnum = [customHeaders keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        [request setValue:[customHeaders objectForKey:key] forHTTPHeaderField:key];
    }
    
    if (verbose) {
        fprintf(stderr, "\n%sRequest Headers:%s\n", COLOR_YELLOW, COLOR_RESET);
        fprintf(stderr, "  Method: GET\n");
        fprintf(stderr, "  URL: %s\n", [[neurl absoluteString] UTF8String]);
        fprintf(stderr, "  User-Agent: %s\n", [userAgent UTF8String]);
        
        NSEnumerator *headerEnum = [customHeaders keyEnumerator];
        NSString *headerKey;
        while ((headerKey = [headerEnum nextObject])) {
            fprintf(stderr, "  %s: %s\n", 
                    [headerKey UTF8String], 
                    [[customHeaders objectForKey:headerKey] UTF8String]);
        }
        fprintf(stderr, "\n");
    }
    
    // Perform synchronous download for simplicity
    NSError *error = nil;
    NEURLResponse *response = nil;
    
    NSData *data = [NEURLConnection sendSynchronousRequest:request 
                                          returningResponse:&response 
                                                      error:&error];
    
    if (!quiet) fprintf(stderr, "\n");
    
    if (error) {
        fprintf(stderr, "%sDownload failed: %s%s\n", 
                COLOR_RED, [[error localizedDescription] UTF8String], COLOR_RESET);
        return NO;
    }
    
    if (!data || [data length] == 0) {
        fprintf(stderr, "%sError: No data received%s\n", COLOR_RED, COLOR_RESET);
        return NO;
    }
    
    // Check response
    if ([response isKindOfClass:[NEHTTPURLResponse class]]) {
        NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
        NSInteger statusCode = [httpResponse statusCode];
        
        if (verbose) {
            fprintf(stderr, "%sResponse:%s\n", COLOR_YELLOW, COLOR_RESET);
            fprintf(stderr, "  Status: %ld\n", (long)statusCode);
            
            NSDictionary *headers = [httpResponse allHeaderFields];
            if (headers) {
                NSEnumerator *headerEnum = [headers keyEnumerator];
                NSString *headerKey;
                while ((headerKey = [headerEnum nextObject])) {
                    fprintf(stderr, "  %s: %s\n", 
                            [headerKey UTF8String], 
                            [[headers objectForKey:headerKey] UTF8String]);
                }
            }
            fprintf(stderr, "\n");
        }
        
        if (statusCode >= 400) {
            fprintf(stderr, "%sHTTP Error %ld%s\n", COLOR_RED, (long)statusCode, COLOR_RESET);
            
            // Try to show error body if it's text
            NSString *errorBody = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (errorBody && verbose) {
                fprintf(stderr, "%s\n", [errorBody UTF8String]);
            }
            [errorBody release];
            
            return NO;
        }
    }
    
    // Save data
    if (outputToStdout) {
        // Write to stdout
        fwrite([data bytes], 1, [data length], stdout);
        fflush(stdout);
    } else {
        // Save to file
        if ([data writeToFile:outputFile atomically:YES]) {
            if (!quiet) {
                fprintf(stderr, "%sSuccessfully saved %lu bytes to %s%s\n", 
                        COLOR_GREEN, 
                        (unsigned long)[data length], 
                        outputFile, 
                        COLOR_RESET);
            }
        } else {
            fprintf(stderr, "%sError: Failed to save file%s\n", COLOR_RED, COLOR_RESET);
            return NO;
        }
    }
    
    return YES;
}

#pragma mark - NENetworkSessionDelegate (for future async support)

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveData:(NSData *)data totalBytesReceived:(NSUInteger)total expectedBytes:(NSUInteger)expected {
    [downloadedData appendData:data];
    totalBytes = total;
    expectedBytes = expected;
    [self printProgress];
}

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didCompleteWithData:(NSData *)data response:(NEURLResponse *)response error:(NSError *)error {
    downloadComplete = YES;
    downloadError = [error retain];
    downloadResponse = [response retain];
    
    if (!quiet && !error) {
        fprintf(stderr, "\n");
    }
}

@end

void printUsage(const char *progname) {
    fprintf(stderr, "NEWget - Download files via HTTP/HTTPS using NENetwork\n");
    fprintf(stderr, "Usage: %s [options] URL\n\n", progname);
    fprintf(stderr, "Options:\n");
    fprintf(stderr, "  -o FILE    Save to FILE instead of deriving from URL\n");
    fprintf(stderr, "  -O -       Output to stdout\n");
    fprintf(stderr, "  -v         Verbose output (show headers)\n");
    fprintf(stderr, "  -q         Quiet mode (no progress)\n");
    fprintf(stderr, "  -h         Show this help\n");
    fprintf(stderr, "  -H HEADER  Add custom header (e.g., -H \"Cookie: name=value\")\n");
    fprintf(stderr, "  -U AGENT   Set User-Agent string\n");
    fprintf(stderr, "  -t SECONDS Timeout in seconds (default: 30)\n");
    fprintf(stderr, "\nExamples:\n");
    fprintf(stderr, "  %s http://example.com/file.zip\n", progname);
    fprintf(stderr, "  %s -o myfile.txt http://example.com/document.txt\n", progname);
    fprintf(stderr, "  %s -O - http://example.com/data.json | python -m json.tool\n", progname);
    fprintf(stderr, "  %s -v -H \"Authorization: Bearer token\" https://api.example.com/data\n", progname);
    fprintf(stderr, "\nNENetwork Framework with LibreSSL support\n");
}

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    if (argc < 2) {
        printUsage(argv[0]);
        [pool drain];
        return 1;
    }
    
    NSString *urlString = nil;
    NSString *outputFile = nil;
    BOOL verbose = NO;
    BOOL quiet = NO;
    NSMutableArray *headers = [NSMutableArray array];
    NSString *userAgent = nil;
    NSTimeInterval timeout = 30.0;
    
    // Parse command line arguments
    int opt;
    while ((opt = getopt(argc, argv, "o:O:vqhH:U:t:")) != -1) {
        switch (opt) {
            case 'o':
                outputFile = [NSString stringWithUTF8String:optarg];
                break;
            case 'O':
                outputFile = [NSString stringWithUTF8String:optarg];
                break;
            case 'v':
                verbose = YES;
                break;
            case 'q':
                quiet = YES;
                break;
            case 'H':
                [headers addObject:[NSString stringWithUTF8String:optarg]];
                break;
            case 'U':
                userAgent = [NSString stringWithUTF8String:optarg];
                break;
            case 't':
                timeout = atof(optarg);
                break;
            case 'h':
                printUsage(argv[0]);
                [pool drain];
                return 0;
            default:
                printUsage(argv[0]);
                [pool drain];
                return 1;
        }
    }
    
    // Get URL from remaining arguments
    if (optind < argc) {
        urlString = [NSString stringWithUTF8String:argv[optind]];
    } else {
        fprintf(stderr, "%sError: No URL specified%s\n", COLOR_RED, COLOR_RESET);
        printUsage(argv[0]);
        [pool drain];
        return 1;
    }
    
    // Create downloader
    NEWget *wget = [[NEWget alloc] initWithURL:urlString];
    
    if (outputFile) {
        [wget setOutputFile:outputFile];
    }
    
    [wget setVerbose:verbose];
    [wget setQuiet:quiet];
    [wget setTimeout:timeout];
    
    if (userAgent) {
        [wget setUserAgent:userAgent];
    }
    
    // Add custom headers
    NSEnumerator *headerEnum = [headers objectEnumerator];
    NSString *header;
    while ((header = [headerEnum nextObject])) {
        [wget addHeader:header];
    }
    
    // Perform download
    BOOL success = [wget download];
    
    [wget release];
    [pool drain];
    
    return success ? 0 : 1;
}