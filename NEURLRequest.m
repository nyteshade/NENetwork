//
//  NEURLRequest.m
//  NENetwork
//
//  Modern URL Request handling extending NSURLRequest for legacy Mac OS X systems
//

#import "NEURLRequest.h"
#import "NEJSON.h"

@implementation NEURLRequest

+ (id)requestWithURL:(NEURL *)URL {
    return [[[self alloc] initWithURL:URL] autorelease];
}

+ (id)requestWithURL:(NEURL *)URL cachePolicy:(NEURLRequestCachePolicy)cachePolicy timeoutInterval:(NSTimeInterval)timeoutInterval {
    return [[[self alloc] initWithURL:URL cachePolicy:cachePolicy timeoutInterval:timeoutInterval] autorelease];
}

- (id)initWithURL:(NEURL *)URL {
    return [self initWithURL:URL cachePolicy:NEURLRequestUseProtocolCachePolicy timeoutInterval:60.0];
}

- (id)initWithURL:(NEURL *)URL cachePolicy:(NEURLRequestCachePolicy)cachePolicy timeoutInterval:(NSTimeInterval)timeoutInterval {
    // Try to use parent's initializer if available
    if ([NSURLRequest instancesRespondToSelector:@selector(initWithURL:cachePolicy:timeoutInterval:)]) {
        if (self = [super initWithURL:URL cachePolicy:(NSURLRequestCachePolicy)cachePolicy timeoutInterval:timeoutInterval]) {
            _URL = [URL retain];
            _cachePolicy = cachePolicy;
            _timeoutInterval = timeoutInterval;
            _HTTPMethod = [@"GET" copy];
            _HTTPHeaders = [[NSMutableDictionary alloc] init];
            _HTTPShouldHandleCookies = YES;
            _HTTPShouldUsePipelining = NO;
        }
    } else {
        // Fallback for older systems
        if (self = [super init]) {
            _URL = [URL retain];
            _cachePolicy = cachePolicy;
            _timeoutInterval = timeoutInterval;
            _HTTPMethod = [@"GET" copy];
            _HTTPHeaders = [[NSMutableDictionary alloc] init];
            _HTTPShouldHandleCookies = YES;
            _HTTPShouldUsePipelining = NO;
        }
    }
    return self;
}

- (void)dealloc {
    [_URL release];
    [_HTTPMethod release];
    [_HTTPHeaders release];
    [_HTTPBody release];
    [super dealloc];
}

- (NEURL *)URL {
    if (_URL) {
        return [[_URL retain] autorelease];
    }
    // Try to get from parent
    NSURL *parentURL = [super URL];
    if (parentURL) {
        return [NEURL URLWithString:[parentURL absoluteString]];
    }
    return nil;
}

- (NEURLRequestCachePolicy)cachePolicy {
    return _cachePolicy;
}

- (NSTimeInterval)timeoutInterval {
    return _timeoutInterval;
}

- (NSString *)HTTPMethod {
    if (_HTTPMethod) {
        return [[_HTTPMethod copy] autorelease];
    }
    // Try parent
    if ([super respondsToSelector:@selector(HTTPMethod)]) {
        return [super HTTPMethod];
    }
    return @"GET";
}

- (NSDictionary *)allHTTPHeaderFields {
    return [[_HTTPHeaders copy] autorelease];
}

- (NSString *)valueForHTTPHeaderField:(NSString *)field {
    // Case-insensitive header lookup
    NSEnumerator *keyEnum = [_HTTPHeaders keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        if ([key caseInsensitiveCompare:field] == NSOrderedSame) {
            return [_HTTPHeaders objectForKey:key];
        }
    }
    
    // Try parent
    if ([super respondsToSelector:@selector(valueForHTTPHeaderField:)]) {
        return [super valueForHTTPHeaderField:field];
    }
    
    return nil;
}

- (NSData *)HTTPBody {
    if (_HTTPBody) {
        return [[_HTTPBody retain] autorelease];
    }
    // Try parent
    if ([super respondsToSelector:@selector(HTTPBody)]) {
        return [super HTTPBody];
    }
    return nil;
}

- (NSInputStream *)HTTPBodyStream {
    // Try parent
    if ([super respondsToSelector:@selector(HTTPBodyStream)]) {
        return [super HTTPBodyStream];
    }
    return nil;
}

