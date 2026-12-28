#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="3.24.5"
FLUTTER_DIR="/tmp/flutter-sdk"

if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${PATH}"
export CI=true

flutter config --enable-web
flutter --version
flutter pub get
flutter build web --release --base-href /
