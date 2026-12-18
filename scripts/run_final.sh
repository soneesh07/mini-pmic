#!/bin/bash
# remaining numbers for the README: op-amp v3 power/slew/swing/Bode and LDO dropout
# run inside the tools terminal:  bash run_final.sh
# needs tb_ac.spice, tb_tran.spice, run_range.sh, ldo_dc_f.spice in the same folder

echo "=== op-amp v3, typical (tt, 27 C) ==="
ngspice -b tb_ac.spice 2>/dev/null | grep -E "^(idd|dcgain|ugf|pm)" | sort -u
ngspice -b tb_tran.spice 2>/dev/null | grep -E "^sr_"

echo
echo "=== op-amp v3, output swing and Bode plot ==="
bash run_range.sh 2>&1 | grep -E "swing|saved"

echo
echo "=== LDO dropout at 10 mA ==="
rm -f drop_*.txt

# same LDO as the DC test, but sweeping the supply downwards
sed '/^\.control/,$d' ldo_dc_f.spice > tb_drop.spice
cat >> tb_drop.spice << 'EOF'
.control
alter Iload dc = 10m
dc Vdd 1.4 1.8 0.005
wrdata OUTFILE v(vout)
.endc
.end
EOF

for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/OUTFILE/drop_$1_$2.txt/" tb_drop.spice > run.spice
  ngspice -b run.spice > run.log 2>&1
done

python3 << 'EOF'
import numpy as np

cases = [("tt", "27"), ("ss", "-40"), ("ss", "125"), ("ff", "-40"), ("ff", "125")]
print("dropout = supply minus output where Vout has fallen 30 mV (2%) below its 1.8 V value")
for c, T in cases:
    try:
        d = np.loadtxt("drop_%s_%s.txt" % (c, T))
    except OSError:
        print("  %s %4s C: no data (simulation failed)" % (c, T))
        continue
    vdd, vout = d[:, 0], d[:, 1]
    ref = vout[np.argmin(np.abs(vdd - 1.8))]
    target = ref - 0.030
    below = np.where(vout < target)[0]
    if len(below) == 0:
        print("  %s %4s C: Vout at 1.8 V = %.4f V, stays within 30 mV all the way down to %.2f V"
              % (c, T, ref, vdd.min()))
        continue
    i = below.max()                 # highest supply where it has already fallen
    j = min(i + 1, len(vdd) - 1)    # next point up, still above the target
    frac = (target - vout[i]) / (vout[j] - vout[i]) if vout[j] != vout[i] else 0
    vd = vdd[i] + frac * (vdd[j] - vdd[i])
    print("  %s %4s C: Vout(1.8 V) = %.4f V, drops 30 mV at supply %.3f V, dropout %.0f mV"
          % (c, T, ref, vd, (vd - target) * 1000))
EOF
