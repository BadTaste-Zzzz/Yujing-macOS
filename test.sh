#!/bin/zsh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -module-cache-path .build/cache Sources/Types.swift Sources/LocalReader.swift \
    Tests/Test.swift -o .build/LocalTests
.build/LocalTests
