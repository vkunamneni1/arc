#!/bin/bash

# A.R.C. Neural Energy OS - Run Script
# =====================================

set -e

# Colors for output
RED='\033[0;31m'
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${RED}█${NC}  ${BLUE}A.R.C. NEURAL ENERGY OS${NC}  ${RED}█${NC}"
echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo -e "${RED}ERROR:${NC} Flutter is not installed or not in PATH"
    exit 1
fi

# Get dependencies if needed
if [ ! -d ".dart_tool" ]; then
    echo -e "${YELLOW}>> Installing dependencies...${NC}"
    flutter pub get
fi

# Determine target device
TARGET="${1:-auto}"

case "$TARGET" in
    ios)
        echo -e "${GREEN}>> Running on iOS Simulator...${NC}"
        flutter run -d iphone
        ;;
    android)
        echo -e "${GREEN}>> Running on Android Emulator...${NC}"
        flutter run -d android
        ;;
    chrome|web)
        echo -e "${GREEN}>> Running on Chrome...${NC}"
        flutter run -d chrome --web-port=8080
        ;;
    macos)
        echo -e "${GREEN}>> Running on macOS Desktop...${NC}"
        flutter run -d macos
        ;;
    auto|"")
        echo -e "${GREEN}>> Auto-detecting device...${NC}"
        flutter run
        ;;
    build)
        echo -e "${YELLOW}>> Building release APK...${NC}"
        flutter build apk --release
        echo -e "${GREEN}✓ APK built: build/app/outputs/flutter-apk/app-release.apk${NC}"
        ;;
    analyze)
        echo -e "${YELLOW}>> Analyzing code...${NC}"
        flutter analyze
        ;;
    test)
        echo -e "${YELLOW}>> Running tests...${NC}"
        flutter test
        ;;
    clean)
        echo -e "${YELLOW}>> Cleaning build...${NC}"
        flutter clean
        flutter pub get
        echo -e "${GREEN}✓ Clean complete${NC}"
        ;;
    *)
        echo -e "${RED}Unknown target: $TARGET${NC}"
        echo ""
        echo "Usage: ./run.sh [target]"
        echo ""
        echo "Targets:"
        echo "  ios       - Run on iOS Simulator"
        echo "  android   - Run on Android Emulator"
        echo "  chrome    - Run on Chrome Web"
        echo "  macos     - Run on macOS Desktop"
        echo "  auto      - Auto-detect device (default)"
        echo "  build     - Build release APK"
        echo "  analyze   - Run Flutter analyzer"
        echo "  test      - Run tests"
        echo "  clean     - Clean and rebuild"
        exit 1
        ;;
esac
