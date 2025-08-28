#!/bin/sh
# Rebuild NENetwork Framework after fixing segfault issues
# Run this on the Leopard machine

echo "Rebuilding NENetwork Framework..."
echo "================================="

# Clean previous build
echo "Cleaning previous build..."
xcodebuild -project NENetwork.xcodeproj -target NENetwork clean

# Build the framework
echo "Building framework..."
xcodebuild -project NENetwork.xcodeproj -target NENetwork -configuration Release build

if [ $? -eq 0 ]; then
    echo ""
    echo "Framework built successfully!"
    echo ""
    
    # Install to /Library/Frameworks
    echo "Installing framework to /Library/Frameworks..."
    echo "You may need to enter your password:"
    
    sudo rm -rf /Library/Frameworks/NENetwork.framework
    sudo cp -R build/Release/NENetwork.framework /Library/Frameworks/
    
    if [ $? -eq 0 ]; then
        echo "Framework installed successfully!"
        
        # Build test program
        echo ""
        echo "Building test program..."
        cd examples
        gcc -framework Foundation -framework NENetwork -o TestBasic TestBasic.m
        
        if [ $? -eq 0 ]; then
            echo "Test program built successfully!"
            echo ""
            echo "Running test program..."
            echo "========================"
            ./TestBasic
        else
            echo "Failed to build test program"
        fi
    else
        echo "Failed to install framework"
    fi
else
    echo "Framework build failed!"
fi