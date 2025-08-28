//
//  NEURL.h
//  NENetwork
//
//  Modern URL handling for legacy Mac OS X systems
//

#import <Foundation/Foundation.h>

// NEURL is a standalone URL class with modern features
@interface NEURL : NSObject {
    NSString *_absoluteString;
    NSString *_scheme;
    NSString *_host;
    NSNumber *_port;
    NSString *_path;
    NSString *_query;
    NSString *_fragment;
    NSString *_user;
    NSString *_password;
}

// Modern convenience initializers
+ (id)URLWithString:(NSString *)URLString;
+ (id)URLWithString:(NSString *)URLString relativeToURL:(NEURL *)baseURL;
+ (id)fileURLWithPath:(NSString *)path;
+ (id)fileURLWithPath:(NSString *)path isDirectory:(BOOL)isDir;

- (id)initWithString:(NSString *)URLString;
- (id)initWithString:(NSString *)URLString relativeToURL:(NEURL *)baseURL;
- (id)initWithScheme:(NSString *)scheme host:(NSString *)host path:(NSString *)path;

// Enhanced property access
- (NSString *)absoluteString;
- (NSString *)scheme;
- (NSString *)host;
- (NSNumber *)port;
- (NSString *)path;
- (NSString *)query;
- (NSString *)fragment;
- (NSString *)user;
- (NSString *)password;

// Modern convenience methods
- (NEURL *)URLByAppendingPathComponent:(NSString *)pathComponent;
- (NEURL *)URLByAppendingPathExtension:(NSString *)pathExtension;
- (NEURL *)URLByDeletingLastPathComponent;
- (NEURL *)URLByDeletingPathExtension;
- (NSString *)lastPathComponent;
- (NSString *)pathExtension;
- (NSArray *)pathComponents;

// Query string helpers
- (NSDictionary *)queryParameters;
- (NSString *)valueForQueryParameter:(NSString *)parameter;

// Compatibility with NSURL
- (NSURL *)toNSURL;

@end

// Category on NSURL to add modern methods to existing URLs
@interface NSURL (NEModernAdditions)
- (NSDictionary *)ne_queryParameters;
- (NSString *)ne_valueForQueryParameter:(NSString *)parameter;
- (NSURL *)ne_URLByAppendingQueryParameters:(NSDictionary *)parameters;
@end

// Category for URL encoding/decoding
@interface NSString (NEURLEncoding)
- (NSString *)ne_stringByURLEncoding;
- (NSString *)ne_stringByURLDecoding;
- (NSString *)ne_stringByAddingPercentEscapesUsingEncoding:(NSStringEncoding)encoding;
- (NSString *)ne_stringByReplacingPercentEscapesUsingEncoding:(NSStringEncoding)encoding;
@end