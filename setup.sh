#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# Tetris × 2048  —  Flutter project initializer
# Run this script once inside an EMPTY folder, then copy this folder's
# contents into it, or just run it here if you cloned the repo directly.
# ─────────────────────────────────────────────────────────────────────────────

set -e

if ! command -v flutter &> /dev/null; then
  echo "❌  Flutter SDK not found."
  echo "    Install it from https://docs.flutter.dev/get-started/install"
  exit 1
fi

echo "🚀  Creating Flutter scaffold (this may take a moment)..."
flutter create . \
  --project-name tetris_2048 \
  --org com.example.tetris2048 \
  --platforms android,ios,web \
  --overwrite

echo "📦  Installing dependencies..."
flutter pub get

echo ""
echo "✅  Done!  You can now run the game with:"
echo "    flutter run                   (connected device)"
echo "    flutter run -d chrome         (web browser)"
echo "    flutter run -d macos          (macOS desktop)"
echo ""
echo "🏗️  To build release APK:"
echo "    flutter build apk --release"
echo ""
echo "🍎  To build for iOS (requires macOS + Xcode):"
echo "    flutter build ios --release"
