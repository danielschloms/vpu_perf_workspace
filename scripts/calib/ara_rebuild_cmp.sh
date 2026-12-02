#!/usr/bin/env bash
# Rebuild ETISS (Ara model headers changed) and compare the given Ara tests, CPI/ASD lines only.
# Usage: scripts/calib/ara_rebuild_cmp.sh [--gen] [runner args...]   e.g. --suite simple-patterns
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOG="${TMPDIR:-/tmp}/ara_rebuild_cmp"; mkdir -p "$LOG"
if [[ "$1" == "--gen" ]]; then shift; (cd "$ROOT/etiss-pe" && ./gen_ara.sh > "$LOG/gen.log" 2>&1) || { grep -m10 -i error "$LOG/gen.log"; exit 1; }; fi
"$ROOT/etiss-pe/etiss-perf-sim/rebuild.sh" > "$LOG/build.log" 2>&1 || { grep -m10 -E 'error' "$LOG/build.log"; exit 1; }
cd "$ROOT/scripts/comparison_ara"
python3 runner.py --keep-traces "$@" > "$LOG/run.log" 2>&1 || true
grep -E 'CPI|DESYNC|failed|older' "$LOG/run.log" | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-140
