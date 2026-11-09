#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
export PYTHONDONTWRITEBYTECODE=1
exec python3 -B "$ROOT/Tests/NativeWalkthrough/verify.py"
