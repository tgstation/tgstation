#!/usr/bin/env bash
set -euo pipefail

source dependencies.sh

mkdir -p ~/.byond/bin
wget -nv -O ~/.byond/bin/libdatum_refscanner.so "https://github.com/auxtools/byond-runtime/releases/download/$BYOND_RUNTIME_VERSION/libdatum_refscanner.so"
chmod +x ~/.byond/bin/libdatum_refscanner.so
ldd ~/.byond/bin/libdatum_refscanner.so
