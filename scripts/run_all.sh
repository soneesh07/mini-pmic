#!/bin/bash
# install the area-scaled op-amp (v3) and LDO error amp, then rerun every check
# run inside the tools terminal:  bash run_all.sh
# needs these scripts in the same folder: run_corners.sh, run_icmr.sh, run_bandgap.sh,
#   run_ldo_f.sh, run_ldo_f2.sh, run_ldo_tran.sh, run_chain.sh, run_mc.sh,
#   and the files bg_start.spice, tb_corner.spice is made by run_corners.sh itself
# do NOT run run_ldo_ac.sh again, it rewrites amp1.spice with the old sizes

# ---------- 1) install the new sizes (only once, old files are kept) ----------
if [ ! -f opamp_v2.spice ]
then
  cp opamp.spice opamp_v2.spice
  cp amp1.spice amp1_v1.spice

  # op-amp v3: matched devices have four times the total width (fingers of 5 um)
  cat > opamp.spice << 'EOF'
* two stage op-amp v3, matched devices 4x larger for lower offset
.subckt opamp inp inn out vdd ib
XM1 n1   inn tail 0   sky130_fd_pr__nfet_01v8_lvt L=0.5 W=80  nf=16
XM2 o1   inp tail 0   sky130_fd_pr__nfet_01v8_lvt L=0.5 W=80  nf=16
XM3 n1   n1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=20  nf=4
XM4 o1   n1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=20  nf=4
XM5 tail ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3   m=4
XM6 out  o1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=200 nf=40
XM7 out  ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3   m=20
XM8 ib   ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3   m=2
Rz o1 nz 3k
Cc nz out 1.5p
.ends
EOF

  # LDO error amp (single stage): same scaling for the pair and mirror
  cat > amp1.spice << 'EOF'
.subckt amp1 inp inn out vdd ib
XM1 n1   inn tail 0   sky130_fd_pr__nfet_01v8_lvt L=0.5 W=80 nf=16
XM2 out  inp tail 0   sky130_fd_pr__nfet_01v8_lvt L=0.5 W=80 nf=16
XM3 n1   n1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=20 nf=4
XM4 out  n1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=20 nf=4
XM5 tail ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3  m=4
XM8 ib   ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3  m=2
.ends
EOF
  echo "installed op-amp v3 and amp1 v2 (old files: opamp_v2.spice, amp1_v1.spice)"
fi

# ---------- 2) rerun everything, one log per script ----------
mkdir -p results

for script in run_corners run_icmr run_bandgap run_ldo_f run_ldo_f2 run_ldo_tran run_chain run_mc
do
  if [ -f $script.sh ]
  then
    echo "=== $script ==="
    bash $script.sh 2>&1 | tee results/$script.log
  else
    echo "=== $script.sh is missing, skipped ==="
  fi
done

# ---------- 3) collect plots and tables ----------
cp -f *.png results/ 2>/dev/null
cp -f corners.csv icmr.csv f_stab.csv f_psrr.csv results/ 2>/dev/null

echo
echo "all done: logs, plots and tables are in the results folder"
