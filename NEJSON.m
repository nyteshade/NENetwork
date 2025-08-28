//
//  NEJSON.m
//  NENetwork
//
//  JSON parsing and serialization for legacy Mac OS X systems
//

#import "NEJSON.h"

@interface NEJSONParser : NSObject {
    NSString *_jsonString;
    NSUInteger _index;
    NEJSONReadingOptions _options;
}

- (id)initWithString:(NSString *)string options:(NEJSONReadingOptions)options;
- (id)parse:(NSError **)error;

@end

@interface NEJSONWriter : NSObject

+ (NSString *)stringWithObject:(id)obj options:(NEJSONWritingOptions)options error:(NSError **)error;

@end

@implementation NEJSON

+ (BOOL)isValidJSONObject:(id)obj {
    if (!obj) return NO;
    
    if ([obj isKindOfClass:[NSArray class]]) {
        NSEnumerator *itemEnum = [obj objectEnumerator];
        id item;
        while ((item = [itemEnum nextObject])) {
            if (![self isValidJSONObject:item]) return NO;
        }
        return YES;
    } else if ([obj isKindOfClass:[NSDictionary class]]) {
        NSEnumerator *keyEnum = [obj keyEnumerator];
        NSString *key;
        while ((key = [keyEnum nextObject])) {
            if (![key isKindOfClass:[NSString class]]) return NO;
            if (![self isValidJSONObject:[obj objectForKey:key]]) return NO;
        }
        return YES;
    } else if ([obj isKindOfClass:[NSString class]] ||
               [obj isKindOfClass:[NSNumber class]] ||
               [obj isKindOfClass:[NSNull class]]) {
        return YES;
    }
    
    return NO;
}

+ (NSData *)dataWithJSONObject:(id)obj options:(NEJSONWritingOptions)options error:(NSError **)error {
    NSString *jsonString = [self stringWithJSONObject:obj options:options error:error];
    if (!jsonString) return nil;
    return [jsonString dataUsingEncoding:NSUTF8StringEncoding];
}

+ (id)JSONObjectWithData:(NSData *)data options:(NEJSONReadingOptions)options error:(NSError **)error {
    if (!data) {
        if (error) *error = [NSError errorWithDomain:@"NEJSON" code:1 
                                            userInfo:[NSDictionary dictionaryWithObject:@"Data is nil" 
                                                                                  forKey:NSLocalizedDescriptionKey]];
        return nil;
    }
    
    NSString *string = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!string) {
        [string release];
        if (error) *error = [NSError errorWithDomain:@"NEJSON" code:2 
                                            userInfo:[NSDictionary dictionaryWithObject:@"Invalid UTF-8 data" 
                                                                                  forKey:NSLocalizedDescriptionKey]];
        return nil;
    }
    
    id result = [self JSONObjectWithString:string options:options error:error];
    [string release];
    return result;
}

+ (NSString *)stringWithJSONObject:(id)obj options:(NEJSONWritingOptions)options error:(NSError **)error {
    if (![self isValidJSONObject:obj]) {
        if (error) *error = [NSError errorWithDomain:@"NEJSON" code:3 
                                            userInfo:[NSDictionary dictionaryWithObject:@"Invalid JSON object" 
                                                                                  forKey:NSLocalizedDescriptionKey]];
        return nil;
    }
    
    return [NEJSONWriter stringWithObject:obj options:options error:error];
}

+ (id)JSONObjectWithString:(NSString *)string options:(NEJSONReadingOptions)options error:(NSError **)error {
    if (!string) {
        if (error) *error = [NSError errorWithDomain:@"NEJSON" code:4 
                                            userInfo:[NSDictionary dictionaryWithObject:@"String is nil" 
                                                                                  forKey:NSLocalizedDescriptionKey]];
        return nil;
    }
    
    NEJSONParser *parser = [[NEJSONParser alloc] initWithString:string options:options];
    id result = [parser parse:error];
    [parser release];
    return result;
}

@end

@implementation NEJSONParser

