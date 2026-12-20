#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
swift Icon.swift
swiftc -D TESTS Language.swift Drawing.swift Editor.swift Keys.swift Risca.swift Tests.swift -o build/tests
build/tests
