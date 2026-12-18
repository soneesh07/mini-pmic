#!/bin/bash
# op-amp input range, output swing and Bode plot (tt, 27 C)
# run inside the tools terminal:  bash run_range.sh

# 1) input range: unity gain buffer, sweep the input
cat > tb_icmr.spice << 'EOF'
* input common mode range
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.include opamp.spice
Vdd vdd 0 1.8
Ib  vdd ib 8u
Vin inp 0 0.75
X1 inp out out vdd ib opamp
CL out 0 5p
.control
dc Vin 0 1.8 0.005
wrdata icmr.txt v(out)
.endc
.end
EOF

# 2) output swing: inverting amplifier with gain of 10
cat > tb_swing.spice << 'EOF'
* output swing
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.include opamp.spice
Vdd vdd 0 1.8
Ib  vdd ib 8u
Vcm inp 0 0.75
Vs  in 0 0.75
R1  in inn 1meg
R2  inn out 10meg
X1 inp inn out vdd ib opamp
.control
dc Vs 0.55 0.95 0.0005
wrdata swing.txt v(out) v(inn)
.endc
.end
EOF

# 3) Bode plot data
cat > tb_bode.spice << 'EOF'
* bode data
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.include opamp.spice
Vdd vdd 0 1.8
Ib  vdd ib 8u
Vin inp 0 dc 0.75 ac 1
Lfb out inn 1G
Cfb inn 0 1G
X1 inp inn out vdd ib opamp
CL out 0 5p
.control
ac dec 50 1 1g
let gain_db = db(v(out))
let ph = 180/pi*cph(v(out))
wrdata bode.txt gain_db ph
.endc
.end
EOF

# remove old data so a failed run can't show old numbers
rm -f icmr.txt swing.txt bode.txt

ngspice -b tb_icmr.spice  > icmr.log 2>&1
ngspice -b tb_swing.spice > swing.log 2>&1
ngspice -b tb_bode.spice  > bode.log 2>&1

# input range = where output follows input within 5 mV
awk '{e = $2 - $1; if (e < 0) e = -e;
      if (e < 0.005) { if (lo == "") lo = $1; hi = $1 } }
     END { printf "input range : %.3f V to %.3f V\n", lo, hi }' icmr.txt

# output swing = where the inverting input still stays at 0.75 V
awk '{e = $4 - 0.75; if (e < 0) e = -e;
      if (e < 0.005) { if (lo == "" || $2 < lo) lo = $2;
                       if ($2 > hi) hi = $2 } }
     END { printf "output swing: %.3f V to %.3f V\n", lo, hi }' swing.txt

python3 << 'EOF'
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

d = np.loadtxt("bode.txt")
f = d[:, 0]
gain = d[:, 1]
phase = d[:, 3]

fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(8, 6), sharex=True)
ax1.semilogx(f, gain)
ax1.axhline(0, color="gray", linestyle="--")
ax1.set_ylabel("Gain (dB)")
ax1.set_title("Two-stage op-amp open loop response (TT, 27 C, CL = 5 pF)")
ax1.grid(True, which="both")

ax2.semilogx(f, phase)
ax2.set_ylabel("Phase (deg)")
ax2.set_xlabel("Frequency (Hz)")
ax2.grid(True, which="both")

plt.tight_layout()
plt.savefig("bode.png", dpi=150)
print("saved bode.png")
EOF
