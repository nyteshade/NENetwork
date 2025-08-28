//
//  NENetworkSession.m
//  NENetwork
//
//  Modern networking session with delegate callbacks for legacy Mac OS X systems
//

#import "NENetworkSession.h"
#import "NEJSON.h"

// Internal task implementation
@interface NENetworkTask ()
- (id)initWithRequest:(NEURLRequest *)request identifier:(NSString *)identifier;
@end

@implementation NENetworkTask

- (id)initWithRequest:(NEURLRequest *)request identifier:(NSString *)identifier {
    if (self = [super init]) {
        _request = [request retain];
        _identifier = [identifier copy];
    }
    return self;
}

- (void)dealloc {
    [_request release];
    [_identifier release];
    [_userInfo release];
    [super dealloc];
}

- (NSString *)identifier {
    return [[_identifier retain] autorelease];
}

- (NEURLRequest *)request {
    return [[_request retain] autorelease];
}

- (id)userInfo {
    return [[_userInfo retain] autorelease];
}

- (void)setUserInfo:(id)userInfo {
    if (_userInfo != userInfo) {
        [_userInfo release];
        _userInfo = [userInfo retain];
    }
}

@end

// Internal connection wrapper
@interface NENetworkConnectionWrapper : NSObject <NEURLConnectionDelegate> {
    NEURLConnection *_connection;
    NSMutableData *_receivedData;
    NEURLResponse *_response;
    NENetworkTask *_task;
    NENetworkSession *_session;
    BOOL _expectJSON;
}

- (id)initWithTask:(NENetworkTask *)task session:(NENetworkSession *)session expectJSON:(BOOL)expectJSON;
- (void)start;
- (void)cancel;

@end

@implementation NENetworkConnectionWrapper

- (id)initWithTask:(NENetworkTask *)task session:(NENetworkSession *)session expectJSON:(BOOL)expectJSON {
    if (self = [super init]) {
        _task = [task retain];
        _session = session;  // weak reference to avoid retain cycle
        _expectJSON = expectJSON;
        _receivedData = [[NSMutableData alloc] init];
        _connection = [[NEURLConnection alloc] initWithRequest:[task request] delegate:self startImmediately:NO];
    }
    return self;
}

- (void)dealloc {
    [_connection cancel];
    [_connection release];
    [_receivedData release];
    [_response release];
    [_task release];
    [super dealloc];
}

- (void)start {
    [_connection start];
}

- (void)cancel {
    [_connection cancel];
}

// NEURLConnectionDelegate methods
- (void)connection:(NEURLConnection *)connection didReceiveResponse:(NEURLResponse *)response {
    [_response release];
    _response = [response retain];
    [_receivedData setLength:0];
}

- (void)connection:(NEURLConnection *)connection didReceiveData:(NSData *)data {
    [_receivedData appendData:data];
    
    if ([[_session delegate] respondsToSelector:@selector(session:task:didReceiveData:totalBytesReceived:expectedBytes:)]) {
        NSUInteger expectedBytes = [_response expectedContentLength];
        [[_session delegate] session:_session 
                                task:_task 
                       didReceiveData:data 
                   totalBytesReceived:[_receivedData length] 
                        expectedBytes:expectedBytes];
    }
}

- (void)connectionDidFinishLoading:(NEURLConnection *)connection {
    if (_expectJSON) {
        NSError *jsonError = nil;
        id jsonObject = [NEJSON JSONObjectWithData:_receivedData options:0 error:&jsonError];
        
        if ([[_session delegate] respondsToSelector:@selector(session:task:didReceiveJSONObject:response:error:)]) {
            [[_session delegate] session:_session 
                                    task:_task 
                    didReceiveJSONObject:jsonObject 
                                response:_response 
                                   error:jsonError];
        }
    }
    
    if ([[_session delegate] respondsToSelector:@selector(session:task:didCompleteWithData:response:error:)]) {
        [[_session delegate] session:_session 
                                task:_task 
                  didCompleteWithData:[[_receivedData copy] autorelease] 
                              response:_response 
                                 error:nil];
    }
    
    [_session _removeTask:_task];
}

- (void)connection:(NEURLConnection *)connection didFailWithError:(NSError *)error {
    if ([[_session delegate] respondsToSelector:@selector(session:task:didCompleteWithData:response:error:)]) {
        [[_session delegate] session:_session 
                                task:_task 
                  didCompleteWithData:nil 
                              response:_response 
                                 error:error];
    }
    
    [_session _removeTask:_task];
}

