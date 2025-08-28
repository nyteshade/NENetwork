/*
 * SimpleGET.m
 * Demonstrates basic HTTP GET request using NENetwork
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o SimpleGET SimpleGET.m
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"NENetwork Simple GET Example");
    NSLog(@"============================\n");
    
    // Create a URL
    NEURL *url = [NEURL URLWithString:@"http://httpbin.org/get"];
    NSLog(@"Fetching: %@", [url absoluteString]);
    
    // Create a request
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    // Send synchronous request
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [NEURLConnection sendSynchronousRequest:request 
                                          returningResponse:&response 
                                                      error:&error];
    
    if (error) {
        NSLog(@"Error: %@", [error localizedDescription]);
    } else {
        NSLog(@"\nResponse Status Code: %ld", (long)[(NEHTTPURLResponse *)response statusCode]);
        NSLog(@"Response Headers: %@", [(NEHTTPURLResponse *)response allHeaderFields]);
        
        NSString *responseString = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        NSLog(@"\nResponse Body:\n%@", responseString);
        [responseString release];
        
        // Parse as JSON if possible
        id json = [data JSONValue];
        if (json) {
            NSLog(@"\nParsed JSON Response:");
            NSLog(@"  Origin: %@", [json objectForKey:@"origin"]);
            NSLog(@"  URL: %@", [json objectForKey:@"url"]);
            
            NSDictionary *headers = [json objectForKey:@"headers"];
            if (headers) {
                NSLog(@"  Request Headers Seen by Server:");
                NSEnumerator *keyEnum = [headers keyEnumerator];
                NSString *key;
                while ((key = [keyEnum nextObject])) {
                    NSLog(@"    %@: %@", key, [headers objectForKey:key]);
                }
            }
        }
    }
    
    [pool drain];
    return 0;
}