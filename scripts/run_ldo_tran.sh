#!/bin/bash
# LDO option F: load step (0 to 10 mA) and line step (1.7 to 2.0 V)
# run inside the tools terminal:  bash run_ldo_tran.sh
# needs amp1.spice in the same folder

cat > tb_f_tran.spice << 'EOF'
* LDO option F transient
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include amp1.spice
.temp TEMP

VDDLINE
Ib  vdd ib 8u
Vref vref 0 0.9

X1 vref fb gate vdd ib amp1
XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200
R1 vout fb 30k
R2 fb 0 45k

Cout vout c1 1u
Resr c1 0 0.5
ILOADLINE

.nodeset v(vout)=1.5 v(fb)=0.9

.control
tran 100n 400u
wrdata OUTFILE v(vout)
.endc
.end
EOF

rm -f load_*.txt line_*.txt

for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  corner=$1
  temp=$2

  # load step: 0 to 10 mA at 100 us, back to 0 at 251 us, supply 1.8 V
  sed -e "s/CORNER/$corner/g" -e "s/TEMP/$temp/g" \
      -e "s/VDDLINE/Vdd vdd 0 1.8/" \
      -e "s/ILOADLINE/Iload vout 0 pulse(0 10m 100u 1u 1u 150u 400u)/" \
      -e "s/OUTFILE/load_${corner}_${temp}.txt/" tb_f_tran.spice > run.spice
  ngspice -b run.spice > run.log 2>&1

  # line step: supply 1.7 to 2.0 V at 100 us, back at 250 us, load 10 mA
  sed -e "s/CORNER/$corner/g" -e "s/TEMP/$temp/g" \
      -e "s/VDDLINE/Vdd vdd 0 pwl(0 1.7 100u 1.7 101u 2.0 250u 2.0 251u 1.7 400u 1.7)/" \
      -e "s/ILOADLINE/Iload vout 0 10m/" \
      -e "s/OUTFILE/line_${corner}_${temp}.txt/" tb_f_tran.spice > run.spice
  ngspice -b run.spice > run.log 2>&1

  echo "done: $corner $temp"
done

python3 << 'EOF'
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

cases = [("tt", "27"), ("ss", "-40"), ("ss", "125"), ("ff", "-40"), ("ff", "125")]

def settle_time(t, v, t_start, v_final, band=0.005):
    # last time after t_start that vout is outside the band, relative to t_start
    mask = (t > t_start) & (t < 249e-6)
    bad = np.where(np.abs(v[mask] - v_final) > band)[0]
    if len(bad) == 0:
        return 0.0
    return (t[mask][bad[-1]] - t_start) * 1e6

print("LOAD STEP 0 -> 10 mA (settling band 5 mV)")
for c, T in cases:
    d = np.loadtxt("load_%s_%s.txt" % (c, T))
    t, v = d[:, 0], d[:, 1]
    v_before = v[np.searchsorted(t, 99e-6)]
    v_final = v[np.searchsorted(t, 249e-6)]
    droop = (v_before - v[(t > 100e-6) & (t < 250e-6)].min()) * 1000
    st = settle_time(t, v, 100e-6, v_final)
    over = (v[(t > 251e-6)].max() - v_before) * 1000
    print("  %s %4s C: before %.4f V, droop %.1f mV, settle %.1f us, overshoot on release %.1f mV"
          % (c, T, v_before, droop, st, over))

print("LINE STEP 1.7 -> 2.0 V (10 mA load)")
for c, T in cases:
    d = np.loadtxt("line_%s_%s.txt" % (c, T))
    t, v = d[:, 0], d[:, 1]
    v_before = v[np.searchsorted(t, 99e-6)]
    v_final = v[np.searchsorted(t, 249e-6)]
    peak = np.abs(v[(t > 100e-6) & (t < 250e-6)] - v_before).max() * 1000
    st = settle_time(t, v, 100e-6, v_final)
    print("  %s %4s C: before %.4f V, peak deviation %.1f mV, settled shift %.1f mV, settle %.1f us"
          % (c, T, v_before, peak, (v_final - v_before) * 1000, st))

for name, title in [("load", "Load step 0 to 10 mA"), ("line", "Line step 1.7 to 2.0 V")]:
    plt.figure(figsize=(7, 4))
    for c, T in cases:
        d = np.loadtxt("%s_%s_%s.txt" % (name, c, T))
        plt.plot(d[:, 0] * 1e6, d[:, 1], label="%s %s C" % (c.upper(), T))
    plt.xlabel("Time (us)")
    plt.ylabel("Vout (V)")
    plt.title("LDO " + title + " (Cout = 1 uF, ESR = 0.5 ohm)")
    plt.grid(True)
    plt.legend()
    plt.tight_layout()
    plt.savefig("ldo_tran_%s.png" % name, dpi=150)
print("saved ldo_tran_load.png, ldo_tran_line.png")
EOF