@end

// Main implementation
static NENetworkSession *_sharedSession = nil;

@implementation NENetworkSession

+ (NENetworkSession *)sharedSession {
    if (!_sharedSession) {
        _sharedSession = [[NENetworkSession alloc] init];
    }
    return _sharedSession;
}

- (id)init {
    if (self = [super init]) {
        _activeTasks = [[NSMutableArray alloc] init];
        _defaultHeaders = [[NSMutableDictionary alloc] init];
        _defaultTimeout = 60.0;
        
        // Set default headers
        [_defaultHeaders setObject:@"NENetwork/1.0" forKey:@"User-Agent"];
        [_defaultHeaders setObject:@"application/json" forKey:@"Accept"];
    }
    return self;
}

- (void)dealloc {
    [self cancelAllTasks];
    [_activeTasks release];
    [_defaultHeaders release];
    [_baseURL release];
    [super dealloc];
}

// Property accessors
- (NSString *)baseURL {
    return [[_baseURL retain] autorelease];
}

- (void)setBaseURL:(NSString *)baseURL {
    if (_baseURL != baseURL) {
        [_baseURL release];
        _baseURL = [baseURL copy];
    }
}

- (NSTimeInterval)defaultTimeout {
    return _defaultTimeout;
}

- (void)setDefaultTimeout:(NSTimeInterval)timeout {
    _defaultTimeout = timeout;
}

- (NSDictionary *)defaultHeaders {
    return [[_defaultHeaders copy] autorelease];
}

- (id<NENetworkSessionDelegate>)delegate {
    return _delegate;
}

- (void)setDelegate:(id<NENetworkSessionDelegate>)delegate {
    _delegate = delegate;
}

- (void)setDefaultHeader:(NSString *)value forKey:(NSString *)key {
    [_defaultHeaders setObject:value forKey:key];
}

- (void)removeDefaultHeaderForKey:(NSString *)key {
    [_defaultHeaders removeObjectForKey:key];
}

- (void)clearDefaultHeaders {
    [_defaultHeaders removeAllObjects];
}

// Helper to build full URL
- (NSString *)_fullURLForPath:(NSString *)path {
    if ([path hasPrefix:@"http://"] || [path hasPrefix:@"https://"]) {
        return path;
    }
    
    if (_baseURL) {
        if ([_baseURL hasSuffix:@"/"] && [path hasPrefix:@"/"]) {
            return [NSString stringWithFormat:@"%@%@", _baseURL, [path substringFromIndex:1]];
        } else if (![_baseURL hasSuffix:@"/"] && ![path hasPrefix:@"/"]) {
            return [NSString stringWithFormat:@"%@/%@", _baseURL, path];
        } else {
            return [NSString stringWithFormat:@"%@%@", _baseURL, path];
        }
    }
    
    return path;
}

// Helper to create request with defaults
- (NEMutableURLRequest *)_requestForURL:(NSString *)URLString method:(NSString *)method {
    NSString *fullURL = [self _fullURLForPath:URLString];
    NEURL *url = [NEURL URLWithString:fullURL];
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:url];
    
    [request setHTTPMethod:method];
    [request setTimeoutInterval:_defaultTimeout];
    
    // Add default headers
    NSEnumerator *keyEnum = [_defaultHeaders keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        [request setValue:[_defaultHeaders objectForKey:key] forHTTPHeaderField:key];
    }
    
    return request;
}

// Generate unique task identifier
- (NSString *)_generateTaskIdentifier {
    static int counter = 0;
    return [NSString stringWithFormat:@"task_%d_%f", ++counter, [[NSDate date] timeIntervalSince1970]];
}

// Internal task management
- (void)_addTask:(NENetworkTask *)task wrapper:(NENetworkConnectionWrapper *)wrapper {
    [_activeTasks addObject:[NSDictionary dictionaryWithObjectsAndKeys:
                             task, @"task",
                             wrapper, @"wrapper",
                             nil]];
}

- (void)_removeTask:(NENetworkTask *)task {
    NSMutableArray *toRemove = [NSMutableArray array];
    NSEnumerator *dictEnum = [_activeTasks objectEnumerator];
    NSDictionary *dict;
    while ((dict = [dictEnum nextObject])) {
        if ([dict objectForKey:@"task"] == task) {
            [toRemove addObject:dict];
        }
    }
    [_activeTasks removeObjectsInArray:toRemove];
}

