# Makefile for NENetwork Framework Examples
# Requires NENetwork.framework to be installed in /Library/Frameworks/

CC = gcc
CFLAGS = -framework Foundation -framework NENetwork
TARGETS = SimpleGET GitHubAPI FileDownloader RESTClient AsyncDelegate TestBasic newget necurl

all: $(TARGETS)

SimpleGET: SimpleGET.m
	$(CC) $(CFLAGS) -o SimpleGET SimpleGET.m
	@echo "Built SimpleGET - Basic HTTP GET example"

GitHubAPI: GitHubAPI.m
	$(CC) $(CFLAGS) -o GitHubAPI GitHubAPI.m
	@echo "Built GitHubAPI - GitHub REST API client"

FileDownloader: FileDownloader.m
	$(CC) $(CFLAGS) -o FileDownloader FileDownloader.m
	@echo "Built FileDownloader - File download with progress"

RESTClient: RESTClient.m
	$(CC) $(CFLAGS) -o RESTClient RESTClient.m
	@echo "Built RESTClient - Full CRUD operations example"

AsyncDelegate: AsyncDelegate.m
	$(CC) $(CFLAGS) -o AsyncDelegate AsyncDelegate.m
	@echo "Built AsyncDelegate - Async networking with delegates"

TestBasic: TestBasic.m
	$(CC) $(CFLAGS) -o TestBasic TestBasic.m
	@echo "Built TestBasic - Basic framework test"

newget: newget.m
	$(CC) $(CFLAGS) -o newget newget.m
	@echo "Built newget - wget-like download tool"

necurl: necurl.m
	$(CC) $(CFLAGS) -o necurl necurl.m
	@echo "Built necurl - curl-like HTTP client"

clean:
	rm -f $(TARGETS)
	@echo "Cleaned all built examples"

run-simple:
	./SimpleGET

run-github:
	./GitHubAPI

run-download:
	./FileDownloader

run-rest:
	./RESTClient

run-async:
	./AsyncDelegate

run-test:
	./TestBasic

test-newget:
	@echo "Testing newget with httpbin.org..."
	./newget -v http://httpbin.org/json

test-necurl:
	@echo "Testing necurl with httpbin.org..."
	./necurl -v http://httpbin.org/get

help:
	@echo "NENetwork Framework Examples"
	@echo ""
	@echo "Available targets:"
	@echo "  make all          - Build all examples"
	@echo "  make SimpleGET    - Build basic GET request example"
	@echo "  make GitHubAPI    - Build GitHub API client example"
	@echo "  make FileDownloader - Build file download example"
	@echo "  make RESTClient   - Build REST CRUD example"
	@echo "  make AsyncDelegate - Build async delegate example"
	@echo "  make TestBasic    - Build basic framework test"
	@echo "  make newget       - Build wget-like download tool"
	@echo "  make necurl       - Build curl-like HTTP client"
	@echo "  make clean        - Remove all built executables"
	@echo ""
	@echo "Run targets:"
	@echo "  make run-simple   - Run SimpleGET example"
	@echo "  make run-github   - Run GitHubAPI example"
	@echo "  make run-download - Run FileDownloader example"
	@echo "  make run-rest     - Run RESTClient example"
	@echo "  make run-async    - Run AsyncDelegate example"
	@echo "  make run-test     - Run basic framework test"
	@echo "  make test-newget  - Test newget tool"
	@echo "  make test-necurl  - Test necurl tool"
	@echo ""
	@echo "Note: NENetwork.framework must be installed in /Library/Frameworks/"

.PHONY: all clean run-simple run-github run-download run-rest run-async run-test test-newget test-necurl help