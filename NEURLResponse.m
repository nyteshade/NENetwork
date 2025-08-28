//
//  NEURLResponse.m
//  NENetwork
//
//  Modern URL Response handling for legacy Mac OS X systems
//

#import "NEURLResponse.h"

@implementation NEURLResponse

- (id)initWithURL:(NEURL *)URL MIMEType:(NSString *)MIMEType expectedContentLength:(long long)length textEncodingName:(NSString *)name {
    if (self = [super init]) {
        _URL = [URL retain];
        _MIMEType = [MIMEType copy];
        _expectedContentLength = length;
        _textEncodingName = [name copy];
    }
    return self;
}

- (void)dealloc {
    [_URL release];
    [_MIMEType release];
    [_textEncodingName release];
    [super dealloc];
}

- (NEURL *)URL {
    return [[_URL retain] autorelease];
}

- (NSString *)MIMEType {
    return [[_MIMEType copy] autorelease];
}

- (long long)expectedContentLength {
    return _expectedContentLength;
}

- (NSString *)textEncodingName {
    return [[_textEncodingName copy] autorelease];
}

- (NSString *)suggestedFilename {
    NSString *filename = [[self URL] lastPathComponent];
    if (!filename || [filename length] == 0) {
        filename = @"unknown";
    }
    return filename;
}

- (id)copyWithZone:(NSZone *)zone {
    NEURLResponse *copy = [[[self class] allocWithZone:zone] init];
    copy->_URL = [_URL retain];
    copy->_MIMEType = [_MIMEType copy];
    copy->_expectedContentLength = _expectedContentLength;
    copy->_textEncodingName = [_textEncodingName copy];
    return copy;
}

@end

@implementation NEHTTPURLResponse

+ (NSString *)localizedStringForStatusCode:(NSInteger)statusCode {
    switch (statusCode) {
        case 200: return @"OK";
        case 201: return @"Created";
        case 202: return @"Accepted";
        case 204: return @"No Content";
        case 301: return @"Moved Permanently";
        case 302: return @"Found";
        case 304: return @"Not Modified";
        case 400: return @"Bad Request";
        case 401: return @"Unauthorized";
        case 403: return @"Forbidden";
        case 404: return @"Not Found";
        case 500: return @"Internal Server Error";
        case 502: return @"Bad Gateway";
        case 503: return @"Service Unavailable";
        default: return @"HTTP Error";
    }
}

- (id)initWithURL:(NEURL *)URL statusCode:(NSInteger)statusCode HTTPVersion:(NSString *)HTTPVersion headerFields:(NSDictionary *)headerFields {
    NSString *contentType = [headerFields objectForKey:@"Content-Type"];
    NSString *mimeType = nil;
    NSString *charset = nil;
    
    if (contentType) {
        NSArray *components = [contentType componentsSeparatedByString:@";"];
        if ([components count] > 0) {
            mimeType = [[components objectAtIndex:0] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        }
        if ([components count] > 1) {
            NSString *charsetPart = [components objectAtIndex:1];
            NSRange range = [charsetPart rangeOfString:@"charset="];
            if (range.location != NSNotFound) {
                charset = [[charsetPart substringFromIndex:range.location + range.length] 
                          stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            }
        }
    }
    
    long long contentLength = -1;
    NSString *contentLengthStr = [headerFields objectForKey:@"Content-Length"];
    if (contentLengthStr) {
        contentLength = [contentLengthStr longLongValue];
    }
    
    if (self = [super initWithURL:URL MIMEType:mimeType expectedContentLength:contentLength textEncodingName:charset]) {
        _statusCode = statusCode;
        _allHeaderFields = [headerFields copy];
    }
    return self;
}

- (void)dealloc {
    [_allHeaderFields release];
    [super dealloc];
}

- (NSInteger)statusCode {
    return _statusCode;
}

- (NSDictionary *)allHeaderFields {
    return [[_allHeaderFields copy] autorelease];
}

- (id)copyWithZone:(NSZone *)zone {
    NEHTTPURLResponse *copy = [super copyWithZone:zone];
    copy->_statusCode = _statusCode;
    copy->_allHeaderFields = [_allHeaderFields copy];
    return copy;
}

@end