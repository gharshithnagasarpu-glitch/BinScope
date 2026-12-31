#!/bin/zsh
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
swiftc -swift-version 5 -parse-as-library Core.swift Tests/Checks.swift -o "$stage/check"
"$stage/check" "$stage/Training.png"
if [[ "${1:-}" == "--model" ]]; then "$stage/check" --model; fi
if [[ "${1:-}" == "--deep-model" ]]; then "$stage/check" --deep-model; fi
