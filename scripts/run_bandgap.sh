#!/bin/bash
# bandgap: temperature, supply sweep and startup at tt/ss/ff, then plots
# run inside the tools terminal:  bash run_bandgap.sh
# needs bg_start.spice and opamp.spice in the same folder

rm -f curve_*.txt line_*.txt start_*.txt

for corner in tt ss ff
do
  # circuit only (no old control block), with this corner
  sed -e '/^\.control/,$d' -e "s/sky130\.lib\.spice tt/sky130.lib.spice $corner/" bg_start.spice > core.spice

  # temperature sweep and supply sweep
  cp core.spice tb_dc.spice
  cat >> tb_dc.spice << 'EOF'
.control
dc temp -40 125 5
meas dc vmax max v(ref)
meas dc vmin min v(ref)
meas dc v25 find v(ref) at=25
let ppm = (vmax - vmin)/(v25*165)*1e6
echo "TEMP CORNER vref=$&v25 ppm=$&ppm"
wrdata curve_CORNER.txt v(ref)

dc Vdd 1.6 2.0 0.01
meas dc vlow find v(ref) at=1.6
meas dc vhigh find v(ref) at=2.0
let linereg = (vhigh - vlow)/0.4*1000
echo "SUPPLY CORNER vref1.6=$&vlow vref2.0=$&vhigh mV_per_V=$&linereg"
wrdata line_CORNER.txt v(ref)
.endc
.end
EOF
  sed -i "s/CORNER/$corner/g" tb_dc.spice
  ngspice -b tb_dc.spice 2>/dev/null | grep -E "^(TEMP|SUPPLY)"

  # power up from 0 V
  for temp in -40 27 125
  do
    sed -e 's/^Vdd vdd 0 .*/Vdd vdd 0 pwl(0 0 10u 1.8)/' \
        -e 's/^Ib *vdd ib .*/Ib vdd ib pwl(0 0 10u 8u)/' core.spice > tb_up.spice
    cat >> tb_up.spice << 'EOF'
.temp TEMPVAL
.control
tran 10n 60u uic
meas tran vpeak max v(ref)
meas tran vlo min v(ref) from=40u to=60u
meas tran vhi max v(ref) from=40u to=60u
echo "START CORNER temp=TEMPVAL peak=$&vpeak low=$&vlo high=$&vhi"
wrdata start_CORNER_TEMPVAL.txt v(vdd) v(ref)
.endc
.end
EOF
    sed -i -e "s/CORNER/$corner/g" -e "s/TEMPVAL/$temp/g" tb_up.spice
    ngspice -b tb_up.spice 2>/dev/null | grep "^START"
  done
done

python3 << 'EOF'
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

corners = ["tt", "ss", "ff"]

# Vref vs temperature
plt.figure(figsize=(7, 4))
for c in corners:
    d = np.loadtxt("curve_" + c + ".txt")
    plt.plot(d[:, 0], d[:, 1], label=c.upper())
plt.xlabel("Temperature (C)")
plt.ylabel("Vref (V)")
plt.title("Bandgap Vref vs temperature (VDD = 1.8 V)")
plt.grid(True)
plt.legend()
plt.tight_layout()
plt.savefig("bg_temp.png", dpi=150)

# Vref vs supply
plt.figure(figsize=(7, 4))
for c in corners:
    d = np.loadtxt("line_" + c + ".txt")
    plt.plot(d[:, 0], d[:, 1], label=c.upper())
plt.xlabel("VDD (V)")
plt.ylabel("Vref (V)")
plt.title("Bandgap Vref vs supply (27 C)")
plt.grid(True)
plt.legend()
plt.tight_layout()
plt.savefig("bg_supply.png", dpi=150)

# startup waveform
d = np.loadtxt("start_tt_27.txt")
plt.figure(figsize=(7, 4))
plt.plot(d[:, 0] * 1e6, d[:, 1], label="VDD")
plt.plot(d[:, 2] * 1e6, d[:, 3], label="Vref")
plt.xlabel("Time (us)")
plt.ylabel("Voltage (V)")
plt.title("Bandgap startup (TT, 27 C)")
plt.grid(True)
plt.legend()
plt.tight_layout()
plt.savefig("bg_startup.png", dpi=150)

print("saved bg_temp.png, bg_supply.png, bg_startup.png")
EOF
