#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
xcrun swiftc -target "$(uname -m)-apple-macosx14.0" work/{Store,Lines,test}.swift -o .build/test
.build/test
