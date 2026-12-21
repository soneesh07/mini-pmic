#!/bin/bash
# rerun every check and save a log for each in results/
# run inside the tools terminal, in the working folder (build it with scripts/setup_workdir.sh):  bash run_all.sh
# do NOT run exploration/run_ldo_ac.sh from here, it is a historical experiment

mkdir -p results

for script in run_corners run_icmr run_range run_final run_opamp_sweeps run_bandgap run_ldo_f run_ldo_f2 run_ldo_plots run_ldo_tran run_chain run_mc
do
  if [ -f $script.sh ]
  then
    echo "=== $script ==="
    bash $script.sh 2>&1 | tee results/$script.log
  else
    echo "=== $script.sh is missing, skipped ==="
  fi
done

cp -f *.png results/ 2>/dev/null
cp -f corners.csv icmr.csv f_stab.csv f_psrr.csv ldo_pm_load.csv opamp_sweeps.csv results/ 2>/dev/null

echo
echo "all done: logs, plots and tables are in the results folder"
