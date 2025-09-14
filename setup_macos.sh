#!/bin/bash

echo "🚀 Setting up Successino iOS Testing Environment..."

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter not found. Please install Flutter first:"
    echo "   https://flutter.dev/docs/get-started/install/macos"
    exit 1
fi

# Check if Xcode is installed
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ Xcode not found. Please install Xcode from the App Store"
    exit 1
fi

echo "✅ Flutter and Xcode found"

# Get Flutter dependencies
echo "📦 Getting Flutter dependencies..."
flutter pub get

# Install iOS dependencies
echo "📱 Installing iOS dependencies..."
cd ios
pod install
cd ..

# Check for iOS devices/simulators
echo "📱 Available devices:"
flutter devices

# Run Flutter doctor
echo "🔍 Running Flutter doctor..."
flutter doctor

echo ""
echo "🎉 Setup complete! Next steps:"
echo "1. Open Xcode: open ios/Runner.xcworkspace"
echo "2. Configure signing in Xcode"
echo "3. Test on simulator: flutter run -d 'iPhone 15 Pro'"
echo "4. Test on device: flutter run -d 'Your iPhone Name'"
echo ""
echo "📋 For detailed instructions, see TESTING_GUIDE.md" 