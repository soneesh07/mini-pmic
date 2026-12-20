#!/bin/bash
# Build a flat working folder from the repo layout, so every script runs as written.
# usage (in Ubuntu):  bash scripts/setup_workdir.sh [folder]
# default folder: ~/eda/designs/mini-pmic-work   (the IIC-OSIC-TOOLS container sees it as /foss/designs/mini-pmic-work)

REPO=$(cd "$(dirname "$0")/.." && pwd)
WORK=${1:-$HOME/eda/designs/mini-pmic-work}

mkdir -p "$WORK"
cp "$REPO"/netlists/*.spice "$WORK"/
cp "$REPO"/testbenches/*.spice "$WORK"/
cp "$REPO"/docs/*.spice "$WORK"/ 2>/dev/null
cp "$REPO"/scripts/*.sh "$WORK"/
cp "$REPO"/scripts/exploration/*.sh "$WORK"/

echo "working folder ready: $WORK"
echo
echo "next, in the IIC-OSIC-TOOLS terminal:"
echo "  cd /foss/designs/$(basename "$WORK")"
echo "  bash run_all.sh"
echo
echo "afterwards, in Ubuntu, copy the new results back into the repo:"
echo "  bash scripts/collect_results.sh $WORK"
