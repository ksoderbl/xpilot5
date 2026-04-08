#!/usr/bin/env bash
# cmake-clean.sh
set -euo pipefail

rm -rf build
find . -name CMakeFiles -type d -prune -exec rm -rf {} +
find . -name CMakeCache.txt -delete
find . -name cmake_install.cmake -delete
find . -name Makefile -path '*/build/*' -delete 2>/dev/null || true
