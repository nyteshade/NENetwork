/*
 * necurl.m
 * A curl-like tool using NENetwork framework
 * Performs HTTP/HTTPS requests with various methods and options
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o necurl necurl.m
 * 
 * Usage:
 * ./necurl [options] URL
 * 
 * Options:
 *   -X METHOD   HTTP method (GET, POST, PUT, DELETE, etc.)
 *   -d DATA     HTTP POST data
 *   -H HEADER   Custom header (can be used multiple times)
 *   -o FILE     Write output to file instead of stdout
 *   -i          Include headers in output
 *   -I          HEAD request (headers only)
 *   -v          Verbose (show request/response details)
 *   -s          Silent mode
 *   -L          Follow redirects
 *   -u USER:PASS  Basic authentication
 *   -A AGENT    User-Agent string
 *   --json DATA Send JSON data (sets Content-Type)
 *   -F FORM     Form data (can be used multiple times)
 *   -T FILE     Upload file
 *   -w FORMAT   Custom output format
 *   --compressed  Request compressed response
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>
#import <unistd.h>

// ANSI color codes
#define ANSI_RESET   "\033[0m"
#define ANSI_BOLD    "\033[1m"
#define ANSI_DIM     "\033[2m"
#define ANSI_RED     "\033[31m"
#define ANSI_GREEN   "\033[32m"
#define ANSI_YELLOW  "\033[33m"
#define ANSI_BLUE    "\033[34m"
#define ANSI_MAGENTA "\033[35m"
#define ANSI_CYAN    "\033[36m"

@interface NECurl : NSObject {
    NSString *url;
    NSString *method;
    NSMutableDictionary *headers;
    NSData *bodyData;
    NSString *outputFile;
    NSString *uploadFile;
    BOOL includeHeaders;
    BOOL headersOnly;
    BOOL verbose;
    BOOL silent;
    BOOL followRedirects;
    NSString *username;
    NSString *password;
    NSString *userAgent;
    NSString *outputFormat;
    BOOL requestCompressed;
    NSMutableDictionary *formData;
}

- (id)initWithURL:(NSString *)urlString;
- (void)setMethod:(NSString *)httpMethod;
- (void)addHeader:(NSString *)header;
- (void)setBodyData:(NSData *)data;
- (void)setJSONData:(NSString *)jsonString;
- (void)addFormField:(NSString *)field;
- (void)setOutputFile:(NSString *)file;
- (void)setUploadFile:(NSString *)file;
- (void)setBasicAuth:(NSString *)auth;
- (void)setUserAgent:(NSString *)agent;
- (void)setOutputFormat:(NSString *)format;
- (BOOL)execute;

@end

@implementation NECurl

- (id)initWithURL:(NSString *)urlString {
    if (self = [super init]) {
        url = [urlString retain];
        method = [@"GET" retain];
        headers = [[NSMutableDictionary alloc] init];
        userAgent = [@"NECurl/1.0 (NENetwork; Mac OS X)" retain];
        formData = [[NSMutableDictionary alloc] init];
    }
    return self;
}

- (void)dealloc {
    [url release];
    [method release];
    [headers release];
    [bodyData release];
    [outputFile release];
    [uploadFile release];
    [username release];
    [password release];
    [userAgent release];
    [outputFormat release];
    [formData release];
    [super dealloc];
}

- (void)setMethod:(NSString *)httpMethod {
    [method release];
    method = [[httpMethod uppercaseString] retain];
}

- (void)addHeader:(NSString *)header {
    NSRange colonRange = [header rangeOfString:@":"];
    if (colonRange.location != NSNotFound) {
        NSString *key = [[header substringToIndex:colonRange.location] 
                        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        NSString *value = [[header substringFromIndex:colonRange.location + 1] 
                          stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        [headers setObject:value forKey:key];
    }
}

- (void)setBodyData:(NSData *)data {
    [bodyData release];
    bodyData = [data retain];
}

- (void)setJSONData:(NSString *)jsonString {
    [bodyData release];
    bodyData = [[jsonString dataUsingEncoding:NSUTF8StringEncoding] retain];
    [headers setObject:@"application/json" forKey:@"Content-Type"];
}

- (void)addFormField:(NSString *)field {
    NSRange equalRange = [field rangeOfString:@"="];
    if (equalRange.location != NSNotFound) {
        NSString *key = [field substringToIndex:equalRange.location];
        NSString *value = [field substringFromIndex:equalRange.location + 1];
        [formData setObject:value forKey:key];
    }
}

- (void)setOutputFile:(NSString *)file {
    [outputFile release];
    outputFile = [file retain];
}

- (void)setUploadFile:(NSString *)file {
    [uploadFile release];
    uploadFile = [file retain];
}

- (void)setBasicAuth:(NSString *)auth {
    NSRange colonRange = [auth rangeOfString:@":"];
    if (colonRange.location != NSNotFound) {
        [username release];
        [password release];
        username = [[auth substringToIndex:colonRange.location] retain];
        password = [[auth substringFromIndex:colonRange.location + 1] retain];
    }
}

- (void)setUserAgent:(NSString *)agent {
    [userAgent release];
    userAgent = [agent retain];
}

- (void)setOutputFormat:(NSString *)format {
    [outputFormat release];
    outputFormat = [format retain];
}

- (void)printVerboseHeader:(NSString *)prefix text:(NSString *)text {
    if (!verbose) return;
    fprintf(stderr, "%s%s %s%s\n", ANSI_DIM, prefix, text, ANSI_RESET);
}

- (BOOL)execute {
    // Create URL
    NEURL *neurl = [NEURL URLWithString:url];
    if (!neurl) {
        if (!silent) fprintf(stderr, "%sError: Invalid URL%s\n", ANSI_RED, ANSI_RESET);
        return NO;
    }
    
    // Create request
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:neurl];
    [request setHTTPMethod:method];
    [request setValue:userAgent forHTTPHeaderField:@"User-Agent"];
    
    // Handle HEAD request
    if (headersOnly) {
        [request setHTTPMethod:@"HEAD"];
    }
    
    // Add basic auth if provided
    if (username && password) {
        [request ne_setBasicAuthWithUsername:username password:password];
    }
    
    // Add custom headers
    NSEnumerator *keyEnum = [headers keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        [request setValue:[headers objectForKey:key] forHTTPHeaderField:key];
    }
    
    // Handle compressed requests
    if (requestCompressed) {
        [request setValue:@"gzip, deflate" forHTTPHeaderField:@"Accept-Encoding"];
    }
    
    // Handle body data
    if (uploadFile) {
        // Read file for upload
        NSData *fileData = [NSData dataWithContentsOfFile:uploadFile];
        if (fileData) {
            [request setHTTPBody:fileData];
            if (![headers objectForKey:@"Content-Type"]) {
                [request setValue:@"application/octet-stream" forHTTPHeaderField:@"Content-Type"];
            }
        } else {
            if (!silent) fprintf(stderr, "%sError: Cannot read upload file%s\n", ANSI_RED, ANSI_RESET);
            return NO;
        }
    } else if ([formData count] > 0) {
        // Convert form data to body
        [request ne_setFormData:formData];
    } else if (bodyData) {
        [request setHTTPBody:bodyData];
    }
    
    // Verbose output - request details
    if (verbose) {
        fprintf(stderr, "%s* Trying %s...%s\n", ANSI_DIM, [[neurl host] UTF8String], ANSI_RESET);
        fprintf(stderr, "%s* Connected to %s port %d%s\n", 
                ANSI_DIM, 
                [[neurl host] UTF8String], 
                [[neurl port] intValue] ? [[neurl port] intValue] : ([[[neurl scheme] lowercaseString] isEqualToString:@"https"] ? 443 : 80),
                ANSI_RESET);
        
        fprintf(stderr, "%s> %s %s HTTP/1.1%s\n", 
                ANSI_CYAN, 
                method, 
                [[neurl path] UTF8String] ? [[neurl path] UTF8String] : "/",
                ANSI_RESET);
        fprintf(stderr, "%s> Host: %s%s\n", ANSI_CYAN, [[neurl host] UTF8String], ANSI_RESET);
        
        NSDictionary *requestHeaders = [request allHTTPHeaderFields];
        NSEnumerator *headerEnum = [requestHeaders keyEnumerator];
        NSString *headerKey;
        while ((headerKey = [headerEnum nextObject])) {
            fprintf(stderr, "%s> %s: %s%s\n", 
                    ANSI_CYAN,
                    [headerKey UTF8String], 
                    [[requestHeaders objectForKey:headerKey] UTF8String],
                    ANSI_RESET);
        }
        
        if (bodyData && [bodyData length] > 0) {
            fprintf(stderr, "%s>%s\n", ANSI_CYAN, ANSI_RESET);
            
            // Try to display as text if possible
            NSString *bodyString = [[NSString alloc] initWithData:bodyData encoding:NSUTF8StringEncoding];
            if (bodyString) {
                fprintf(stderr, "%s> %s%s\n", ANSI_CYAN, [bodyString UTF8String], ANSI_RESET);
            } else {
                fprintf(stderr, "%s> [Binary data, %lu bytes]%s\n", 
                        ANSI_CYAN, (unsigned long)[bodyData length], ANSI_RESET);
            }
            [bodyString release];
        }
        
        fprintf(stderr, "%s>%s\n", ANSI_CYAN, ANSI_RESET);
    }
    
    // Perform request
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *responseData = [NEURLConnection sendSynchronousRequest:request 
                                                  returningResponse:&response 
                                                              error:&error];
    
    if (error) {
        if (!silent) {
            fprintf(stderr, "%s* Error: %s%s\n", 
                    ANSI_RED, [[error localizedDescription] UTF8String], ANSI_RESET);
        }
        return NO;
    }
    
    // Handle response
    NEHTTPURLResponse *httpResponse = nil;
    if ([response isKindOfClass:[NEHTTPURLResponse class]]) {
        httpResponse = (NEHTTPURLResponse *)response;
    }
    
    NSInteger statusCode = httpResponse ? [httpResponse statusCode] : 200;
    NSDictionary *responseHeaders = httpResponse ? [httpResponse allHeaderFields] : nil;
    
    // Verbose output - response details
    if (verbose && httpResponse) {
        fprintf(stderr, "%s< HTTP/1.1 %ld%s\n", 
                ANSI_GREEN, (long)statusCode, ANSI_RESET);
        
        if (responseHeaders) {
            NSEnumerator *headerEnum = [responseHeaders keyEnumerator];
            NSString *headerKey;
            while ((headerKey = [headerEnum nextObject])) {
                fprintf(stderr, "%s< %s: %s%s\n", 
                        ANSI_GREEN,
                        [headerKey UTF8String], 
                        [[responseHeaders objectForKey:headerKey] UTF8String],
                        ANSI_RESET);
            }
        }
        fprintf(stderr, "%s<%s\n", ANSI_GREEN, ANSI_RESET);
    }
    
    // Handle output format
    if (outputFormat) {
        // Custom format strings like curl -w
        NSMutableString *output = [NSMutableString string];
        NSString *format = outputFormat;
        
        // Replace format variables
        format = [format stringByReplacingOccurrencesOfString:@"%{http_code}" 
                                                    withString:[NSString stringWithFormat:@"%ld", (long)statusCode]];
        format = [format stringByReplacingOccurrencesOfString:@"%{url_effective}" 
                                                    withString:url];
        format = [format stringByReplacingOccurrencesOfString:@"%{size_download}" 
                                                    withString:[NSString stringWithFormat:@"%lu", (unsigned long)[responseData length]]];
        format = [format stringByReplacingOccurrencesOfString:@"\\n" withString:@"\n"];
        format = [format stringByReplacingOccurrencesOfString:@"\\t" withString:@"\t"];
        
        fprintf(stdout, "%s", [format UTF8String]);
        return YES;
    }
    
    // Output response
    FILE *output = stdout;
    if (outputFile) {
        output = fopen([outputFile UTF8String], "wb");
        if (!output) {
            if (!silent) fprintf(stderr, "%sError: Cannot open output file%s\n", ANSI_RED, ANSI_RESET);
            return NO;
        }
    }
    
    // Include headers if requested
    if (includeHeaders && responseHeaders) {
        fprintf(output, "HTTP/1.1 %ld\n", (long)statusCode);
        NSEnumerator *headerEnum = [responseHeaders keyEnumerator];
        NSString *headerKey;
        while ((headerKey = [headerEnum nextObject])) {
            fprintf(output, "%s: %s\n", 
                    [headerKey UTF8String], 
                    [[responseHeaders objectForKey:headerKey] UTF8String]);
        }
        fprintf(output, "\n");
    }
    
    // Output body (unless HEAD request)
    if (!headersOnly && responseData && [responseData length] > 0) {
        fwrite([responseData bytes], 1, [responseData length], output);
    }
    
    if (outputFile) {
        fclose(output);
        if (!silent) {
            fprintf(stderr, "%sSaved to: %s (%lu bytes)%s\n", 
                    ANSI_GREEN, outputFile, (unsigned long)[responseData length], ANSI_RESET);
        }
    }
    
    // Return success for 2xx and 3xx status codes
    return (statusCode >= 200 && statusCode < 400);
}

@end

void printUsage(const char *progname) {
    fprintf(stderr, "NECurl - HTTP/HTTPS client using NENetwork\n");
    fprintf(stderr, "Usage: %s [options] URL\n\n", progname);
    fprintf(stderr, "Options:\n");
    fprintf(stderr, "  -X METHOD     HTTP method (GET, POST, PUT, DELETE, PATCH, HEAD)\n");
    fprintf(stderr, "  -d DATA       HTTP POST data\n");
    fprintf(stderr, "  -H HEADER     Custom header (e.g., -H \"Content-Type: application/json\")\n");
    fprintf(stderr, "  -o FILE       Write output to file\n");
    fprintf(stderr, "  -i            Include response headers in output\n");
    fprintf(stderr, "  -I            HEAD request (headers only)\n");
    fprintf(stderr, "  -v            Verbose (show request/response details)\n");
    fprintf(stderr, "  -s            Silent mode\n");
    fprintf(stderr, "  -u USER:PASS  Basic authentication\n");
    fprintf(stderr, "  -A AGENT      User-Agent string\n");
    fprintf(stderr, "  -F key=value  Form field (can be used multiple times)\n");
    fprintf(stderr, "  -T FILE       Upload file\n");
    fprintf(stderr, "  -w FORMAT     Output format string\n");
    fprintf(stderr, "  --json DATA   Send JSON data\n");
    fprintf(stderr, "  --compressed  Request compressed response\n");
    fprintf(stderr, "  -h            Show this help\n");
    fprintf(stderr, "\nFormat variables for -w:\n");
    fprintf(stderr, "  %%{http_code}     HTTP response code\n");
    fprintf(stderr, "  %%{url_effective}  Final URL\n");
    fprintf(stderr, "  %%{size_download} Downloaded bytes\n");
    fprintf(stderr, "\nExamples:\n");
    fprintf(stderr, "  GET request:\n");
    fprintf(stderr, "    %s http://example.com/api/data\n", progname);
    fprintf(stderr, "\n  POST JSON:\n");
    fprintf(stderr, "    %s -X POST --json '{\"key\":\"value\"}' http://example.com/api\n", progname);
    fprintf(stderr, "\n  Upload file:\n");
    fprintf(stderr, "    %s -X PUT -T file.txt http://example.com/upload\n", progname);
    fprintf(stderr, "\n  Form submission:\n");
    fprintf(stderr, "    %s -X POST -F name=John -F age=30 http://example.com/form\n", progname);
    fprintf(stderr, "\n  With authentication:\n");
    fprintf(stderr, "    %s -u user:pass http://example.com/secure\n", progname);
    fprintf(stderr, "\n  Custom headers:\n");
    fprintf(stderr, "    %s -H \"Authorization: Bearer token\" http://api.example.com\n", progname);
    fprintf(stderr, "\n  Get headers only:\n");
    fprintf(stderr, "    %s -I http://example.com\n", progname);
    fprintf(stderr, "\nNENetwork Framework with LibreSSL support\n");
}

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    if (argc < 2) {
        printUsage(argv[0]);
        [pool drain];
        return 1;
    }
    
    // Check for --json and --compressed long options
    BOOL jsonMode = NO;
    NSString *jsonData = nil;
    BOOL compressed = NO;
    
    int i;
    for (i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--json") == 0 && i + 1 < argc) {
            jsonMode = YES;
            jsonData = [NSString stringWithUTF8String:argv[i + 1]];
            // Remove these arguments
            int j;
            for (j = i; j < argc - 2; j++) {
                argv[j] = argv[j + 2];
            }
            argc -= 2;
            i--;
        } else if (strcmp(argv[i], "--compressed") == 0) {
            compressed = YES;
            // Remove this argument
            int j;
            for (j = i; j < argc - 1; j++) {
                argv[j] = argv[j + 1];
            }
            argc--;
            i--;
        } else if (strcmp(argv[i], "--help") == 0) {
            printUsage(argv[0]);
            [pool drain];
            return 0;
        }
    }
    
    NECurl *curl = nil;
    NSString *urlString = nil;
    
    // Parse short options
    int opt;
    optind = 1; // Reset getopt
    while ((opt = getopt(argc, argv, "X:d:H:o:iIvsu:A:F:T:w:h")) != -1) {
        switch (opt) {
            case 'X':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl setMethod:[NSString stringWithUTF8String:optarg]];
                break;
                
            case 'd':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl setBodyData:[[NSString stringWithUTF8String:optarg] 
                                  dataUsingEncoding:NSUTF8StringEncoding]];
                break;
                
            case 'H':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl addHeader:[NSString stringWithUTF8String:optarg]];
                break;
                
            case 'o':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                curl->outputFile = [[NSString stringWithUTF8String:optarg] retain];
                break;
                
            case 'i':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                curl->includeHeaders = YES;
                break;
                
            case 'I':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                curl->headersOnly = YES;
                break;
                
            case 'v':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                curl->verbose = YES;
                break;
                
            case 's':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                curl->silent = YES;
                break;
                
            case 'u':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl setBasicAuth:[NSString stringWithUTF8String:optarg]];
                break;
                
            case 'A':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl setUserAgent:[NSString stringWithUTF8String:optarg]];
                break;
                
            case 'F':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl addFormField:[NSString stringWithUTF8String:optarg]];
                break;
                
            case 'T':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl setUploadFile:[NSString stringWithUTF8String:optarg]];
                break;
                
            case 'w':
                if (!curl && optind < argc) {
                    urlString = [NSString stringWithUTF8String:argv[argc - 1]];
                    curl = [[NECurl alloc] initWithURL:urlString];
                }
                [curl setOutputFormat:[NSString stringWithUTF8String:optarg]];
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
    
    // Get URL from last argument if not already created
    if (!curl) {
        if (optind < argc) {
            urlString = [NSString stringWithUTF8String:argv[optind]];
        } else {
            fprintf(stderr, "%sError: No URL specified%s\n", ANSI_RED, ANSI_RESET);
            printUsage(argv[0]);
            [pool drain];
            return 1;
        }
        curl = [[NECurl alloc] initWithURL:urlString];
    }
    
    // Apply JSON mode if set
    if (jsonMode && jsonData) {
        [curl setJSONData:jsonData];
        if (!curl->method || [curl->method isEqualToString:@"GET"]) {
            [curl setMethod:@"POST"];
        }
    }
    
    // Apply compressed if set
    if (compressed) {
        curl->requestCompressed = YES;
    }
    
    // Execute request
    BOOL success = [curl execute];
    
    [curl release];
    [pool drain];
    
    return success ? 0 : 1;
}