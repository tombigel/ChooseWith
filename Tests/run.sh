#!/bin/zsh
# Builds and runs the tests (no Xcode needed). They use their own preferences and
# temporary folders, so they never touch your real settings or iCloud Drive.
set -euo pipefail
cd "${0:A:h}/.."
mkdir -p build
sources=(${(f)"$(ls Sources/*.swift | grep -v -e '/main.swift$' -e '/CLI.swift$')"})
swiftc -O -o build/choosewith-tests Tests/main.swift "${sources[@]}"
build/choosewith-tests