// GET requests
- (NENetworkTask *)GET:(NSString *)URLString {
    return [self GET:URLString parameters:nil];
}

- (NENetworkTask *)GET:(NSString *)URLString parameters:(NSDictionary *)parameters {
    NSString *fullURL = URLString;
    if (parameters) {
        fullURL = [URLString ne_URLByAppendingQueryParameters:parameters];
    }
    
    NEMutableURLRequest *request = [self _requestForURL:fullURL method:@"GET"];
    return [self performRequest:request];
}

- (NENetworkTask *)GETJSON:(NSString *)URLString {
    return [self GETJSON:URLString parameters:nil];
}

- (NENetworkTask *)GETJSON:(NSString *)URLString parameters:(NSDictionary *)parameters {
    NSString *fullURL = URLString;
    if (parameters) {
        fullURL = [URLString ne_URLByAppendingQueryParameters:parameters];
    }
    
    NEMutableURLRequest *request = [self _requestForURL:fullURL method:@"GET"];
    NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
    
    NENetworkConnectionWrapper *wrapper = [[NENetworkConnectionWrapper alloc] initWithTask:task session:self expectJSON:YES];
    [self _addTask:task wrapper:wrapper];
    [wrapper start];
    [wrapper release];
    
    return [task autorelease];
}

// POST requests
- (NENetworkTask *)POST:(NSString *)URLString body:(NSData *)body {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"POST"];
    [request setHTTPBody:body];
    return [self performRequest:request];
}

- (NENetworkTask *)POST:(NSString *)URLString parameters:(NSDictionary *)parameters {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"POST"];
    [request ne_setFormData:parameters];
    return [self performRequest:request];
}

- (NENetworkTask *)POSTJSON:(NSString *)URLString jsonObject:(id)jsonObject {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"POST"];
    
    NSError *error = nil;
    [request ne_setJSONBody:jsonObject error:&error];
    
    if (error) {
        // Create a failed task
        NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
        
        // Notify delegate of error
        if ([_delegate respondsToSelector:@selector(session:task:didCompleteWithData:response:error:)]) {
            [_delegate session:self task:task didCompleteWithData:nil response:nil error:error];
        }
        
        return [task autorelease];
    }
    
    NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
    
    NENetworkConnectionWrapper *wrapper = [[NENetworkConnectionWrapper alloc] initWithTask:task session:self expectJSON:YES];
    [self _addTask:task wrapper:wrapper];
    [wrapper start];
    [wrapper release];
    
    return [task autorelease];
}

// Other HTTP methods
- (NENetworkTask *)PUT:(NSString *)URLString body:(NSData *)body {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"PUT"];
    [request setHTTPBody:body];
    return [self performRequest:request];
}

- (NENetworkTask *)PUTJSON:(NSString *)URLString jsonObject:(id)jsonObject {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"PUT"];
    
    NSError *error = nil;
    [request ne_setJSONBody:jsonObject error:&error];
    
    if (error) {
        NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
        if ([_delegate respondsToSelector:@selector(session:task:didCompleteWithData:response:error:)]) {
            [_delegate session:self task:task didCompleteWithData:nil response:nil error:error];
        }
        return [task autorelease];
    }
    
    NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
    
    NENetworkConnectionWrapper *wrapper = [[NENetworkConnectionWrapper alloc] initWithTask:task session:self expectJSON:YES];
    [self _addTask:task wrapper:wrapper];
    [wrapper start];
    [wrapper release];
    
    return [task autorelease];
}

- (NENetworkTask *)DELETE:(NSString *)URLString {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"DELETE"];
    return [self performRequest:request];
}

- (NENetworkTask *)PATCH:(NSString *)URLString body:(NSData *)body {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"PATCH"];
    [request setHTTPBody:body];
    return [self performRequest:request];
}

- (NENetworkTask *)PATCHJSON:(NSString *)URLString jsonObject:(id)jsonObject {
    NEMutableURLRequest *request = [self _requestForURL:URLString method:@"PATCH"];
    
    NSError *error = nil;
    [request ne_setJSONBody:jsonObject error:&error];
    
    if (error) {
        NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
        if ([_delegate respondsToSelector:@selector(session:task:didCompleteWithData:response:error:)]) {
            [_delegate session:self task:task didCompleteWithData:nil response:nil error:error];
        }
        return [task autorelease];
    }
    
    NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
    
    NENetworkConnectionWrapper *wrapper = [[NENetworkConnectionWrapper alloc] initWithTask:task session:self expectJSON:YES];
    [self _addTask:task wrapper:wrapper];
    [wrapper start];
    [wrapper release];
    
    return [task autorelease];
}

