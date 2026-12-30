#!/usr/bin/env bash
set -e

if [ ! -d "flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1
fi

export PATH="$PWD/flutter/bin:$PATH"
flutter config --enable-web
flutter pub get

if [ -n "$API_BASE_URL" ]; then
  flutter build web --release --dart-define=API_BASE_URL="$API_BASE_URL"
else
  flutter build web --release
fi
