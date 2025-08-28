//
//  NEURLResponse.h
//  NENetwork
//
//  Modern URL Response handling for legacy Mac OS X systems
//

#import <Foundation/Foundation.h>
#import "NEURL.h"

@interface NEURLResponse : NSObject <NSCopying> {
    NEURL *_URL;
    NSString *_MIMEType;
    long long _expectedContentLength;
    NSString *_textEncodingName;
}

- (id)initWithURL:(NEURL *)URL MIMEType:(NSString *)MIMEType expectedContentLength:(long long)length textEncodingName:(NSString *)name;

- (NEURL *)URL;
- (NSString *)MIMEType;
- (long long)expectedContentLength;
- (NSString *)textEncodingName;
- (NSString *)suggestedFilename;

@end

@interface NEHTTPURLResponse : NEURLResponse {
    NSInteger _statusCode;
    NSDictionary *_allHeaderFields;
}

+ (NSString *)localizedStringForStatusCode:(NSInteger)statusCode;

- (id)initWithURL:(NEURL *)URL statusCode:(NSInteger)statusCode HTTPVersion:(NSString *)HTTPVersion headerFields:(NSDictionary *)headerFields;

- (NSInteger)statusCode;
- (NSDictionary *)allHeaderFields;

@end