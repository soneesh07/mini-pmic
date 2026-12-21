#!/bin/bash
# Phase 2b: rerun everything that depends on the LDO divider (now 30k / 45k)
# run inside the tools terminal, in the working folder:  bash run_phase2b.sh
mkdir -p results
for script in run_ldo_f run_ldo_f2 run_ldo_tran run_chain run_ldo_plots run_mc run_final
do
  echo "=== $script ==="
  bash $script.sh 2>&1 | tee results/$script.log
done
cp -f *.png results/ 2>/dev/null
cp -f f_stab.csv f_psrr.csv ldo_pm_load.csv opamp_sweeps.csv results/ 2>/dev/null
echo
echo "phase 2b simulations done"
