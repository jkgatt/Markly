#!/usr/bin/env bash
# Fast dev loop — debug build, no .app bundling, no Launch Services.
# Use for iterating on UI/code. Resources are loaded from the SwiftPM bundle.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

echo "==> swift run -c debug"
exec swift run -c debug Markly "$@"
