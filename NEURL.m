//
//  NEURL.m
//  NENetwork
//
//  Modern URL handling extending NSURL for legacy Mac OS X systems
//

#import "NEURL.h"

@implementation NEURL

+ (id)URLWithString:(NSString *)URLString {
    return [[[self alloc] initWithString:URLString] autorelease];
}

+ (id)URLWithString:(NSString *)URLString relativeToURL:(NEURL *)baseURL {
    return [[[self alloc] initWithString:URLString relativeToURL:baseURL] autorelease];
}

+ (id)fileURLWithPath:(NSString *)path {
    return [self fileURLWithPath:path isDirectory:NO];
}

+ (id)fileURLWithPath:(NSString *)path isDirectory:(BOOL)isDir {
    NSMutableString *urlString = [NSMutableString stringWithString:@"file://"];
    if (![path hasPrefix:@"/"]) {
        [urlString appendString:@"/"];
    }
    [urlString appendString:path];
    if (isDir && ![path hasSuffix:@"/"]) {
        [urlString appendString:@"/"];
    }
    return [[[self alloc] initWithString:urlString] autorelease];
}

- (id)initWithString:(NSString *)URLString {
    return [self initWithString:URLString relativeToURL:nil];
}

- (id)initWithString:(NSString *)URLString relativeToURL:(NEURL *)baseURL {
    if (self = [super init]) {
        if (!URLString || [URLString length] == 0) {
            [self release];
            return nil;
        }
        
        // Handle relative URLs
        if (baseURL && ![URLString hasPrefix:@"http://"] && ![URLString hasPrefix:@"https://"] && 
            ![URLString hasPrefix:@"file://"] && ![URLString hasPrefix:@"ftp://"]) {
            NSString *baseStr = [baseURL absoluteString];
            if ([URLString hasPrefix:@"/"]) {
                // Absolute path
                NSString *scheme = [baseURL scheme];
                NSString *host = [baseURL host];
                NSNumber *port = [baseURL port];
                NSMutableString *fullURL = [NSMutableString string];
                if (scheme) [fullURL appendFormat:@"%@://", scheme];
                if (host) [fullURL appendString:host];
                if (port) [fullURL appendFormat:@":%@", port];
                [fullURL appendString:URLString];
                _absoluteString = [fullURL copy];
            } else {
                // Relative path
                NSString *basePath = [baseURL path];
                NSString *newPath = [[basePath stringByDeletingLastPathComponent] stringByAppendingPathComponent:URLString];
                NSMutableString *fullURL = [NSMutableString string];
                if ([baseURL scheme]) [fullURL appendFormat:@"%@://", [baseURL scheme]];
                if ([baseURL host]) [fullURL appendString:[baseURL host]];
                if ([baseURL port]) [fullURL appendFormat:@":%@", [baseURL port]];
                [fullURL appendString:newPath];
                if ([baseURL query]) [fullURL appendFormat:@"?%@", [baseURL query]];
                if ([baseURL fragment]) [fullURL appendFormat:@"#%@", [baseURL fragment]];
                _absoluteString = [fullURL copy];
            }
        } else {
            _absoluteString = [URLString copy];
        }
        
        [self _parseURL:_absoluteString];
    }
    return self;
}

- (id)initWithScheme:(NSString *)scheme host:(NSString *)host path:(NSString *)path {
    NSMutableString *urlString = [NSMutableString string];
    if (scheme) [urlString appendFormat:@"%@://", scheme];
    if (host) [urlString appendString:host];
    if (path) {
        if (![path hasPrefix:@"/"]) [urlString appendString:@"/"];
        [urlString appendString:path];
    }
    return [self initWithString:urlString];
}

- (void)dealloc {
    [_absoluteString release];
    [_scheme release];
    [_host release];
    [_port release];
    [_path release];
    [_query release];
    [_fragment release];
    [_user release];
    [_password release];
    [super dealloc];
}

