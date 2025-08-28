/*
 * FileDownloader.m
 * Demonstrates downloading files with progress tracking using NENetwork
 * 
 * Compile with:
 * gcc -framework Foundation -framework NENetwork -o FileDownloader FileDownloader.m
 */

#import <Foundation/Foundation.h>
#import <NENetwork/NENetwork.h>

@interface FileDownloader : NSObject <NENetworkSessionDelegate> {
    NSMutableData *downloadedData;
    NSString *downloadPath;
    NSUInteger totalBytes;
    NSUInteger expectedBytes;
}
- (void)downloadFile:(NSString *)urlString toPath:(NSString *)path;
- (BOOL)downloadFileSynchronously:(NSString *)urlString toPath:(NSString *)path;
@end

@implementation FileDownloader

- (id)init {
    if (self = [super init]) {
        downloadedData = [[NSMutableData alloc] init];
    }
    return self;
}

- (void)dealloc {
    [downloadedData release];
    [downloadPath release];
    [super dealloc];
}

// Asynchronous download with delegate callbacks
- (void)downloadFile:(NSString *)urlString toPath:(NSString *)path {
    [downloadPath release];
    downloadPath = [path retain];
    
    [downloadedData setLength:0];
    totalBytes = 0;
    expectedBytes = 0;
    
    NSLog(@"Starting download of: %@", urlString);
    NSLog(@"Saving to: %@", path);
    
    NENetworkSession *session = [NENetworkSession sharedSession];
    [session setDelegate:self];
    
    NENetworkTask *task = [session GET:urlString];
    [task setUserInfo:@"FileDownload"];
    
    // In a real app, you'd run the run loop here
    // For this example, we'll use a simple wait loop
    NSDate *timeout = [NSDate dateWithTimeIntervalSinceNow:30.0];
    while ([downloadedData length] == 0 && [[NSDate date] compare:timeout] == NSOrderedAscending) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
    }
}

// Synchronous download - simpler but blocks
- (BOOL)downloadFileSynchronously:(NSString *)urlString toPath:(NSString *)path {
    NSLog(@"\nSynchronous Download");
    NSLog(@"====================");
    NSLog(@"URL: %@", urlString);
    NSLog(@"Destination: %@", path);
    
    NEURL *url = [NEURL URLWithString:urlString];
    NEURLRequest *request = [NEURLRequest requestWithURL:url];
    
    NSError *error = nil;
    NEURLResponse *response = nil;
    
    NSLog(@"Downloading...");
    NSData *data = [NEURLConnection sendSynchronousRequest:request 
                                          returningResponse:&response 
                                                      error:&error];
    
    if (error) {
        NSLog(@"Download failed: %@", [error localizedDescription]);
        return NO;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"HTTP Status: %ld", (long)[httpResponse statusCode]);
    
    if ([httpResponse statusCode] != 200) {
        NSLog(@"Server returned error status: %ld", (long)[httpResponse statusCode]);
        return NO;
    }
    
    NSLog(@"Downloaded %lu bytes", (unsigned long)[data length]);
    
    // Save to file
    if ([data writeToFile:path atomically:YES]) {
        NSLog(@"File saved successfully to: %@", path);
        
        // Get file info
        NSFileManager *fm = [NSFileManager defaultManager];
        NSDictionary *attrs = [fm fileAttributesAtPath:path traverseLink:NO];
        if (attrs) {
            NSNumber *size = [attrs objectForKey:NSFileSize];
            NSDate *modified = [attrs objectForKey:NSFileModificationDate];
            NSLog(@"File size: %@ bytes", size);
            NSLog(@"Modified date: %@", modified);
        }
        
        return YES;
    } else {
        NSLog(@"Failed to save file");
        return NO;
    }
}

