#!/usr/bin/env bash
# cmake-build.sh
set -euo pipefail

BUILD_DIR="${BUILD_DIR:-build}"

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DXPILOT5_BUILD_CONTROL=OFF
cmake --build build -j"$(nproc)"
