/*
 * AsyncDelegate.m
 * Demonstrates asynchronous networking with delegate callbacks using NENetwork
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o AsyncDelegate AsyncDelegate.m
 * 
 * Run with:
 * ./AsyncDelegate
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>

@interface AsyncAPIClient : NSObject <NENetworkSessionDelegate> {
    NENetworkSession *session;
    NSMutableDictionary *taskInfo;
    int completedTasks;
    int totalTasks;
}

- (void)performMultipleRequests;
- (void)waitForCompletion;

@end

@implementation AsyncAPIClient

- (id)init {
    if (self = [super init]) {
        session = [[NENetworkSession alloc] init];
        [session setDelegate:self];
        [session setBaseURL:@"https://httpbin.org"];
        
        taskInfo = [[NSMutableDictionary alloc] init];
        completedTasks = 0;
        totalTasks = 0;
    }
    return self;
}

- (void)dealloc {
    [session cancelAllTasks];
    [session release];
    [taskInfo release];
    [super dealloc];
}

- (void)performMultipleRequests {
    NSLog(@"Starting multiple async requests...\n");
    
    // 1. Simple GET request
    NENetworkTask *task1 = [session GET:@"/get"];
    [task1 setUserInfo:@"SimpleGET"];
    [taskInfo setObject:@"Fetching basic GET endpoint" forKey:[task1 identifier]];
    totalTasks++;
    
    // 2. GET with parameters
    NSDictionary *params = [NSDictionary dictionaryWithObjectsAndKeys:
        @"value1", @"param1",
        @"value2", @"param2",
        @"NENetwork", @"client",
        nil];
    NENetworkTask *task2 = [session GET:@"/get" parameters:params];
    [task2 setUserInfo:@"GETWithParams"];
    [taskInfo setObject:@"GET request with query parameters" forKey:[task2 identifier]];
    totalTasks++;
    
    // 3. POST JSON data
    NSDictionary *postData = [NSDictionary dictionaryWithObjectsAndKeys:
        @"NENetwork Client", @"name",
        @"1.0", @"version",
        @"Mac OS X Leopard", @"platform",
        [NSNumber numberWithBool:YES], @"async",
        nil];
    NENetworkTask *task3 = [session POSTJSON:@"/post" jsonObject:postData];
    [task3 setUserInfo:@"POSTJson"];
    [taskInfo setObject:@"POST request with JSON body" forKey:[task3 identifier]];
    totalTasks++;
    
    // 4. Request user-agent info
    NENetworkTask *task4 = [session GET:@"/user-agent"];
    [task4 setUserInfo:@"UserAgent"];
    [taskInfo setObject:@"Checking user-agent header" forKey:[task4 identifier]];
    totalTasks++;
    
    // 5. Request headers info
    NENetworkTask *task5 = [session GET:@"/headers"];
    [task5 setUserInfo:@"Headers"];
    [taskInfo setObject:@"Examining request headers" forKey:[task5 identifier]];
    totalTasks++;
    
    // 6. Delayed response (will take 2 seconds)
    NENetworkTask *task6 = [session GET:@"/delay/2"];
    [task6 setUserInfo:@"DelayedResponse"];
    [taskInfo setObject:@"Testing delayed response (2 seconds)" forKey:[task6 identifier]];
    totalTasks++;
    
    NSLog(@"Started %d async tasks\n", totalTasks);
    NSLog(@"========================================\n");
}

- (void)waitForCompletion {
    // Run the run loop until all tasks complete
    NSDate *timeout = [NSDate dateWithTimeIntervalSinceNow:30.0];
    while (completedTasks < totalTasks && [[NSDate date] compare:timeout] == NSOrderedAscending) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode 
                                  beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    }
    
    if (completedTasks < totalTasks) {
        NSLog(@"\nTimeout: Only %d/%d tasks completed", completedTasks, totalTasks);
    } else {
        NSLog(@"\nAll %d tasks completed successfully!", totalTasks);
    }
}

#pragma mark - NENetworkSessionDelegate

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveData:(NSData *)data totalBytesReceived:(NSUInteger)totalBytesReceived expectedBytes:(NSUInteger)expectedBytes {
    NSString *taskType = [task userInfo];
    NSString *description = [taskInfo objectForKey:[task identifier]];
    
    if (expectedBytes > 0) {
        float progress = (float)totalBytesReceived / (float)expectedBytes * 100.0;
        NSLog(@"[%@] Progress: %.0f%% - %@", taskType, progress, description);
    } else {
        NSLog(@"[%@] Received %lu bytes - %@", taskType, (unsigned long)totalBytesReceived, description);
    }
}

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didCompleteWithData:(NSData *)data response:(NEURLResponse *)response error:(NSError *)error {
    completedTasks++;
    NSString *taskType = [task userInfo];
    NSString *description = [taskInfo objectForKey:[task identifier]];
    
    NSLog(@"\n----- Task Completed (%d/%d) -----", completedTasks, totalTasks);
    NSLog(@"Type: %@", taskType);
    NSLog(@"Description: %@", description);
    
    if (error) {
        NSLog(@"ERROR: %@", [error localizedDescription]);
    } else {
        NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
        NSLog(@"Status Code: %ld", (long)[httpResponse statusCode]);
        NSLog(@"Response Size: %lu bytes", (unsigned long)[data length]);
        
        // Parse and display relevant data based on task type
        if ([taskType isEqualToString:@"SimpleGET"] || [taskType isEqualToString:@"GETWithParams"]) {
            id json = [data JSONValue];
            if (json) {
                NSDictionary *args = [json objectForKey:@"args"];
                if (args && [args count] > 0) {
                    NSLog(@"Query Parameters:");
                    NSEnumerator *keyEnum = [args keyEnumerator];
                    NSString *key;
                    while ((key = [keyEnum nextObject])) {
                        NSLog(@"  %@ = %@", key, [args objectForKey:key]);
                    }
                }
                NSLog(@"Origin IP: %@", [json objectForKey:@"origin"]);
            }
        } else if ([taskType isEqualToString:@"POSTJson"]) {
            id json = [data JSONValue];
            if (json) {
                id postedData = [json objectForKey:@"json"];
                if (postedData) {
                    NSLog(@"Posted JSON was received by server:");
                    NSString *prettyJSON = [NEJSON stringWithJSONObject:postedData 
                                                               options:NEJSONWritingPrettyPrinted 
                                                                 error:nil];
                    NSLog(@"%@", prettyJSON);
                }
            }
        } else if ([taskType isEqualToString:@"UserAgent"]) {
            id json = [data JSONValue];
            if (json) {
                NSLog(@"User-Agent: %@", [json objectForKey:@"user-agent"]);
            }
        } else if ([taskType isEqualToString:@"Headers"]) {
            id json = [data JSONValue];
            if (json) {
                NSDictionary *headers = [json objectForKey:@"headers"];
                if (headers) {
                    NSLog(@"Request Headers:");
                    NSEnumerator *keyEnum = [headers keyEnumerator];
                    NSString *key;
                    while ((key = [keyEnum nextObject])) {
                        NSLog(@"  %@: %@", key, [headers objectForKey:key]);
                    }
                }
            }
        } else if ([taskType isEqualToString:@"DelayedResponse"]) {
            NSLog(@"Delayed response received after 2 seconds");
        }
    }
    
    NSLog(@"-----------------------------------\n");
}

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveJSONObject:(id)jsonObject response:(NEURLResponse *)response error:(NSError *)error {
    NSString *taskType = [task userInfo];
    
    if (error) {
        NSLog(@"[%@] JSON Parse Error: %@", taskType, [error localizedDescription]);
    } else {
        NSLog(@"[%@] Received valid JSON object", taskType);
    }
}

@end

@interface WeatherClient : NSObject <NENetworkSessionDelegate> {
    NENetworkSession *session;
    BOOL requestComplete;
}

- (void)checkWeather;

@end

@implementation WeatherClient

- (id)init {
    if (self = [super init]) {
        session = [[NENetworkSession alloc] init];
        [session setDelegate:self];
        requestComplete = NO;
    }
    return self;
}

- (void)dealloc {
    [session release];
    [super dealloc];
}

- (void)checkWeather {
    NSLog(@"\n=== Weather API Example ===\n");
    
    // Using wttr.in service which provides weather in JSON format
    // Note: This is a free service that doesn't require API keys
    [session setBaseURL:@"https://wttr.in"];
    
    // Get weather for San Francisco in JSON format
    NENetworkTask *task = [session GET:@"/San+Francisco?format=j1"];
    [task setUserInfo:@"WeatherCheck"];
    
    // Wait for completion
    NSDate *timeout = [NSDate dateWithTimeIntervalSinceNow:10.0];
    while (!requestComplete && [[NSDate date] compare:timeout] == NSOrderedAscending) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode 
                                  beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    }
}

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didCompleteWithData:(NSData *)data response:(NEURLResponse *)response error:(NSError *)error {
    requestComplete = YES;
    
    if (error) {
        NSLog(@"Weather request failed: %@", [error localizedDescription]);
        return;
    }
    
    id json = [data JSONValue];
    if (json) {
        // Parse weather data
        NSArray *currentCondition = [json objectForKey:@"current_condition"];
        if (currentCondition && [currentCondition count] > 0) {
            NSDictionary *current = [currentCondition objectAtIndex:0];
            
            NSLog(@"Current Weather in San Francisco:");
            NSLog(@"  Temperature: %@°C (%@°F)", 
                  [current objectForKey:@"temp_C"],
                  [current objectForKey:@"temp_F"]);
            
            NSArray *weatherDesc = [current objectForKey:@"weatherDesc"];
            if (weatherDesc && [weatherDesc count] > 0) {
                NSLog(@"  Conditions: %@", [[weatherDesc objectAtIndex:0] objectForKey:@"value"]);
            }
            
            NSLog(@"  Humidity: %@%%", [current objectForKey:@"humidity"]);
            NSLog(@"  Wind: %@ km/h %@", 
                  [current objectForKey:@"windspeedKmph"],
                  [current objectForKey:@"winddir16Point"]);
            NSLog(@"  Feels Like: %@°C (%@°F)", 
                  [current objectForKey:@"FeelsLikeC"],
                  [current objectForKey:@"FeelsLikeF"]);
        }
    }
}

@end

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"NENetwork Async Delegate Example");
    NSLog(@"=================================\n");
    
    // Example 1: Multiple concurrent requests
    NSLog(@"Example 1: Multiple Concurrent Requests");
    NSLog(@"========================================\n");
    
    AsyncAPIClient *client = [[AsyncAPIClient alloc] init];
    [client performMultipleRequests];
    [client waitForCompletion];
    [client release];
    
    // Example 2: Weather API
    NSLog(@"\nExample 2: Weather API");
    NSLog(@"======================");
    
    WeatherClient *weatherClient = [[WeatherClient alloc] init];
    [weatherClient checkWeather];
    [weatherClient release];
    
    NSLog(@"\n=================================");
    NSLog(@"Async examples completed!");
    
    [pool drain];
    return 0;
}