#pragma mark - NENetworkSessionDelegate

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didReceiveData:(NSData *)data totalBytesReceived:(NSUInteger)total expectedBytes:(NSUInteger)expected {
    [downloadedData appendData:data];
    totalBytes = total;
    expectedBytes = expected;
    
    if (expected > 0) {
        float progress = (float)total / (float)expected * 100.0;
        NSLog(@"Download progress: %.1f%% (%lu / %lu bytes)", 
              progress, (unsigned long)total, (unsigned long)expected);
    } else {
        NSLog(@"Received %lu bytes (total size unknown)", (unsigned long)total);
    }
}

- (void)session:(NENetworkSession *)session task:(NENetworkTask *)task didCompleteWithData:(NSData *)data response:(NEURLResponse *)response error:(NSError *)error {
    if (error) {
        NSLog(@"Download failed: %@", [error localizedDescription]);
        return;
    }
    
    NEHTTPURLResponse *httpResponse = (NEHTTPURLResponse *)response;
    NSLog(@"Download completed with status: %ld", (long)[httpResponse statusCode]);
    
    if (downloadPath && [downloadedData length] > 0) {
        if ([downloadedData writeToFile:downloadPath atomically:YES]) {
            NSLog(@"File saved to: %@", downloadPath);
            NSLog(@"Total size: %lu bytes", (unsigned long)[downloadedData length]);
        } else {
            NSLog(@"Failed to save file");
        }
    }
}

@end

void demonstrateSmallFileDownload() {
    NSLog(@"\n=== Small File Download Example ===");
    
    FileDownloader *downloader = [[FileDownloader alloc] init];
    
    // Download a small JSON file
    NSString *jsonURL = @"https://httpbin.org/json";
    NSString *jsonPath = @"/tmp/sample.json";
    
    if ([downloader downloadFileSynchronously:jsonURL toPath:jsonPath]) {
        // Read and parse the downloaded JSON
        NSData *jsonData = [NSData dataWithContentsOfFile:jsonPath];
        id json = [jsonData JSONValue];
        if (json) {
            NSLog(@"\nParsed downloaded JSON:");
            NSString *prettyJSON = [NEJSON stringWithJSONObject:json 
                                                       options:NEJSONWritingPrettyPrinted 
                                                         error:nil];
            NSLog(@"%@", prettyJSON);
        }
    }
    
    [downloader release];
}

void demonstrateImageDownload() {
    NSLog(@"\n=== Image Download Example ===");
    
    FileDownloader *downloader = [[FileDownloader alloc] init];
    
    // Download a sample image
    NSString *imageURL = @"https://httpbin.org/image/png";
    NSString *imagePath = @"/tmp/sample.png";
    
    [downloader downloadFileSynchronously:imageURL toPath:imagePath];
    
    [downloader release];
}

void demonstrateTextFileDownload() {
    NSLog(@"\n=== Text File Download Example ===");
    
    FileDownloader *downloader = [[FileDownloader alloc] init];
    
    // Download robots.txt from a website
    NSString *textURL = @"https://www.google.com/robots.txt";
    NSString *textPath = @"/tmp/robots.txt";
    
    if ([downloader downloadFileSynchronously:textURL toPath:textPath]) {
        // Read first few lines of the file
        NSString *content = [NSString stringWithContentsOfFile:textPath 
                                                      encoding:NSUTF8StringEncoding 
                                                         error:nil];
        if (content) {
            NSArray *lines = [content componentsSeparatedByString:@"\n"];
            NSLog(@"\nFirst 10 lines of downloaded file:");
            int count = 0;
            NSEnumerator *lineEnum = [lines objectEnumerator];
            NSString *line;
            while ((line = [lineEnum nextObject]) && count < 10) {
                NSLog(@"  %@", line);
                count++;
            }
        }
    }
    
    [downloader release];
}

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    
    NSLog(@"NENetwork File Downloader Example");
    NSLog(@"==================================");
    
    demonstrateSmallFileDownload();
    demonstrateImageDownload();
    demonstrateTextFileDownload();
    
    NSLog(@"\n==================================");
    NSLog(@"File download examples completed!");
    
    [pool drain];
    return 0;
}