- (void)_parseURL:(NSString *)urlString {
    if (!urlString) return;
    
    [_absoluteString release];
    _absoluteString = [urlString copy];
    
    NSString *workingString = urlString;
    NSRange range;
    
    // Parse scheme
    range = [workingString rangeOfString:@"://"];
    if (range.location != NSNotFound) {
        [_scheme release];
        _scheme = [[workingString substringToIndex:range.location] copy];
        workingString = [workingString substringFromIndex:range.location + 3];
    }
    
    // Parse fragment
    range = [workingString rangeOfString:@"#"];
    if (range.location != NSNotFound) {
        [_fragment release];
        _fragment = [[workingString substringFromIndex:range.location + 1] copy];
        workingString = [workingString substringToIndex:range.location];
    }
    
    // Parse query
    range = [workingString rangeOfString:@"?"];
    if (range.location != NSNotFound) {
        [_query release];
        _query = [[workingString substringFromIndex:range.location + 1] copy];
        workingString = [workingString substringToIndex:range.location];
    }
    
    // Parse user info
    range = [workingString rangeOfString:@"@"];
    if (range.location != NSNotFound) {
        NSString *userInfo = [workingString substringToIndex:range.location];
        workingString = [workingString substringFromIndex:range.location + 1];
        
        NSRange colonRange = [userInfo rangeOfString:@":"];
        if (colonRange.location != NSNotFound) {
            [_user release];
            _user = [[userInfo substringToIndex:colonRange.location] copy];
            [_password release];
            _password = [[userInfo substringFromIndex:colonRange.location + 1] copy];
        } else {
            [_user release];
            _user = [userInfo copy];
        }
    }
    
    // Parse host and port
    range = [workingString rangeOfString:@"/"];
    NSString *hostPart;
    if (range.location != NSNotFound) {
        hostPart = [workingString substringToIndex:range.location];
        [_path release];
        _path = [[workingString substringFromIndex:range.location] copy];
    } else {
        hostPart = workingString;
        [_path release];
        _path = [@"/" copy];
    }
    
    // Check for port
    range = [hostPart rangeOfString:@":"];
    if (range.location != NSNotFound) {
        [_host release];
        _host = [[hostPart substringToIndex:range.location] copy];
        NSString *portString = [hostPart substringFromIndex:range.location + 1];
        [_port release];
        _port = [[NSNumber numberWithInt:[portString intValue]] retain];
    } else {
        [_host release];
        _host = [hostPart copy];
    }
}

// Return parsed values
- (NSString *)absoluteString {
    return [[_absoluteString copy] autorelease];
}

- (NSString *)scheme {
    return [[_scheme copy] autorelease];
}

- (NSString *)host {
    return [[_host copy] autorelease];
}

- (NSNumber *)port {
    return [[_port retain] autorelease];
}

- (NSString *)path {
    return [[_path copy] autorelease];
}

- (NSString *)query {
    return [[_query copy] autorelease];
}

- (NSString *)fragment {
    return [[_fragment copy] autorelease];
}

- (NSString *)user {
    return [[_user copy] autorelease];
}

- (NSString *)password {
    return [[_password copy] autorelease];
}

// Compatibility with NSURL
- (NSURL *)toNSURL {
    if (_absoluteString) {
        return [NSURL URLWithString:_absoluteString];
    }
    return nil;
}

// Modern convenience methods
- (NEURL *)URLByAppendingPathComponent:(NSString *)pathComponent {
    NSString *newPath = [[self path] stringByAppendingPathComponent:pathComponent];
    NSMutableString *newURL = [NSMutableString string];
    
    if ([self scheme]) [newURL appendFormat:@"%@://", [self scheme]];
    if ([self user]) {
        [newURL appendString:[self user]];
        if ([self password]) [newURL appendFormat:@":%@", [self password]];
        [newURL appendString:@"@"];
    }
    if ([self host]) [newURL appendString:[self host]];
    if ([self port]) [newURL appendFormat:@":%@", [self port]];
    [newURL appendString:newPath];
    if ([self query]) [newURL appendFormat:@"?%@", [self query]];
    if ([self fragment]) [newURL appendFormat:@"#%@", [self fragment]];
    
    return [NEURL URLWithString:newURL];
}

- (NEURL *)URLByAppendingPathExtension:(NSString *)pathExtension {
    NSString *newPath = [[self path] stringByAppendingPathExtension:pathExtension];
    NSMutableString *newURL = [NSMutableString string];
    
    if ([self scheme]) [newURL appendFormat:@"%@://", [self scheme]];
    if ([self host]) [newURL appendString:[self host]];
    if ([self port]) [newURL appendFormat:@":%@", [self port]];
    [newURL appendString:newPath];
    if ([self query]) [newURL appendFormat:@"?%@", [self query]];
    if ([self fragment]) [newURL appendFormat:@"#%@", [self fragment]];
    
    return [NEURL URLWithString:newURL];
}

- (NEURL *)URLByDeletingLastPathComponent {
    NSString *newPath = [[self path] stringByDeletingLastPathComponent];
    NSMutableString *newURL = [NSMutableString string];
    
    if ([self scheme]) [newURL appendFormat:@"%@://", [self scheme]];
    if ([self host]) [newURL appendString:[self host]];
    if ([self port]) [newURL appendFormat:@":%@", [self port]];
    [newURL appendString:newPath];
    if ([self query]) [newURL appendFormat:@"?%@", [self query]];
    if ([self fragment]) [newURL appendFormat:@"#%@", [self fragment]];
    
    return [NEURL URLWithString:newURL];
}

- (NEURL *)URLByDeletingPathExtension {
    NSString *newPath = [[self path] stringByDeletingPathExtension];
    NSMutableString *newURL = [NSMutableString string];
    
    if ([self scheme]) [newURL appendFormat:@"%@://", [self scheme]];
    if ([self host]) [newURL appendString:[self host]];
    if ([self port]) [newURL appendFormat:@":%@", [self port]];
    [newURL appendString:newPath];
    if ([self query]) [newURL appendFormat:@"?%@", [self query]];
    if ([self fragment]) [newURL appendFormat:@"#%@", [self fragment]];
    
    return [NEURL URLWithString:newURL];
}

