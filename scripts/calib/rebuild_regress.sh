#!/bin/bash
# compact-schedule + rebuild ETISS + regression.
# Usage: rebuild_regress.sh <result-name> [extra calib_* targets]
# Writes results/<result-name> and prints it next to results/regress_baseline.txt.
# Run gen_vicuna.sh first if the DSL changed.
set -e
D=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$D/../.." && pwd)
mkdir -p "$D/results"
cd "$ROOT/scripts" && python3 compact-schedule.py --vlen 128 > /dev/null
cd "$ROOT/etiss-pe/etiss-perf-sim" && ./rebuild.sh > "$D/results/rebuild_last.log" 2>&1 \
  || { grep -m5 -i error "$D/results/rebuild_last.log"; exit 1; }
python3 "$D/regress.py" "${@:2}" > "$D/results/$1"
paste <(cut -c1-60 "$D/results/regress_baseline.txt") <(cut -c27-60 "$D/results/$1")
