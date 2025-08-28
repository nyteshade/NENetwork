/*
 * TestBasic.m
 * Basic test to debug segmentation faults
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o TestBasic TestBasic.m
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"NENetwork Basic Test");
    NSLog(@"====================\n");
    
    // Test 1: Create NEURL
    NSLog(@"Test 1: Creating NEURL...");
    NEURL *url = [NEURL URLWithString:@"http://example.com"];
    if (url) {
        NSLog(@"  Success: URL created");
        NSLog(@"  Absolute string: %@", [url absoluteString]);
        NSLog(@"  Host: %@", [url host]);
        NSLog(@"  Scheme: %@", [url scheme]);
        NSLog(@"  Path: %@", [url path]);
    } else {
        NSLog(@"  FAILED: Could not create URL");
    }
    
    // Test 2: Create NEURLRequest
    NSLog(@"\nTest 2: Creating NEURLRequest...");
    if (url) {
        NEURLRequest *request = [NEURLRequest requestWithURL:url];
        if (request) {
            NSLog(@"  Success: Request created");
            NSLog(@"  URL: %@", [[request URL] absoluteString]);
            NSLog(@"  Method: %@", [request HTTPMethod]);
        } else {
            NSLog(@"  FAILED: Could not create request");
        }
    }
    
    // Test 3: JSON parsing
    NSLog(@"\nTest 3: JSON parsing...");
    NSDictionary *dict = [NSDictionary dictionaryWithObjectsAndKeys:
        @"value1", @"key1",
        @"value2", @"key2",
        nil];
    
    NSString *jsonString = [dict JSONString];
    if (jsonString) {
        NSLog(@"  Success: JSON created: %@", jsonString);
        
        id parsed = [jsonString JSONValue];
        if (parsed) {
            NSLog(@"  Success: JSON parsed back");
        } else {
            NSLog(@"  FAILED: Could not parse JSON");
        }
    } else {
        NSLog(@"  FAILED: Could not create JSON");
    }
    
    NSLog(@"\n====================");
    NSLog(@"Basic tests complete");
    
    [pool drain];
    return 0;
}