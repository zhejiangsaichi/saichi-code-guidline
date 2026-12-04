#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)"
exec bash "$repo_root/scripts/install-skills.sh" "${1:-all}" --update
