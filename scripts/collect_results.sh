#!/bin/bash
# Copy results from the working folder back into the repo's results/ folder.
# usage (in Ubuntu):  bash scripts/collect_results.sh [folder]

REPO=$(cd "$(dirname "$0")/.." && pwd)
WORK=${1:-$HOME/eda/designs/mini-pmic-work}

mkdir -p "$REPO/results"
cp -r "$WORK"/results/* "$REPO/results/" 2>/dev/null
cp "$WORK"/*.png "$REPO/results/" 2>/dev/null
for f in corners.csv icmr.csv f_stab.csv f_psrr.csv ldo_pm_load.csv opamp_sweeps.csv
do
  [ -f "$WORK/$f" ] && cp "$WORK/$f" "$REPO/results/"
done
echo "results copied into $REPO/results"