- (BOOL)HTTPShouldHandleCookies {
    return _HTTPShouldHandleCookies;
}

- (BOOL)HTTPShouldUsePipelining {
    return _HTTPShouldUsePipelining;
}

- (id)copyWithZone:(NSZone *)zone {
    NEURLRequest *copy = [[NEURLRequest allocWithZone:zone] init];
    copy->_URL = [_URL retain];
    copy->_HTTPMethod = [_HTTPMethod copy];
    copy->_HTTPHeaders = [_HTTPHeaders mutableCopy];
    copy->_HTTPBody = [_HTTPBody retain];
    copy->_timeoutInterval = _timeoutInterval;
    copy->_cachePolicy = _cachePolicy;
    copy->_HTTPShouldHandleCookies = _HTTPShouldHandleCookies;
    copy->_HTTPShouldUsePipelining = _HTTPShouldUsePipelining;
    return copy;
}

- (id)mutableCopyWithZone:(NSZone *)zone {
    NEMutableURLRequest *copy = [[NEMutableURLRequest allocWithZone:zone] initWithURL:[self URL]];
    [copy setHTTPMethod:[self HTTPMethod]];
    [copy setAllHTTPHeaderFields:[self allHTTPHeaderFields]];
    [copy setHTTPBody:[self HTTPBody]];
    [copy setTimeoutInterval:[self timeoutInterval]];
    [copy setCachePolicy:[self cachePolicy]];
    [copy setHTTPShouldHandleCookies:[self HTTPShouldHandleCookies]];
    [copy setHTTPShouldUsePipelining:[self HTTPShouldUsePipelining]];
    return copy;
}

@end

@implementation NEMutableURLRequest

- (void)setURL:(NEURL *)URL {
    if (_URL != URL) {
        [_URL release];
        _URL = [URL retain];
    }
}

- (void)setCachePolicy:(NEURLRequestCachePolicy)cachePolicy {
    _cachePolicy = cachePolicy;
}

- (void)setTimeoutInterval:(NSTimeInterval)timeoutInterval {
    _timeoutInterval = timeoutInterval;
}

- (void)setHTTPMethod:(NSString *)method {
    if (_HTTPMethod != method) {
        [_HTTPMethod release];
        _HTTPMethod = [method copy];
    }
}

- (void)setAllHTTPHeaderFields:(NSDictionary *)headerFields {
    [_HTTPHeaders removeAllObjects];
    if (headerFields) {
        [_HTTPHeaders addEntriesFromDictionary:headerFields];
    }
}

- (void)setValue:(NSString *)value forHTTPHeaderField:(NSString *)field {
    if (value) {
        [_HTTPHeaders setObject:value forKey:field];
    } else {
        [_HTTPHeaders removeObjectForKey:field];
    }
}

- (void)addValue:(NSString *)value forHTTPHeaderField:(NSString *)field {
    NSString *existingValue = [self valueForHTTPHeaderField:field];
    if (existingValue) {
        NSString *newValue = [NSString stringWithFormat:@"%@, %@", existingValue, value];
        [self setValue:newValue forHTTPHeaderField:field];
    } else {
        [self setValue:value forHTTPHeaderField:field];
    }
}

- (void)setHTTPBody:(NSData *)data {
    if (_HTTPBody != data) {
        [_HTTPBody release];
        _HTTPBody = [data retain];
    }
}

- (void)setHTTPBodyStream:(NSInputStream *)inputStream {
    // Would need to implement stream support
    // For now, this is a no-op
}

- (void)setHTTPShouldHandleCookies:(BOOL)should {
    _HTTPShouldHandleCookies = should;
}

- (void)setHTTPShouldUsePipelining:(BOOL)shouldUsePipelining {
    _HTTPShouldUsePipelining = shouldUsePipelining;
}

@end

// Category implementations
@implementation NSURLRequest (NEModernConvenience)

+ (id)ne_requestWithURL:(NSURL *)URL {
    return [NEURLRequest requestWithURL:(NEURL *)URL];
}

+ (id)ne_GETRequestWithURL:(NSURL *)URL {
    return [NEURLRequest requestWithURL:(NEURL *)URL];
}