- (NSString *)lastPathComponent {
    return [[self path] lastPathComponent];
}

- (NSString *)pathExtension {
    return [[self path] pathExtension];
}

- (NSArray *)pathComponents {
    return [[self path] pathComponents];
}

// Query string helpers
- (NSDictionary *)queryParameters {
    NSString *queryString = [self query];
    if (!queryString || [queryString length] == 0) {
        return [NSDictionary dictionary];
    }
    
    NSMutableDictionary *params = [NSMutableDictionary dictionary];
    NSArray *pairs = [queryString componentsSeparatedByString:@"&"];
    
    NSEnumerator *pairEnum = [pairs objectEnumerator];
    NSString *pair;
    while ((pair = [pairEnum nextObject])) {
        NSArray *keyValue = [pair componentsSeparatedByString:@"="];
        if ([keyValue count] == 2) {
            NSString *key = [[keyValue objectAtIndex:0] ne_stringByURLDecoding];
            NSString *value = [[keyValue objectAtIndex:1] ne_stringByURLDecoding];
            [params setObject:value forKey:key];
        } else if ([keyValue count] == 1) {
            NSString *key = [[keyValue objectAtIndex:0] ne_stringByURLDecoding];
            [params setObject:@"" forKey:key];
        }
    }
    
    return params;
}

- (NSString *)valueForQueryParameter:(NSString *)parameter {
    return [[self queryParameters] objectForKey:parameter];
}

@end

// Category implementations
@implementation NSURL (NEModernAdditions)

- (NSDictionary *)ne_queryParameters {
    NEURL *neURL = [NEURL URLWithString:[self absoluteString]];
    return [neURL queryParameters];
}

- (NSString *)ne_valueForQueryParameter:(NSString *)parameter {
    return [[self ne_queryParameters] objectForKey:parameter];
}

- (NSURL *)ne_URLByAppendingQueryParameters:(NSDictionary *)parameters {
    if (!parameters || [parameters count] == 0) {
        return self;
    }
    
    NSMutableString *urlString = [NSMutableString stringWithString:[self absoluteString]];
    
    // Remove fragment if present
    NSString *fragment = nil;
    NSRange fragmentRange = [urlString rangeOfString:@"#"];
    if (fragmentRange.location != NSNotFound) {
        fragment = [urlString substringFromIndex:fragmentRange.location];
        [urlString deleteCharactersInRange:NSMakeRange(fragmentRange.location, [urlString length] - fragmentRange.location)];
    }
    
    // Add query separator
    if ([urlString rangeOfString:@"?"].location == NSNotFound) {
        [urlString appendString:@"?"];
    } else {
        [urlString appendString:@"&"];
    }
    
    // Add parameters
    NSMutableArray *pairs = [NSMutableArray array];
    NSEnumerator *keyEnum = [parameters keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        NSString *value = [[parameters objectForKey:key] description];
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", 
                         [key ne_stringByURLEncoding], 
                         [value ne_stringByURLEncoding]]];
    }
    [urlString appendString:[pairs componentsJoinedByString:@"&"]];
    
    // Re-add fragment
    if (fragment) {
        [urlString appendString:fragment];
    }
    
    return [NSURL URLWithString:urlString];
}

@end

@implementation NSString (NEURLEncoding)

- (NSString *)ne_stringByURLEncoding {
    return [self ne_stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
}

- (NSString *)ne_stringByURLDecoding {
    return [self ne_stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
}

- (NSString *)ne_stringByAddingPercentEscapesUsingEncoding:(NSStringEncoding)encoding {
    // Use the built-in method if available
    if ([self respondsToSelector:@selector(stringByAddingPercentEscapesUsingEncoding:)]) {
        return [self stringByAddingPercentEscapesUsingEncoding:encoding];
    }
    
    // Manual implementation for older systems
    NSMutableString *encoded = [NSMutableString string];
    const char *source = [self cStringUsingEncoding:encoding];
    if (!source) return self;
    
    while (*source) {
        unsigned char c = *source++;
        if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || 
            (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~') {
            [encoded appendFormat:@"%c", c];
        } else {
            [encoded appendFormat:@"%%%02X", c];
        }
    }
    
    return encoded;
}

- (NSString *)ne_stringByReplacingPercentEscapesUsingEncoding:(NSStringEncoding)encoding {
    // Use the built-in method if available
    if ([self respondsToSelector:@selector(stringByReplacingPercentEscapesUsingEncoding:)]) {
        return [self stringByReplacingPercentEscapesUsingEncoding:encoding];
    }
    
    // Manual implementation for older systems
    NSMutableString *decoded = [NSMutableString string];
    const char *source = [self UTF8String];
    
    while (*source) {
        if (*source == '%' && source[1] && source[2]) {
            int value;
            sscanf(source + 1, "%2x", &value);
            [decoded appendFormat:@"%c", value];
            source += 3;
        } else {
            [decoded appendFormat:@"%c", *source];
            source++;
        }
    }
    
    return decoded;
}

@end