- (id)initWithString:(NSString *)string options:(NEJSONReadingOptions)options {
    if (self = [super init]) {
        _jsonString = [string copy];
        _options = options;
        _index = 0;
    }
    return self;
}

- (void)dealloc {
    [_jsonString release];
    [super dealloc];
}

- (unichar)currentChar {
    if (_index >= [_jsonString length]) return 0;
    return [_jsonString characterAtIndex:_index];
}

- (void)skipWhitespace {
    while (_index < [_jsonString length]) {
        unichar c = [_jsonString characterAtIndex:_index];
        if (c != ' ' && c != '\t' && c != '\n' && c != '\r') break;
        _index++;
    }
}

- (id)parse:(NSError **)error {
    [self skipWhitespace];
    id result = [self parseValue:error];
    if (!result && error && !*error) {
        *error = [NSError errorWithDomain:@"NEJSON" code:5 
                                  userInfo:[NSDictionary dictionaryWithObject:@"Invalid JSON" 
                                                                        forKey:NSLocalizedDescriptionKey]];
    }
    return result;
}

- (id)parseValue:(NSError **)error {
    [self skipWhitespace];
    
    unichar c = [self currentChar];
    if (c == '"') return [self parseString:error];
    if (c == '{') return [self parseDictionary:error];
    if (c == '[') return [self parseArray:error];
    if (c == 't' || c == 'f') return [self parseBoolean:error];
    if (c == 'n') return [self parseNull:error];
    if (c == '-' || (c >= '0' && c <= '9')) return [self parseNumber:error];
    
    return nil;
}

- (NSString *)parseString:(NSError **)error {
    if ([self currentChar] != '"') return nil;
    _index++;
    
    NSMutableString *result = [NSMutableString string];
    BOOL mutable = (_options & NEJSONReadingMutableLeaves) != 0;
    
    while (_index < [_jsonString length]) {
        unichar c = [_jsonString characterAtIndex:_index];
        
        if (c == '"') {
            _index++;
            return mutable ? result : [[result copy] autorelease];
        }
        
        if (c == '\\') {
            _index++;
            if (_index >= [_jsonString length]) break;
            
            c = [_jsonString characterAtIndex:_index];
            switch (c) {
                case '"': case '\\': case '/':
                    [result appendFormat:@"%C", c];
                    break;
                case 'b': [result appendString:@"\b"]; break;
                case 'f': [result appendString:@"\f"]; break;
                case 'n': [result appendString:@"\n"]; break;
                case 'r': [result appendString:@"\r"]; break;
                case 't': [result appendString:@"\t"]; break;
                case 'u': {
                    _index++;
                    if (_index + 3 >= [_jsonString length]) return nil;
                    NSString *hex = [_jsonString substringWithRange:NSMakeRange(_index, 4)];
                    unsigned int code = 0;
                    [[NSScanner scannerWithString:hex] scanHexInt:&code];
                    [result appendFormat:@"%C", (unichar)code];
                    _index += 3;
                    break;
                }
                default:
                    return nil;
            }
        } else {
            [result appendFormat:@"%C", c];
        }
        _index++;
    }
    
    return nil;
}

- (NSNumber *)parseNumber:(NSError **)error {
    NSUInteger start = _index;
    BOOL hasDecimal = NO;
    BOOL hasExponent = NO;
    
    if ([self currentChar] == '-') _index++;
    
    while (_index < [_jsonString length]) {
        unichar c = [_jsonString characterAtIndex:_index];
        
        if (c >= '0' && c <= '9') {
            _index++;
        } else if (c == '.' && !hasDecimal && !hasExponent) {
            hasDecimal = YES;
            _index++;
        } else if ((c == 'e' || c == 'E') && !hasExponent) {
            hasExponent = YES;
            _index++;
            if (_index < [_jsonString length]) {
                c = [_jsonString characterAtIndex:_index];
                if (c == '+' || c == '-') _index++;
            }
        } else {
            break;
        }
    }
    
    NSString *numberStr = [_jsonString substringWithRange:NSMakeRange(start, _index - start)];
    
    if (hasDecimal || hasExponent) {
        return [NSNumber numberWithDouble:[numberStr doubleValue]];
    } else {
        return [NSNumber numberWithLongLong:[numberStr longLongValue]];
    }
}

