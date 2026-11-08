#!/bin/bash
set -euo pipefail
if [[ $# != 2 || "$1" != "--output" || -z "$2" ]]; then
  echo 'usage: bash ProtocolProof/verify.sh --output OUTPUT_ROOT' >&2
  exit 2
fi
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
export PYTHONDONTWRITEBYTECODE=1
exec python3 -B "$ROOT/ProtocolProof/Tests/evidence.py" --output "$2"
