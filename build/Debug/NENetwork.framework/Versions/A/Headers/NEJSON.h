//
//  NEJSON.h
//  NENetwork
//
//  JSON parsing and serialization for legacy Mac OS X systems
//

#import <Foundation/Foundation.h>

typedef enum {
    NEJSONWritingPrettyPrinted = (1 << 0)
} NEJSONWritingOptions;

typedef enum {
    NEJSONReadingMutableContainers = (1 << 0),
    NEJSONReadingMutableLeaves = (1 << 1),
    NEJSONReadingAllowFragments = (1 << 2)
} NEJSONReadingOptions;

@interface NEJSON : NSObject

+ (BOOL)isValidJSONObject:(id)obj;

+ (NSData *)dataWithJSONObject:(id)obj options:(NEJSONWritingOptions)options error:(NSError **)error;
+ (id)JSONObjectWithData:(NSData *)data options:(NEJSONReadingOptions)options error:(NSError **)error;

+ (NSString *)stringWithJSONObject:(id)obj options:(NEJSONWritingOptions)options error:(NSError **)error;
+ (id)JSONObjectWithString:(NSString *)string options:(NEJSONReadingOptions)options error:(NSError **)error;

@end

@interface NSString (NEJSON)
- (id)JSONValue;
@end

@interface NSData (NEJSON)
- (id)JSONValue;
@end

@interface NSArray (NEJSON)
- (NSString *)JSONString;
- (NSData *)JSONData;
@end

@interface NSDictionary (NEJSON)
- (NSString *)JSONString;
- (NSData *)JSONData;
@end