- (id)parseBoolean:(NSError **)error {
    if (_index + 4 <= [_jsonString length]) {
        NSString *sub = [_jsonString substringWithRange:NSMakeRange(_index, 4)];
        if ([sub isEqualToString:@"true"]) {
            _index += 4;
            return [NSNumber numberWithBool:YES];
        }
    }
    
    if (_index + 5 <= [_jsonString length]) {
        NSString *sub = [_jsonString substringWithRange:NSMakeRange(_index, 5)];
        if ([sub isEqualToString:@"false"]) {
            _index += 5;
            return [NSNumber numberWithBool:NO];
        }
    }
    
    return nil;
}

- (id)parseNull:(NSError **)error {
    if (_index + 4 <= [_jsonString length]) {
        NSString *sub = [_jsonString substringWithRange:NSMakeRange(_index, 4)];
        if ([sub isEqualToString:@"null"]) {
            _index += 4;
            return [NSNull null];
        }
    }
    return nil;
}

- (NSArray *)parseArray:(NSError **)error {
    if ([self currentChar] != '[') return nil;
    _index++;
    
    BOOL mutable = (_options & NEJSONReadingMutableContainers) != 0;
    NSMutableArray *array = [NSMutableArray array];
    
    [self skipWhitespace];
    if ([self currentChar] == ']') {
        _index++;
        return mutable ? array : [[array copy] autorelease];
    }
    
    while (_index < [_jsonString length]) {
        id value = [self parseValue:error];
        if (!value) return nil;
        
        [array addObject:value];
        
        [self skipWhitespace];
        unichar c = [self currentChar];
        
        if (c == ']') {
            _index++;
            return mutable ? array : [[array copy] autorelease];
        }
        
        if (c == ',') {
            _index++;
        } else {
            return nil;
        }
    }
    
    return nil;
}

- (NSDictionary *)parseDictionary:(NSError **)error {
    if ([self currentChar] != '{') return nil;
    _index++;
    
    BOOL mutable = (_options & NEJSONReadingMutableContainers) != 0;
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    
    [self skipWhitespace];
    if ([self currentChar] == '}') {
        _index++;
        return mutable ? dict : [[dict copy] autorelease];
    }
    
    while (_index < [_jsonString length]) {
        [self skipWhitespace];
        
        NSString *key = [self parseString:error];
        if (!key) return nil;
        
        [self skipWhitespace];
        if ([self currentChar] != ':') return nil;
        _index++;
        
        id value = [self parseValue:error];
        if (!value) return nil;
        
        [dict setObject:value forKey:key];
        
        [self skipWhitespace];
        unichar c = [self currentChar];
        
        if (c == '}') {
            _index++;
            return mutable ? dict : [[dict copy] autorelease];
        }
        
        if (c == ',') {
            _index++;
        } else {
            return nil;
        }
    }
    
    return nil;
}

@end

@implementation NEJSONWriter

+ (NSString *)stringWithObject:(id)obj options:(NEJSONWritingOptions)options error:(NSError **)error {
    return [self stringForValue:obj indent:0 options:options];
}

+ (NSString *)stringForValue:(id)value indent:(NSUInteger)indent options:(NEJSONWritingOptions)options {
    if (!value || [value isKindOfClass:[NSNull class]]) {
        return @"null";
    }
    
    if ([value isKindOfClass:[NSNumber class]]) {
        // Check if boolean
        if (strcmp([value objCType], @encode(BOOL)) == 0) {
            return [value boolValue] ? @"true" : @"false";
        }
        return [value stringValue];
    }
    
    if ([value isKindOfClass:[NSString class]]) {
        return [self escapeString:value];
    }
    
    if ([value isKindOfClass:[NSArray class]]) {
        return [self stringForArray:value indent:indent options:options];
    }
    
    if ([value isKindOfClass:[NSDictionary class]]) {
        return [self stringForDictionary:value indent:indent options:options];
    }
    
    return @"null";
}

