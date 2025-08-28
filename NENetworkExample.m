//
//  NENetworkExample.m
//  NENetwork Framework Example
//
//  Example usage of NENetwork framework with modern helpers
//

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>
#import <NENetwork/NENetworkSession.h>

// Example delegate implementation
@interface NetworkSessionDelegate : NSObject <NENetworkSessionDelegate>
@end

@implementation NetworkSessionDelegate

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didCompleteWithData:(NSData *)data response:(NEURLResponse *)response error:(NSError *)error {
    if (error) {
        NSLog(@"Task %@ failed: %@", [task identifier], [error localizedDescription]);
        return;
    }
    
    NSString *responseString = [[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] autorelease];
    NSLog(@"Task %@ completed with response: %@", [task identifier], responseString);
}

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveJSONObject:(id)jsonObject response:(NEURLResponse *)response error:(NSError *)error {
    if (error) {
        NSLog(@"Task %@ JSON parse failed: %@", [task identifier], [error localizedDescription]);
        return;
    }
    
    NSLog(@"Task %@ received JSON: %@", [task identifier], jsonObject);
}

@end

void demonstrateBasicUsage() {
    NSLog(@"\n=== Basic URL and JSON Handling ===");
    
    // Using NEURL with modern conveniences
    NEURL *url = [NEURL URLWithString:@"https://api.github.com/repos/apple/swift?tab=readme"];
    NSLog(@"URL Components:");
    NSLog(@"  Scheme: %@", [url scheme]);
    NSLog(@"  Host: %@", [url host]);
    NSLog(@"  Path: %@", [url path]);
    NSLog(@"  Query params: %@", [url queryParameters]);
    NSLog(@"  Tab parameter: %@", [url valueForQueryParameter:@"tab"]);
    
    // URL manipulation
    NEURL *newURL = [url URLByAppendingPathComponent:@"releases"];
    NSLog(@"  New path: %@", [newURL path]);
    
    // JSON handling
    NSDictionary *userData = [NSDictionary dictionaryWithObjectsAndKeys:
        @"John Doe", @"name",
        [NSNumber numberWithInt:30], @"age",
        @"john@example.com", @"email",
        [NSArray arrayWithObjects:@"coding", @"music", @"travel", nil], @"hobbies",
        nil];
    
    NSString *json = [userData JSONString];
    NSLog(@"\nJSON String: %@", json);
    
    // Pretty printed JSON
    NSString *prettyJSON = [NEJSON stringWithJSONObject:userData 
                                               options:NEJSONWritingPrettyPrinted 
                                                 error:nil];
    NSLog(@"\nPretty JSON:\n%@", prettyJSON);
}

void demonstrateModernRequestBuilding() {
    NSLog(@"\n=== Modern Request Building ===");
    
    // Create a modern request with helpers
    NEURL *apiURL = [NEURL URLWithString:@"https://api.example.com/v1/users"];
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:apiURL];
    
    // Set authentication
    [request ne_setBearerToken:@"your-api-token-here"];
    
    // Set JSON body
    NSDictionary *requestBody = [NSDictionary dictionaryWithObjectsAndKeys:
        @"newuser", @"username",
        @"user@example.com", @"email",
        nil];
    [request ne_setJSONBody:requestBody error:nil];
    
    NSLog(@"Request configured:");
    NSLog(@"  Method: %@", [request HTTPMethod]);
    NSLog(@"  Headers: %@", [request allHTTPHeaderFields]);
    NSLog(@"  Body: %@", [[NSString alloc] initWithData:[request HTTPBody] encoding:NSUTF8StringEncoding]);
    
    // Form data request
    NEMutableURLRequest *formRequest = [NEMutableURLRequest requestWithURL:apiURL];
    NSDictionary *formData = [NSDictionary dictionaryWithObjectsAndKeys:
        @"value1", @"field1",
        @"value2", @"field2",
        nil];
    [formRequest ne_setFormData:formData];
    
    NSLog(@"\nForm Request:");
    NSLog(@"  Content-Type: %@", [formRequest valueForHTTPHeaderField:@"Content-Type"]);
    NSLog(@"  Body: %@", [[NSString alloc] initWithData:[formRequest HTTPBody] encoding:NSUTF8StringEncoding]);
}

void demonstrateURLCategories() {
    NSLog(@"\n=== URL Categories and Extensions ===");
    
    // Using NSURL with NENetwork extensions
    NSURL *baseURL = [NSURL URLWithString:@"https://api.example.com/search"];
    
    // Add query parameters
    NSDictionary *params = [NSDictionary dictionaryWithObjectsAndKeys:
        @"swift", @"q",
        @"stars", @"sort",
        @"10", @"limit",
        nil];
    
    NSURL *searchURL = [baseURL ne_URLByAppendingQueryParameters:params];
    NSLog(@"Search URL: %@", [searchURL absoluteString]);
    
    // Extract query parameters from existing URL
    NSDictionary *extractedParams = [searchURL ne_queryParameters];
    NSLog(@"Extracted params: %@", extractedParams);
    
    // URL encoding helpers
    NSString *textToEncode = @"Hello World! Special chars: & = ?";
    NSString *encoded = [textToEncode ne_stringByURLEncoding];
    NSString *decoded = [encoded ne_stringByURLDecoding];
    NSLog(@"\nURL Encoding:");
    NSLog(@"  Original: %@", textToEncode);
    NSLog(@"  Encoded: %@", encoded);
    NSLog(@"  Decoded: %@", decoded);
}