+ (id)ne_POSTRequestWithURL:(NSURL *)URL body:(NSData *)body {
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:(NEURL *)URL];
    [request setHTTPMethod:@"POST"];
    [request setHTTPBody:body];
    return request;
}

+ (id)ne_JSONRequestWithURL:(NSURL *)URL method:(NSString *)method jsonObject:(id)object error:(NSError **)error {
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:(NEURL *)URL];
    [request setHTTPMethod:method];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    
    if (object) {
        NSData *jsonData = [NEJSON dataWithJSONObject:object options:0 error:error];
        if (!jsonData) {
            return nil;
        }
        [request setHTTPBody:jsonData];
    }
    
    return request;
}

- (BOOL)ne_isHTTPS {
    NSString *scheme = [[[self URL] scheme] lowercaseString];
    return [scheme isEqualToString:@"https"];
}

- (BOOL)ne_isGET {
    NSString *method = [self HTTPMethod];
    return !method || [method isEqualToString:@"GET"];
}

- (BOOL)ne_isPOST {
    return [[self HTTPMethod] isEqualToString:@"POST"];
}

- (NSDictionary *)ne_HTTPHeaders {
    if ([self respondsToSelector:@selector(allHTTPHeaderFields)]) {
        return [self allHTTPHeaderFields];
    }
    return [NSDictionary dictionary];
}

@end

@implementation NSMutableURLRequest (NEModernConvenience)

- (void)ne_setBasicAuthWithUsername:(NSString *)username password:(NSString *)password {
    NSString *authString = [NSString stringWithFormat:@"%@:%@", username, password];
    NSData *authData = [authString dataUsingEncoding:NSUTF8StringEncoding];
    
    // Base64 encode
    NSMutableString *base64 = [NSMutableString string];
    const uint8_t *bytes = [authData bytes];
    NSUInteger length = [authData length];
    
    static char base64Table[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    
    NSUInteger i = 0;
    while (i < length) {
        uint32_t octet_a = i < length ? bytes[i++] : 0;
        uint32_t octet_b = i < length ? bytes[i++] : 0;
        uint32_t octet_c = i < length ? bytes[i++] : 0;
        
        uint32_t triple = (octet_a << 16) + (octet_b << 8) + octet_c;
        
        [base64 appendFormat:@"%c", base64Table[(triple >> 18) & 0x3F]];
        [base64 appendFormat:@"%c", base64Table[(triple >> 12) & 0x3F]];
        [base64 appendFormat:@"%c", i - 2 < length ? base64Table[(triple >> 6) & 0x3F] : '='];
        [base64 appendFormat:@"%c", i - 1 < length ? base64Table[triple & 0x3F] : '='];
    }
    
    NSString *authHeader = [NSString stringWithFormat:@"Basic %@", base64];
    [self setValue:authHeader forHTTPHeaderField:@"Authorization"];
}

- (void)ne_setBearerToken:(NSString *)token {
    NSString *authHeader = [NSString stringWithFormat:@"Bearer %@", token];
    [self setValue:authHeader forHTTPHeaderField:@"Authorization"];
}

- (void)ne_setJSONBody:(id)jsonObject error:(NSError **)error {
    NSData *jsonData = [NEJSON dataWithJSONObject:jsonObject options:0 error:error];
    if (jsonData) {
        [self setHTTPBody:jsonData];
        [self setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    }
}

- (void)ne_setFormData:(NSDictionary *)formData {
    NSMutableArray *pairs = [NSMutableArray array];
    
    NSEnumerator *keyEnum = [formData keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        NSString *value = [[formData objectForKey:key] description];
        NSString *encodedKey = [key ne_stringByURLEncoding];
        NSString *encodedValue = [value ne_stringByURLEncoding];
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", encodedKey, encodedValue]];
    }
    
    NSString *formString = [pairs componentsJoinedByString:@"&"];
    NSData *formBody = [formString dataUsingEncoding:NSUTF8StringEncoding];
    
    [self setHTTPBody:formBody];
    [self setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
}

- (void)ne_addHTTPHeaders:(NSDictionary *)headers {
    NSEnumerator *keyEnum = [headers keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        [self setValue:[headers objectForKey:key] forHTTPHeaderField:key];
    }
}

@end