+ (NSString *)escapeString:(NSString *)string {
    NSMutableString *result = [NSMutableString stringWithString:@"\""];
    
    for (NSUInteger i = 0; i < [string length]; i++) {
        unichar c = [string characterAtIndex:i];
        
        switch (c) {
            case '"': [result appendString:@"\\\""]; break;
            case '\\': [result appendString:@"\\\\"]; break;
            case '/': [result appendString:@"\\/"]; break;
            case '\b': [result appendString:@"\\b"]; break;
            case '\f': [result appendString:@"\\f"]; break;
            case '\n': [result appendString:@"\\n"]; break;
            case '\r': [result appendString:@"\\r"]; break;
            case '\t': [result appendString:@"\\t"]; break;
            default:
                if (c < 0x20) {
                    [result appendFormat:@"\\u%04x", c];
                } else {
                    [result appendFormat:@"%C", c];
                }
                break;
        }
    }
    
    [result appendString:@"\""];
    return result;
}

+ (NSString *)stringForArray:(NSArray *)array indent:(NSUInteger)indent options:(NEJSONWritingOptions)options {
    BOOL pretty = (options & NEJSONWritingPrettyPrinted) != 0;
    NSMutableString *result = [NSMutableString stringWithString:@"["];
    
    if (pretty && [array count] > 0) [result appendString:@"\n"];
    
    for (NSUInteger i = 0; i < [array count]; i++) {
        if (pretty) {
            for (NSUInteger j = 0; j <= indent; j++) [result appendString:@"  "];
        }
        
        [result appendString:[self stringForValue:[array objectAtIndex:i] indent:indent + 1 options:options]];
        
        if (i < [array count] - 1) [result appendString:@","];
        if (pretty) [result appendString:@"\n"];
    }
    
    if (pretty && [array count] > 0) {
        for (NSUInteger j = 0; j < indent; j++) [result appendString:@"  "];
    }
    
    [result appendString:@"]"];
    return result;
}

+ (NSString *)stringForDictionary:(NSDictionary *)dict indent:(NSUInteger)indent options:(NEJSONWritingOptions)options {
    BOOL pretty = (options & NEJSONWritingPrettyPrinted) != 0;
    NSMutableString *result = [NSMutableString stringWithString:@"{"];
    
    NSArray *keys = [[dict allKeys] sortedArrayUsingSelector:@selector(compare:)];
    
    if (pretty && [keys count] > 0) [result appendString:@"\n"];
    
    for (NSUInteger i = 0; i < [keys count]; i++) {
        NSString *key = [keys objectAtIndex:i];
        
        if (pretty) {
            for (NSUInteger j = 0; j <= indent; j++) [result appendString:@"  "];
        }
        
        [result appendString:[self escapeString:key]];
        [result appendString:@":"];
        if (pretty) [result appendString:@" "];
        
        [result appendString:[self stringForValue:[dict objectForKey:key] indent:indent + 1 options:options]];
        
        if (i < [keys count] - 1) [result appendString:@","];
        if (pretty) [result appendString:@"\n"];
    }
    
    if (pretty && [keys count] > 0) {
        for (NSUInteger j = 0; j < indent; j++) [result appendString:@"  "];
    }
    
    [result appendString:@"}"];
    return result;
}

@end

@implementation NSString (NEJSON)

- (id)JSONValue {
    return [NEJSON JSONObjectWithString:self options:0 error:nil];
}

@end

@implementation NSData (NEJSON)

- (id)JSONValue {
    return [NEJSON JSONObjectWithData:self options:0 error:nil];
}

@end

@implementation NSArray (NEJSON)

- (NSString *)JSONString {
    return [NEJSON stringWithJSONObject:self options:0 error:nil];
}

- (NSData *)JSONData {
    return [NEJSON dataWithJSONObject:self options:0 error:nil];
}

@end

@implementation NSDictionary (NEJSON)

- (NSString *)JSONString {
    return [NEJSON stringWithJSONObject:self options:0 error:nil];
}

- (NSData *)JSONData {
    return [NEJSON dataWithJSONObject:self options:0 error:nil];
}

@end