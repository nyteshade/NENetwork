/*
 * RESTClient.m
 * Demonstrates full REST API CRUD operations using NENetwork
 * Uses JSONPlaceholder (a fake REST API) for testing
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o RESTClient RESTClient.m
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>

@interface Post : NSObject {
    NSNumber *postId;
    NSNumber *userId;
    NSString *title;
    NSString *body;
}

+ (Post *)postFromDictionary:(NSDictionary *)dict;
- (NSDictionary *)toDictionary;
- (void)printDetails;

@end

@implementation Post

+ (Post *)postFromDictionary:(NSDictionary *)dict {
    Post *post = [[[Post alloc] init] autorelease];
    post->postId = [[dict objectForKey:@"id"] retain];
    post->userId = [[dict objectForKey:@"userId"] retain];
    post->title = [[dict objectForKey:@"title"] retain];
    post->body = [[dict objectForKey:@"body"] retain];
    return post;
}

- (void)dealloc {
    [postId release];
    [userId release];
    [title release];
    [body release];
    [super dealloc];
}

- (NSDictionary *)toDictionary {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    if (postId) [dict setObject:postId forKey:@"id"];
    if (userId) [dict setObject:userId forKey:@"userId"];
    if (title) [dict setObject:title forKey:@"title"];
    if (body) [dict setObject:body forKey:@"body"];
    return dict;
}

- (void)printDetails {
    NSLog(@"Post #%@:", postId);
    NSLog(@"  User ID: %@", userId);
    NSLog(@"  Title: %@", title);
    NSLog(@"  Body: %@", body);
}

@end

@interface RESTClient : NSObject {
    NENetworkSession *session;
}

- (NSArray *)getAllPosts;
- (Post *)getPost:(NSInteger)postId;
- (Post *)createPost:(NSString *)title body:(NSString *)body userId:(NSInteger)userId;
- (Post *)updatePost:(NSInteger)postId title:(NSString *)title body:(NSString *)body userId:(NSInteger)userId;
- (BOOL)deletePost:(NSInteger)postId;
- (NSArray *)getCommentsForPost:(NSInteger)postId;

@end

@implementation RESTClient

- (id)init {
    if (self = [super init]) {
        session = [[NENetworkSession alloc] init];
        [session setBaseURL:@"https://jsonplaceholder.typicode.com"];
        [session setDefaultTimeout:30.0];
        
        // Set default headers for JSON API
        [session setDefaultHeader:@"application/json; charset=UTF-8" forKey:@"Content-Type"];
        [session setDefaultHeader:@"application/json" forKey:@"Accept"];
    }
    return self;
}

- (void)dealloc {
    [session release];
    [super dealloc];
}

// GET all posts
- (NSArray *)getAllPosts {
    NSLog(@"\n=== GET All Posts ===");
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:@"/posts"]];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error fetching posts: %@", [error localizedDescription]);
        return nil;
    }
    
    id json = [data JSONValue];
    if (![json isKindOfClass:[NSArray class]]) {
        NSLog(@"Unexpected response format");
        return nil;
    }
    
    NSMutableArray *posts = [NSMutableArray array];
    NSArray *jsonPosts = (NSArray *)json;
    
    // Only process first 5 posts for demo
    int count = 0;
    NSEnumerator *postEnum = [jsonPosts objectEnumerator];
    NSDictionary *postDict;
    while ((postDict = [postEnum nextObject]) && count < 5) {
        Post *post = [Post postFromDictionary:postDict];
        [posts addObject:post];
        count++;
    }
    
    NSLog(@"Fetched %lu posts (showing first %d)", (unsigned long)[jsonPosts count], count);
    return posts;
}

// GET single post by ID
- (Post *)getPost:(NSInteger)postId {
    NSLog(@"\n=== GET Post #%ld ===", (long)postId);
    
    NSString *path = [NSString stringWithFormat:@"/posts/%ld", (long)postId];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error fetching post: %@", [error localizedDescription]);
        return nil;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Response Status: %ld", (long)[httpResponse statusCode]);
    
    id json = [data JSONValue];
    if (json && [json isKindOfClass:[NSDictionary class]]) {
        return [Post postFromDictionary:json];
    }
    
    return nil;
}

// POST - Create new post
- (Post *)createPost:(NSString *)title body:(NSString *)body userId:(NSInteger)userId {
    NSLog(@"\n=== CREATE New Post ===");
    NSLog(@"Title: %@", title);
    
    NSDictionary *postData = [NSDictionary dictionaryWithObjectsAndKeys:
        title, @"title",
        body, @"body",
        [NSNumber numberWithInteger:userId], @"userId",
        nil];
    
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:@"/posts"]];
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:url];
    [request setHTTPMethod:@"POST"];
    
    NSError *jsonError = nil;
    [request ne_setJSONBody:postData error:&jsonError];
    
    if (jsonError) {
        NSLog(@"Error creating JSON: %@", [jsonError localizedDescription]);
        return nil;
    }
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error creating post: %@", [error localizedDescription]);
        return nil;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Response Status: %ld", (long)[httpResponse statusCode]);
    
    id json = [data JSONValue];
    if (json && [json isKindOfClass:[NSDictionary class]]) {
        NSLog(@"Post created with ID: %@", [json objectForKey:@"id"]);
        return [Post postFromDictionary:json];
    }
    
    return nil;
}

// PUT - Update existing post
- (Post *)updatePost:(NSInteger)postId title:(NSString *)title body:(NSString *)body userId:(NSInteger)userId {
    NSLog(@"\n=== UPDATE Post #%ld ===", (long)postId);
    
    NSDictionary *postData = [NSDictionary dictionaryWithObjectsAndKeys:
        [NSNumber numberWithInteger:postId], @"id",
        title, @"title",
        body, @"body",
        [NSNumber numberWithInteger:userId], @"userId",
        nil];
    
    NSString *path = [NSString stringWithFormat:@"/posts/%ld", (long)postId];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:url];
    [request setHTTPMethod:@"PUT"];
    
    NSError *jsonError = nil;
    [request ne_setJSONBody:postData error:&jsonError];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error updating post: %@", [error localizedDescription]);
        return nil;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Response Status: %ld", (long)[httpResponse statusCode]);
    
    id json = [data JSONValue];
    if (json && [json isKindOfClass:[NSDictionary class]]) {
        NSLog(@"Post updated successfully");
        return [Post postFromDictionary:json];
    }
    
    return nil;
}

// PATCH - Partially update post
- (Post *)patchPost:(NSInteger)postId title:(NSString *)title {
    NSLog(@"\n=== PATCH Post #%ld ===", (long)postId);
    NSLog(@"Updating title to: %@", title);
    
    NSDictionary *patchData = [NSDictionary dictionaryWithObject:title forKey:@"title"];
    
    NSString *path = [NSString stringWithFormat:@"/posts/%ld", (long)postId];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:url];
    [request setHTTPMethod:@"PATCH"];
    
    NSError *jsonError = nil;
    [request ne_setJSONBody:patchData error:&jsonError];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error patching post: %@", [error localizedDescription]);
        return nil;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Response Status: %ld", (long)[httpResponse statusCode]);
    
    id json = [data JSONValue];
    if (json) {
        NSLog(@"Post title updated successfully");
        return [Post postFromDictionary:json];
    }
    
    return nil;
}

// DELETE post
- (BOOL)deletePost:(NSInteger)postId {
    NSLog(@"\n=== DELETE Post #%ld ===", (long)postId);
    
    NSString *path = [NSString stringWithFormat:@"/posts/%ld", (long)postId];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEMutableURLRequest *request = [NEMutableURLRequest requestWithURL:url];
    [request setHTTPMethod:@"DELETE"];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    [session sendSynchronousRequest:request 
                   returningResponse:&response 
                               error:&error];
    
    if (error) {
        NSLog(@"Error deleting post: %@", [error localizedDescription]);
        return NO;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Response Status: %ld", (long)[httpResponse statusCode]);
    
    if ([httpResponse statusCode] == 200 || [httpResponse statusCode] == 204) {
        NSLog(@"Post deleted successfully");
        return YES;
    }
    
    return NO;
}

// GET comments for a post
- (NSArray *)getCommentsForPost:(NSInteger)postId {
    NSLog(@"\n=== GET Comments for Post #%ld ===", (long)postId);
    
    NSString *path = [NSString stringWithFormat:@"/posts/%ld/comments", (long)postId];
    NEURL *url = [NEURL URLWithString:[[session baseURL] stringByAppendingString:path]];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    NSData *data = [session sendSynchronousRequest:request 
                                  returningResponse:&response 
                                              error:&error];
    
    if (error) {
        NSLog(@"Error fetching comments: %@", [error localizedDescription]);
        return nil;
    }
    
    id json = [data JSONValue];
    if (json && [json isKindOfClass:[NSArray class]]) {
        NSArray *comments = (NSArray *)json;
        NSLog(@"Found %lu comments", (unsigned long)[comments count]);
        
        // Print first 3 comments
        int count = 0;
        NSEnumerator *commentEnum = [comments objectEnumerator];
        NSDictionary *comment;
        while ((comment = [commentEnum nextObject]) && count < 3) {
            NSLog(@"\nComment %d:", count + 1);
            NSLog(@"  Name: %@", [comment objectForKey:@"name"]);
            NSLog(@"  Email: %@", [comment objectForKey:@"email"]);
            NSLog(@"  Body: %@", [comment objectForKey:@"body"]);
            count++;
        }
        
        return comments;
    }
    
    return nil;
}

@end

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"NENetwork REST Client Example");
    NSLog(@"==============================");
    NSLog(@"Using JSONPlaceholder API for testing\n");
    
    RESTClient *client = [[RESTClient alloc] init];
    
    // 1. GET all posts
    NSArray *posts = [client getAllPosts];
    if (posts && [posts count] > 0) {
        Post *firstPost = [posts objectAtIndex:0];
        [firstPost printDetails];
    }
    
    // 2. GET single post
    Post *post = [client getPost:1];
    if (post) {
        [post printDetails];
    }
    
    // 3. CREATE new post
    Post *newPost = [client createPost:@"My New Post Title" 
                                   body:@"This is the body of my new post created with NENetwork!"
                                 userId:1];
    if (newPost) {
        [newPost printDetails];
    }
    
    // 4. UPDATE existing post
    Post *updatedPost = [client updatePost:1 
                                      title:@"Updated Title" 
                                       body:@"This post has been updated using PUT"
                                     userId:1];
    if (updatedPost) {
        [updatedPost printDetails];
    }
    
    // 5. PATCH post (partial update)
    Post *patchedPost = [client patchPost:1 title:@"Patched Title"];
    if (patchedPost) {
        [patchedPost printDetails];
    }
    
    // 6. GET related data (comments)
    [client getCommentsForPost:1];
    
    // 7. DELETE post
    [client deletePost:1];
    
    [client release];
    
    NSLog(@"\n==============================");
    NSLog(@"REST client example completed!");
    
    [pool drain];
    return 0;
}