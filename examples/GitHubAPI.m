/*
 * GitHubAPI.m
 * Demonstrates using NENetwork to interact with GitHub's REST API
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o GitHubAPI GitHubAPI.m
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>

@interface GitHubClient : NSObject {
    NENetworkSession *session;
}
- (void)searchRepositories:(NSString *)query;
- (void)getUserInfo:(NSString *)username;
- (void)getRepositoryInfo:(NSString *)owner repo:(NSString *)repo;
@end

@implementation GitHubClient

- (id)init {
    if (self = [super init]) {
        session = [[NENetworkSession alloc] init];
        [session setBaseURL:@"https://api.github.com"];
        
        // Set default headers for GitHub API
        [session setDefaultHeader:@"application/vnd.github.v3+json" forKey:@"Accept"];
        [session setDefaultHeader:@"NENetwork/1.0" forKey:@"User-Agent"];
    }
    return self;
}

- (void)dealloc {
    [session release];
    [super dealloc];
}

- (void)searchRepositories:(NSString *)query {
    NSLog(@"\n=== Searching GitHub Repositories: %@ ===", query);
    
    NSDictionary *params = [NSDictionary dictionaryWithObjectsAndKeys:
        query, @"q",
        @"stars", @"sort",
        @"desc", @"order",
        @"5", @"per_page",
        nil];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    
    // Build request manually for synchronous call
    NSString *searchURL = [@"/search/repositories" ne_URLByAppendingQueryParameters:params];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:searchURL]];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error searching: %@", [error localizedDescription]);
        return;
    }
    
    id json = [data JSONValue];
    if (json) {
        NSNumber *totalCount = [json objectForKey:@"total_count"];
        NSLog(@"Total repositories found: %@", totalCount);
        
        NSArray *items = [json objectForKey:@"items"];
        NSLog(@"Top %lu results:", (unsigned long)[items count]);
        
        NSEnumerator *itemEnum = [items objectEnumerator];
        NSDictionary *repo;
        int index = 1;
        while ((repo = [itemEnum nextObject])) {
            NSLog(@"\n%d. %@", index++, [repo objectForKey:@"full_name"]);
            NSLog(@"   Stars: %@", [repo objectForKey:@"stargazers_count"]);
            NSLog(@"   Description: %@", [repo objectForKey:@"description"]);
            NSLog(@"   Language: %@", [repo objectForKey:@"language"]);
            NSLog(@"   URL: %@", [repo objectForKey:@"html_url"]);
        }
    }
}

- (void)getUserInfo:(NSString *)username {
    NSLog(@"\n=== Getting GitHub User: %@ ===", username);
    
    NSString *path = [NSString stringWithFormat:@"/users/%@", username];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error getting user: %@", [error localizedDescription]);
        return;
    }
    
    id json = [data JSONValue];
    if (json) {
        NSLog(@"Name: %@", [json objectForKey:@"name"]);
        NSLog(@"Company: %@", [json objectForKey:@"company"]);
        NSLog(@"Location: %@", [json objectForKey:@"location"]);
        NSLog(@"Bio: %@", [json objectForKey:@"bio"]);
        NSLog(@"Public Repos: %@", [json objectForKey:@"public_repos"]);
        NSLog(@"Followers: %@", [json objectForKey:@"followers"]);
        NSLog(@"Following: %@", [json objectForKey:@"following"]);
        NSLog(@"Created: %@", [json objectForKey:@"created_at"]);
    }
}

- (void)getRepositoryInfo:(NSString *)owner repo:(NSString *)repo {
    NSLog(@"\n=== Getting Repository: %@/%@ ===", owner, repo);
    
    NSString *path = [NSString stringWithFormat:@"/repos/%@/%@", owner, repo];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error getting repo: %@", [error localizedDescription]);
        return;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Status Code: %ld", (long)[httpResponse statusCode]);
    
    // Check rate limit headers
    NSDictionary *headers = [httpResponse allHeaderFields];
    NSString *rateLimit = [headers objectForKey:@"X-RateLimit-Limit"];
    NSString *rateRemaining = [headers objectForKey:@"X-RateLimit-Remaining"];
    if (rateLimit && rateRemaining) {
        NSLog(@"API Rate Limit: %@ / %@", rateRemaining, rateLimit);
    }
    
    id json = [data JSONValue];
    if (json) {
        NSLog(@"\nRepository Details:");
        NSLog(@"Name: %@", [json objectForKey:@"name"]);
        NSLog(@"Description: %@", [json objectForKey:@"description"]);
        NSLog(@"Language: %@", [json objectForKey:@"language"]);
        NSLog(@"Stars: %@", [json objectForKey:@"stargazers_count"]);
        NSLog(@"Forks: %@", [json objectForKey:@"forks_count"]);
        NSLog(@"Open Issues: %@", [json objectForKey:@"open_issues_count"]);
        NSLog(@"Default Branch: %@", [json objectForKey:@"default_branch"]);
        NSLog(@"Created: %@", [json objectForKey:@"created_at"]);
        NSLog(@"Last Push: %@", [json objectForKey:@"pushed_at"]);
        
        NSDictionary *license = [json objectForKey:@"license"];
        if (license && ![license isKindOfClass:[NSNull class]]) {
            NSLog(@"License: %@", [license objectForKey:@"name"]);
        }
    }
}

@end

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"NENetwork GitHub API Client Example");
    NSLog(@"====================================");
    
    GitHubClient *client = [[GitHubClient alloc] init];
    
    // Search for Swift repositories
    [client searchRepositories:@"language:swift stars:>1000"];
    
    // Get user info
    [client getUserInfo:@"torvalds"];
    
    // Get repository info
    [client getRepositoryInfo:@"apple" repo:@"swift"];
    
    [client release];
    
    NSLog(@"\n====================================");
    NSLog(@"Example completed successfully!");
    
    [pool drain];
    return 0;
}