void demonstrateNetworkSession() {
    NSLog(@"\n=== NENetworkSession (Delegate-based API) ===");
    NSLog(@"Note: Real network calls require a run loop.\n");
    
    NENetworkSession *session = [NENetworkSession sharedSession];
    
    // Configure session
    [session setBaseURL:@"https://api.github.com"];
    [session setDefaultTimeout:30.0];
    [session setDefaultHeader:@"your-token" forKey:@"X-API-Key"];
    
    // Set up delegate
    NetworkSessionDelegate *delegate = [[NetworkSessionDelegate alloc] init];
    [session setDelegate:delegate];
    
    NSLog(@"Session configured:");
    NSLog(@"  Base URL: %@", [session baseURL]);
    NSLog(@"  Default timeout: %.0f seconds", [session defaultTimeout]);
    NSLog(@"  Default headers: %@", [session defaultHeaders]);
    
    // Example: Simple GET request (async with delegate)
    /*
    NENetworkTask *task = [session GET:@"/users/github"];
    [task setUserInfo:@"GetUserTask"];
    NSLog(@"Started task: %@", [task identifier]);
    */
    
    // Example: GET with parameters
    /*
    NSDictionary *searchParams = [NSDictionary dictionaryWithObjectsAndKeys:
        @"language:swift", @"q",
        @"stars", @"sort",
        nil];
    
    NENetworkTask *searchTask = [session GET:@"/search/repositories" parameters:searchParams];
    [searchTask setUserInfo:@"SearchTask"];
    */
    
    // Example: POST JSON
    /*
    NSDictionary *newIssue = [NSDictionary dictionaryWithObjectsAndKeys:
        @"Bug Report", @"title",
        @"Found a bug in the system", @"body",
        [NSArray arrayWithObjects:@"bug", @"high-priority", nil], @"labels",
        nil];
    
    NENetworkTask *postTask = [session POSTJSON:@"/repos/owner/repo/issues" jsonObject:newIssue];
    [postTask setUserInfo:@"CreateIssueTask"];
    */
    
    // Example: Synchronous request
    NSLog(@"\nSynchronous request example:");
    NEURL *syncURL = [NEURL URLWithString:@"https://httpbin.org/get"];
    NEURLRequest *syncRequest = [NEURLRequest requestWithURL:syncURL];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:syncRequest returningResponse:&response error:&error];
    
    if (data && !error) {
        NSLog(@"Synchronous request would return data of length: %lu", (unsigned long)[data length]);
    } else {
        NSLog(@"Synchronous request would fail with error: %@", error);
    }
    
    [delegate release];
}

void demonstrateJSONHelpers() {
    NSLog(@"\n=== Advanced JSON Features ===");
    
    // Complex nested structure
    NSDictionary *apiResponse = [NSDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithBool:YES], @"success",
        [NSDictionary dictionaryWithObjectsAndKeys:
            [NSNumber numberWithInt:200], @"code",
            @"OK", @"message",
            nil], @"status",
        [NSArray arrayWithObjects:
            [NSDictionary dictionaryWithObjectsAndKeys:
                [NSNumber numberWithInt:1], @"id",
                @"Item 1", @"name",
                [NSNumber numberWithDouble:19.99], @"price",
                nil],
            [NSDictionary dictionaryWithObjectsAndKeys:
                [NSNumber numberWithInt:2], @"id",
                @"Item 2", @"name",
                [NSNumber numberWithDouble:29.99], @"price",
                nil],
            nil], @"items",
        [NSNull null], @"error",
        nil];
    
    // Convert to JSON
    NSString *jsonString = [NEJSON stringWithJSONObject:apiResponse 
                                               options:NEJSONWritingPrettyPrinted 
                                                 error:nil];
    NSLog(@"API Response JSON:\n%@", jsonString);
    
    // Parse back
    NSDictionary *parsed = [jsonString JSONValue];
    NSLog(@"\nParsed back successfully: %@", parsed ? @"YES" : @"NO");
    
    // Access nested values
    NSNumber *statusCode = [[parsed objectForKey:@"status"] objectForKey:@"code"];
    NSLog(@"Status code: %@", statusCode);
    
    NSArray *items = [parsed objectForKey:@"items"];
    NSLog(@"Number of items: %lu", (unsigned long)[items count]);
    
    NSEnumerator *itemEnum = [items objectEnumerator];
    NSDictionary *item;
    while ((item = [itemEnum nextObject])) {
        NSLog(@"  Item %@: %@ - $%.2f", 
              [item objectForKey:@"id"],
              [item objectForKey:@"name"],
              [[item objectForKey:@"price"] doubleValue]);
    }
}

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"========================================");
    NSLog(@"    NENetwork Framework Examples");
    NSLog(@"    Modern Networking for Legacy OS X");
    NSLog(@"========================================");
    
    demonstrateBasicUsage();
    demonstrateModernRequestBuilding();
    demonstrateURLCategories();
    demonstrateNetworkSession();
    demonstrateJSONHelpers();
    
    NSLog(@"\n========================================");
    NSLog(@"Examples completed successfully!");
    NSLog(@"\nNENetwork provides:");
    NSLog(@"  • NSURL/NSURLRequest subclasses with modern features");
    NSLog(@"  • Full JSON parsing and serialization");
    NSLog(@"  • LibreSSL-backed secure connections");
    NSLog(@"  • Modern convenience methods via categories");
    NSLog(@"  • Delegate-based networking session API");
    NSLog(@"  • Compatible with OS X 10.3-10.5 (Panther-Leopard)");
    NSLog(@"========================================\n");
    
    [pool drain];
    return 0;
}