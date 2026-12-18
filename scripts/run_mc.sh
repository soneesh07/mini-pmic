#!/bin/bash
# Monte Carlo mismatch, 100 runs each (tt corner, 27 C, 1.8 V supply)
#   1) op-amp input offset
#   2) bandgap Vref
#   3) full chain Vout at no load and at 10 mA
# run inside the tools terminal:  bash run_mc.sh
# needs bg_start.spice, opamp.spice and amp1.spice in the same folder

N=100
rm -f mc_*.txt

# ---------- 1) op-amp offset: unity gain buffer at 0.75 V ----------
cat > mc_offset.spice << 'EOF'
* op-amp offset, mismatch on
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.param mc_mm_switch=1
.include opamp.spice

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vin inp 0 0.75
X1 inp out out vdd ib opamp
CL out 0 5p

.control
let n = 0
dowhile n < NRUNS
  op
  echo "$&v(out)" >> mc_offset.txt
  reset
  let n = n + 1
end
.endc
.end
EOF
sed -i "s/NRUNS/$N/" mc_offset.spice
ngspice -b mc_offset.spice > mc_run.log 2>&1
echo "done: offset"

# ---------- 2) bandgap Vref ----------
# bandgap circuit with the mismatch switch added after the library line
sed -e '/^\.control/,$d' -e 's|^\.lib .*|&\n.param mc_mm_switch=1|' bg_start.spice > mc_base.spice

cp mc_base.spice mc_bg.spice
cat >> mc_bg.spice << 'EOF'
.nodeset v(ref)=1.2 v(a)=0.7 v(b)=0.7
.control
let n = 0
dowhile n < NRUNS
  op
  echo "$&v(ref)" >> mc_vref.txt
  reset
  let n = n + 1
end
.endc
.end
EOF
sed -i "s/NRUNS/$N/" mc_bg.spice
ngspice -b mc_bg.spice > mc_run.log 2>&1
echo "done: bandgap"

# ---------- 3) full chain: bandgap + divider + LDO ----------
for load in 0 10m
do
  cp mc_base.spice mc_chain.spice
  cat >> mc_chain.spice << 'EOF'
.include amp1.spice
Rt ref vr 31.86k
Rb vr 0 90k
Ib2 vdd ib2 8u
X2 vr fb gate vdd ib2 amp1
XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200
Rf1 vout fb 60k
Rf2 fb 0 90k
Iload vout 0 ILOAD
.nodeset v(ref)=1.2 v(a)=0.7 v(b)=0.7 v(vr)=0.9 v(fb)=0.9 v(vout)=1.5
.control
let n = 0
dowhile n < NRUNS
  op
  echo "$&v(ref) $&v(vout)" >> mc_chain_ILOAD.txt
  reset
  let n = n + 1
end
.endc
.end
EOF
  sed -i -e "s/NRUNS/$N/" -e "s/ILOAD/$load/g" mc_chain.spice
  ngspice -b mc_chain.spice > mc_run.log 2>&1
  echo "done: chain, load $load"
done

python3 << 'EOF'
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

def stats(name, x, unit, scale):
    x = np.array(x) * scale
    print("  %-26s mean %.3f %s, sigma %.3f %s, min %.3f, max %.3f  (%d runs)"
          % (name, x.mean(), unit, x.std(ddof=1), unit, x.min(), x.max(), len(x)))
    return x

print("MONTE CARLO (mismatch only, tt, 27 C)")
off = np.loadtxt("mc_offset.txt") - 0.75
off_mv = stats("op-amp offset", off, "mV", 1000)
vref = np.loadtxt("mc_vref.txt")
vref_mv = stats("bandgap Vref", vref, "mV", 1000)
print("    Vref sigma / mean = %.2f %%" % (100 * vref.std(ddof=1) / vref.mean()))
c0 = np.loadtxt("mc_chain_0.txt")
c10 = np.loadtxt("mc_chain_10m.txt")
vo0 = stats("LDO Vout, no load", c0[:, 1], "mV", 1000)
vo10 = stats("LDO Vout, 10 mA", c10[:, 1], "mV", 1000)

fig, ax = plt.subplots(1, 3, figsize=(12, 3.5))
ax[0].hist(off_mv, bins=15)
ax[0].set_xlabel("Op-amp offset (mV)")
ax[1].hist(vref_mv, bins=15)
ax[1].set_xlabel("Bandgap Vref (mV)")
ax[2].hist(vo10, bins=15)
ax[2].set_xlabel("LDO Vout at 10 mA (mV)")
for a in ax:
    a.set_ylabel("Runs")
    a.grid(True)
plt.tight_layout()
plt.savefig("mc_hist.png", dpi=150)
print("saved mc_hist.png")
EOF
