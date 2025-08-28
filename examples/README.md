# NENetwork Framework Examples

This directory contains example applications demonstrating the capabilities of the NENetwork framework for Mac OS X 10.3-10.5 (Panther, Tiger, Leopard).

## Prerequisites

- NENetwork.framework must be installed in `/Library/Frameworks/`
- Xcode 3.1.4 or command-line developer tools
- Mac OS X 10.3 or later

## Building the Examples

### Using Make

Build all examples:
```bash
make all
```

Build individual example:
```bash
make SimpleGET
make GitHubAPI
make FileDownloader
make RESTClient
make AsyncDelegate
```

### Manual Compilation

```bash
gcc -framework Foundation -framework NENetwork -o SimpleGET SimpleGET.m
```

## Examples Overview

### 1. SimpleGET
**File:** `SimpleGET.m`

Basic HTTP GET request demonstration:
- Synchronous HTTP GET request
- Response parsing
- JSON parsing from response
- Header inspection

**Usage:**
```bash
./SimpleGET
```

### 2. GitHubAPI
**File:** `GitHubAPI.m`

Complete GitHub API v3 client:
- Repository search
- User information retrieval
- Repository details
- Rate limiting awareness
- JSON response handling

**Usage:**
```bash
./GitHubAPI
```

### 3. FileDownloader
**File:** `FileDownloader.m`

File download capabilities:
- Synchronous file downloads
- Progress tracking with delegates
- Multiple file types (JSON, images, text)
- File saving to disk
- Download verification

**Usage:**
```bash
./FileDownloader
```

### 4. RESTClient
**File:** `RESTClient.m`

Full REST API CRUD operations using JSONPlaceholder API:
- GET (retrieve resources)
- POST (create resources)
- PUT (full update)
- PATCH (partial update)
- DELETE (remove resources)
- Related resource fetching

**Usage:**
```bash
./RESTClient
```

### 5. AsyncDelegate
**File:** `AsyncDelegate.m`

Asynchronous networking with delegate callbacks:
- Multiple concurrent requests
- Progress tracking
- Delegate-based response handling
- Real-world API integration (weather)
- Task management

**Usage:**
```bash
./AsyncDelegate
```

## Key Features Demonstrated

### Modern Conveniences
- URL building with query parameters
- JSON serialization/deserialization
- Bearer token authentication
- Form data encoding
- Custom headers

### Networking Patterns
- Synchronous requests (simple use cases)
- Asynchronous requests with delegates
- Session-based networking
- Error handling
- Response status checking

### JSON Handling
- Parsing JSON responses
- Creating JSON request bodies
- Pretty printing JSON
- Type-safe JSON access

### URL Manipulation
- Query parameter handling
- Path component manipulation
- URL encoding/decoding
- Base URL configuration

## API Endpoints Used

The examples use various free, public APIs that don't require authentication:

- **httpbin.org** - HTTP request/response testing
- **jsonplaceholder.typicode.com** - Fake REST API for testing
- **api.github.com** - GitHub public API (rate limited)
- **wttr.in** - Weather service API

## Troubleshooting

### Framework Not Found
Ensure NENetwork.framework is installed:
```bash
ls -la /Library/Frameworks/NENetwork.framework
```

### SSL/TLS Issues
The framework uses LibreSSL for secure connections. Some modern APIs might require newer TLS versions than available in LibreSSL 2.2.7.

### Compilation Errors
Make sure you're using the correct compiler flags:
```bash
-framework Foundation -framework NENetwork
```

### Runtime Errors
Check that the LibreSSL libraries are properly installed within the framework:
```bash
ls /Library/Frameworks/NENetwork.framework/Resources/libressl/lib/
```

## Notes for Legacy Systems

These examples are designed to work on:
- Mac OS X 10.3 (Panther)
- Mac OS X 10.4 (Tiger)  
- Mac OS X 10.5 (Leopard)

They use Objective-C 1.0 features only:
- No properties (@property)
- No blocks
- No ARC (manual memory management)
- No fast enumeration (for-in loops)
- No @synthesize

## License

These examples are provided as-is for demonstration purposes.