// Custom requests
- (NENetworkTask *)performRequest:(NEURLRequest *)request {
    NENetworkTask *task = [[NENetworkTask alloc] initWithRequest:request identifier:[self _generateTaskIdentifier]];
    
    NENetworkConnectionWrapper *wrapper = [[NENetworkConnectionWrapper alloc] initWithTask:task session:self expectJSON:NO];
    [self _addTask:task wrapper:wrapper];
    [wrapper start];
    [wrapper release];
    
    return [task autorelease];
}

// Synchronous methods
- (NSData *)sendSynchronousRequest:(NEURLRequest *)request returningResponse:(NEURLResponse **)response error:(NSError **)error {
    // Convert NEURLRequest to NSURLRequest if needed for compatibility
    NSURLRequest *nsRequest = [request toNSURLRequest];
    if (nsRequest && [NSURLConnection respondsToSelector:@selector(sendSynchronousRequest:returningResponse:error:)]) {
        NSURLResponse *nsResponse = nil;
        NSData *data = [NSURLConnection sendSynchronousRequest:nsRequest returningResponse:&nsResponse error:error];
        if (nsResponse && response) {
            *response = [[[NEHTTPURLResponse alloc] initWithURL:[request URL] 
                                                    statusCode:200 
                                                   HTTPVersion:@"HTTP/1.1" 
                                                  headerFields:nil] autorelease];
        }
        return data;
    }
    // Fall back to our implementation
    return [NEURLConnection sendSynchronousRequest:request returningResponse:response error:error];
}

- (id)sendSynchronousJSONRequest:(NEURLRequest *)request returningResponse:(NEURLResponse **)response error:(NSError **)error {
    NSData *data = [self sendSynchronousRequest:request returningResponse:response error:error];
    if (!data) return nil;
    
    return [NEJSON JSONObjectWithData:data options:0 error:error];
}

// Cancel tasks
- (void)cancelTask:(NENetworkTask *)task {
    NSEnumerator *dictEnum = [_activeTasks objectEnumerator];
    NSDictionary *dict;
    while ((dict = [dictEnum nextObject])) {
        if ([dict objectForKey:@"task"] == task) {
            NENetworkConnectionWrapper *wrapper = [dict objectForKey:@"wrapper"];
            [wrapper cancel];
            break;
        }
    }
    [self _removeTask:task];
}

- (void)cancelAllTasks {
    NSEnumerator *dictEnum = [_activeTasks objectEnumerator];
    NSDictionary *dict;
    while ((dict = [dictEnum nextObject])) {
        NENetworkConnectionWrapper *wrapper = [dict objectForKey:@"wrapper"];
        [wrapper cancel];
    }
    [_activeTasks removeAllObjects];
}

@end

// Category implementations
@implementation NSDictionary (NENetworkHelpers)

- (NSString *)ne_queryString {
    NSMutableArray *pairs = [NSMutableArray array];
    
    NSEnumerator *keyEnum = [self keyEnumerator];
    NSString *key;
    while ((key = [keyEnum nextObject])) {
        NSString *value = [[self objectForKey:key] description];
        NSString *encodedKey = [key ne_stringByURLEncoding];
        NSString *encodedValue = [value ne_stringByURLEncoding];
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", encodedKey, encodedValue]];
    }
    
    return [pairs componentsJoinedByString:@"&"];
}

- (NSData *)ne_formData {
    return [[self ne_queryString] dataUsingEncoding:NSUTF8StringEncoding];
}

@end

@implementation NSString (NENetworkHelpers)

- (NSString *)ne_URLByAppendingQueryParameters:(NSDictionary *)parameters {
    if (!parameters || [parameters count] == 0) {
        return self;
    }
    
    NSString *queryString = [parameters ne_queryString];
    NSString *separator = [self rangeOfString:@"?"].location == NSNotFound ? @"?" : @"&";
    return [NSString stringWithFormat:@"%@%@%@", self, separator, queryString];
}

- (NSURL *)ne_URL {
    return [NSURL URLWithString:self];
}

@end