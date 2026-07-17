#!/usr/bin/env bash
#
# Build the Soma Cube Solver with optimizations and run it.
#
#   ./run.sh
#
# The optimized binary is written to ./build/soma (git-ignored) and then run.
# The full search prints all 240 solutions and also logs them under
# <source>/results/.  Takes roughly a minute and a half.

set -euo pipefail

# Resolve the repo root (the directory this script lives in) so it works from anywhere.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$REPO_ROOT/CubePuzzleTest/CubePuzzle-test/CubePuzzle-test"
BUILD_DIR="$REPO_ROOT/build"
BIN="$BUILD_DIR/soma"

mkdir -p "$BUILD_DIR"

echo "Building (optimized)…"
swiftc -O "$SRC_DIR/main.swift" "$SRC_DIR/gameState.swift" -o "$BIN"

echo "Running $BIN"
echo "----------------------------------------------------------------"
exec "$BIN"
