#!/bin/sh
# Compiles the framework-free logic together with the checks and runs them.
# Needs only a Swift compiler: sh Tests/run.sh
set -e
cd "$(dirname "$0")/.."
out="${TMPDIR:-/tmp}/mywallet-logic-tests"
swiftc -o "$out" MyWallet/Core/*.swift Tests/main.swift
"$out"
