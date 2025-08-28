//
//  NENetworkSession.h
//  NENetwork
//
//  Modern networking session with delegate callbacks for legacy Mac OS X systems
//

#import <Foundation/Foundation.h>
#import "NEURLRequest.h"
#import "NEURLResponse.h"
#import "NEURLConnection.h"

@class NENetworkSession;
@class NENetworkTask;

// Delegate protocol for handling responses
@protocol NENetworkSessionDelegate <NSObject>
@optional
- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didCompleteWithData:(NSData *)data response:(NEURLResponse *)response error:(NSError *)error;
- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveData:(NSData *)data totalBytesReceived:(NSUInteger)totalBytesReceived expectedBytes:(NSUInteger)expectedBytes;
- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveJSONObject:(id)jsonObject response:(NEURLResponse *)response error:(NSError *)error;
@end

// Task identifier
@interface NENetworkTask : NSObject {
    NSString *_identifier;
    NEURLRequest *_request;
    id _userInfo;
}

- (NSString *)identifier;
- (NEURLRequest *)request;
- (id)userInfo;
- (void)setUserInfo:(id)userInfo;

@end

@interface NENetworkSession : NSObject {
    NSMutableArray *_activeTasks;
    NSMutableDictionary *_defaultHeaders;
    NSTimeInterval _defaultTimeout;
    NSString *_baseURL;
    id<NENetworkSessionDelegate> _delegate;
}

// Singleton shared session
+ (NENetworkSession *)sharedSession;

// Session configuration
- (NSString *)baseURL;
- (void)setBaseURL:(NSString *)baseURL;
- (NSTimeInterval)defaultTimeout;
- (void)setDefaultTimeout:(NSTimeInterval)timeout;
- (NSDictionary *)defaultHeaders;
- (id<NENetworkSessionDelegate>)delegate;
- (void)setDelegate:(id<NENetworkSessionDelegate>)delegate;

- (void)setDefaultHeader:(NSString *)value forKey:(NSString *)key;
- (void)removeDefaultHeaderForKey:(NSString *)key;
- (void)clearDefaultHeaders;

// Simple GET requests
- (NENetworkTask *)GET:(NSString *)URLString;
- (NENetworkTask *)GET:(NSString *)URLString parameters:(NSDictionary *)parameters;
- (NENetworkTask *)GETJSON:(NSString *)URLString;
- (NENetworkTask *)GETJSON:(NSString *)URLString parameters:(NSDictionary *)parameters;

// Simple POST requests  
- (NENetworkTask *)POST:(NSString *)URLString body:(NSData *)body;
- (NENetworkTask *)POST:(NSString *)URLString parameters:(NSDictionary *)parameters;
- (NENetworkTask *)POSTJSON:(NSString *)URLString jsonObject:(id)jsonObject;

// Other HTTP methods
- (NENetworkTask *)PUT:(NSString *)URLString body:(NSData *)body;
- (NENetworkTask *)PUTJSON:(NSString *)URLString jsonObject:(id)jsonObject;
- (NENetworkTask *)DELETE:(NSString *)URLString;
- (NENetworkTask *)PATCH:(NSString *)URLString body:(NSData *)body;
- (NENetworkTask *)PATCHJSON:(NSString *)URLString jsonObject:(id)jsonObject;

// Custom requests
- (NENetworkTask *)performRequest:(NEURLRequest *)request;

// Synchronous convenience methods (blocking)
- (NSData *)sendSynchronousRequest:(NEURLRequest *)request returningResponse:(NEURLResponse **)response error:(NSError **)error;
- (id)sendSynchronousJSONRequest:(NEURLRequest *)request returningResponse:(NEURLResponse **)response error:(NSError **)error;

// Cancel tasks
- (void)cancelTask:(NENetworkTask *)task;
- (void)cancelAllTasks;

@end

// Category for easy API calls
@interface NSDictionary (NENetworkHelpers)
- (NSString *)ne_queryString;
- (NSData *)ne_formData;
@end

@interface NSString (NENetworkHelpers)
- (NSString *)ne_URLByAppendingQueryParameters:(NSDictionary *)parameters;
- (NSURL *)ne_URL;
@end