#!/bin/bash
# full chain power-up: supply ramp -> bandgap starts -> LDO output settles
# run inside the tools terminal:  bash run_chain.sh
# needs bg_start.spice, opamp.spice and amp1.spice in the same folder

# the LDO part, added after the bandgap
cat > chain_part.spice << 'EOF'

* divider from the bandgap: 1.2186 V down to 0.9 V
Rt ref vr 31.86k
Rb vr 0 90k

* LDO error amp (option F): inp = divided reference, inn = feedback
.include amp1.spice
Ib2 vdd ib2 pwl(0 0 10u 8u)
X2 vr fb gate vdd ib2 amp1

XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200
Rf1 vout fb 30k
Rf2 fb 0 45k

Cout vout c1 1u
Resr c1 0 0.5
Iload vout 0 ILOADLINE

.temp TEMP
.control
tran 50n 300u uic
wrdata OUTFILE v(vdd) v(ref) v(vout) v(gate)
.endc
.end
EOF

rm -f chain_*.txt

for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  corner=$1
  temp=$2
  for load in 0 10m
  do
    # bandgap netlist without its own control block; supply and bias ramp from 0
    sed -e '/^\.control/,$d' \
        -e "s/sky130\.lib\.spice tt/sky130.lib.spice $corner/" \
        -e 's/^Vdd vdd 0 .*/Vdd vdd 0 pwl(0 0 10u 1.8)/' \
        -e 's/^Ib *vdd ib .*/Ib vdd ib pwl(0 0 10u 8u)/' bg_start.spice > run.spice

    # load ramps up together with the supply
    cat chain_part.spice >> run.spice
    sed -i -e "s/TEMP/$temp/" \
           -e "s/ILOADLINE/pwl(0 0 10u $load)/" \
           -e "s/OUTFILE/chain_${corner}_${temp}_${load}.txt/" run.spice
    ngspice -b run.spice > run.log 2>&1
  done
  echo "done: $corner $temp"
done

python3 << 'EOF'
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

cases = [("tt", "27"), ("ss", "-40"), ("ss", "125"), ("ff", "-40"), ("ff", "125")]

print("FULL CHAIN POWER-UP (supply ramps 0 to 1.8 V in 10 us)")
for c, T in cases:
    for load in ["0", "10m"]:
        d = np.loadtxt("chain_%s_%s_%s.txt" % (c, T, load))
        t = d[:, 0]
        vref = d[:, 3]
        vout = d[:, 5]
        v_end = vout[-1]
        peak = vout.max()
        idx = np.where(vout >= 0.99 * v_end)[0]
        t_up = t[idx[0]] * 1e6 if len(idx) else float("nan")
        tail = vout[t > 250e-6]
        print("  %s %4s C, load %3s: vref %.4f V, vout %.4f V, peak %.4f V, reaches 99%% at %.1f us, ripple in last 50 us %.2f mV"
              % (c, T, load, vref[-1], v_end, peak, t_up, (tail.max() - tail.min()) * 1000))

d = np.loadtxt("chain_tt_27_10m.txt")
plt.figure(figsize=(7, 4))
plt.plot(d[:, 0] * 1e6, d[:, 1], label="VDD")
plt.plot(d[:, 2] * 1e6, d[:, 3], label="Vref (bandgap)")
plt.plot(d[:, 4] * 1e6, d[:, 5], label="Vout (LDO)")
plt.xlabel("Time (us)")
plt.ylabel("Voltage (V)")
plt.title("Full chain power-up (TT, 27 C, 10 mA load)")
plt.grid(True)
plt.legend()
plt.tight_layout()
plt.savefig("chain_powerup.png", dpi=150)
print("saved chain_powerup.png")
EOF
