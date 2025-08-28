//
//  NEURLConnection.h
//  NENetwork
//
//  Modern URL Connection handling with LibreSSL for legacy Mac OS X systems
//

#import <Foundation/Foundation.h>
#import "NEURLRequest.h"
#import "NEURLResponse.h"

@class NEURLConnection;

@protocol NEURLConnectionDelegate <NSObject>
@optional
- (void)connection:(NEURLConnection *)connection didReceiveResponse:(NEURLResponse *)response;
- (void)connection:(NEURLConnection *)connection didReceiveData:(NSData *)data;
- (void)connectionDidFinishLoading:(NEURLConnection *)connection;
- (void)connection:(NEURLConnection *)connection didFailWithError:(NSError *)error;

- (BOOL)connection:(NEURLConnection *)connection canAuthenticateAgainstProtectionSpace:(NSURLProtectionSpace *)protectionSpace;
- (void)connection:(NEURLConnection *)connection didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge;

- (NEURLRequest *)connection:(NEURLConnection *)connection willSendRequest:(NEURLRequest *)request redirectResponse:(NEURLResponse *)response;
@end

@interface NEURLConnection : NSObject {
    NEURLRequest *_request;
    id<NEURLConnectionDelegate> _delegate;
    NEURLResponse *_response;
    NSMutableData *_responseData;
    BOOL _isLoading;
    void *_sslContext;  // SSL context from LibreSSL
    int _socket;
}

+ (NSData *)sendSynchronousRequest:(NEURLRequest *)request returningResponse:(NEURLResponse **)response error:(NSError **)error;
+ (NEURLConnection *)connectionWithRequest:(NEURLRequest *)request delegate:(id<NEURLConnectionDelegate>)delegate;

- (id)initWithRequest:(NEURLRequest *)request delegate:(id<NEURLConnectionDelegate>)delegate;
- (id)initWithRequest:(NEURLRequest *)request delegate:(id<NEURLConnectionDelegate>)delegate startImmediately:(BOOL)startImmediately;

- (void)start;
- (void)cancel;

- (NEURLRequest *)originalRequest;
- (NEURLRequest *)currentRequest;

@end