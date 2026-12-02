---
name: calib-loop
description: Regenerate, rebuild and regress the Vicuna2 perf model after a DSL, model-header or compact-schedule change, and report only the ASD/CPI deltas against the last result.
---

# Calibration loop

1. If any `*.corePerfDsl` file changed:
   `etiss-pe/gen_vicuna.sh > $SCRATCH/gen.log 2>&1 || grep -m10 -i error $SCRATCH/gen.log`
2. Pick the next free result letter in `scripts/calib/results/` (`regress_U.txt` was the latest at the time of writing; check `ls -t`).
3. Rebuild and regress. This takes minutes; use a long timeout and run it strictly sequentially:
   ```sh
   scripts/calib/rebuild_regress.sh regress_<X>.txt calib_deplat calib_chain calib_fir calib_red1 calib_red2 calib_red3 calib_red4 calib_red5 calib_red6 calib_frac calib_widening calib_v2dep calib_war calib_edn calib_xdep > $SCRATCH/rr.out
   ```
   Add new `calib_*` patterns to this list, and to the list here.
4. Report only the changes:
   `diff <(cut -c1-60 scripts/calib/results/regress_<prev>.txt) <(cut -c1-60 scripts/calib/results/regress_<X>.txt)`
   plus the `total ASD` line.
5. If the change targets Embench (qrduino, picojpeg, …), run `python3 scripts/calib/embench.py > $SCRATCH/emb.out` and diff it against `results/embench_U.txt` (or the latest).
6. If the total got worse, revert or investigate before stacking more changes. If it improved, append a history row to SUMMARY.md and an entry to `scripts/cs-diff_vicuna2.md`.

`$SCRATCH` = the session scratchpad directory.
