#!/usr/bin/env bash
# Run the countersign CSRF-token proof inside a pinned Python image (stdlib hmac).
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
docker run --rm -v "$PWD":/w -w /w python:3.12-slim python3 -I tests/test_countersign.py
