//
//  NEURLRequest.h
//  NENetwork
//
//  Modern URL Request handling for legacy Mac OS X systems
//

#import <Foundation/Foundation.h>
#import "NEURL.h"

typedef enum {
    NEURLRequestUseProtocolCachePolicy = 0,
    NEURLRequestReloadIgnoringLocalCacheData = 1,
    NEURLRequestReturnCacheDataElseLoad = 2,
    NEURLRequestReturnCacheDataDontLoad = 3
} NEURLRequestCachePolicy;

// NEURLRequest is a standalone request class
@interface NEURLRequest : NSObject {
    NEURL *_URL;
    NSString *_HTTPMethod;
    NSMutableDictionary *_HTTPHeaders;
    NSData *_HTTPBody;
    NSTimeInterval _timeoutInterval;
    NEURLRequestCachePolicy _cachePolicy;
    BOOL _HTTPShouldHandleCookies;
    BOOL _HTTPShouldUsePipelining;
}

// Modern convenience initializers
+ (id)requestWithURL:(NEURL *)URL;
+ (id)requestWithURL:(NEURL *)URL cachePolicy:(NEURLRequestCachePolicy)cachePolicy timeoutInterval:(NSTimeInterval)timeoutInterval;

- (id)initWithURL:(NEURL *)URL;
- (id)initWithURL:(NEURL *)URL cachePolicy:(NEURLRequestCachePolicy)cachePolicy timeoutInterval:(NSTimeInterval)timeoutInterval;

// Properties
- (NEURL *)URL;
- (NEURLRequestCachePolicy)cachePolicy;
- (NSTimeInterval)timeoutInterval;

// HTTP specific
- (NSString *)HTTPMethod;
- (NSDictionary *)allHTTPHeaderFields;
- (NSString *)valueForHTTPHeaderField:(NSString *)field;
- (NSData *)HTTPBody;
- (NSInputStream *)HTTPBodyStream;
- (BOOL)HTTPShouldHandleCookies;
- (BOOL)HTTPShouldUsePipelining;

// Compatibility
- (NSURLRequest *)toNSURLRequest;

@end

// Mutable version
@interface NEMutableURLRequest : NEURLRequest {
}

- (void)setURL:(NEURL *)URL;
- (void)setCachePolicy:(NEURLRequestCachePolicy)cachePolicy;
- (void)setTimeoutInterval:(NSTimeInterval)timeoutInterval;

// HTTP specific
- (void)setHTTPMethod:(NSString *)method;
- (void)setAllHTTPHeaderFields:(NSDictionary *)headerFields;
- (void)setValue:(NSString *)value forHTTPHeaderField:(NSString *)field;
- (void)addValue:(NSString *)value forHTTPHeaderField:(NSString *)field;
- (void)setHTTPBody:(NSData *)data;
- (void)setHTTPBodyStream:(NSInputStream *)inputStream;
- (void)setHTTPShouldHandleCookies:(BOOL)should;
- (void)setHTTPShouldUsePipelining:(BOOL)shouldUsePipelining;

@end

// Modern convenience methods as categories
@interface NSURLRequest (NEModernConvenience)
+ (id)ne_requestWithURL:(NSURL *)URL;
+ (id)ne_GETRequestWithURL:(NSURL *)URL;
+ (id)ne_POSTRequestWithURL:(NSURL *)URL body:(NSData *)body;
+ (id)ne_JSONRequestWithURL:(NSURL *)URL method:(NSString *)method jsonObject:(id)object error:(NSError **)error;

- (BOOL)ne_isHTTPS;
- (BOOL)ne_isGET;
- (BOOL)ne_isPOST;
- (NSDictionary *)ne_HTTPHeaders;
@end

@interface NSMutableURLRequest (NEModernConvenience) 
- (void)ne_setBasicAuthWithUsername:(NSString *)username password:(NSString *)password;
- (void)ne_setBearerToken:(NSString *)token;
- (void)ne_setJSONBody:(id)jsonObject error:(NSError **)error;
- (void)ne_setFormData:(NSDictionary *)formData;
- (void)ne_addHTTPHeaders:(NSDictionary *)headers;
@end