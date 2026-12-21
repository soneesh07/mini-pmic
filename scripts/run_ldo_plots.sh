#!/bin/bash
# LDO plots: phase margin vs load current and PSRR vs frequency, five corners (option F, Cout = 1 uF)
# run inside the tools terminal:  bash run_ldo_plots.sh
# needs amp1.spice in the same folder

cat > tb_pm.spice << 'EOF'
* LDO loop gain at one load current
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include amp1.spice
.temp TEMP

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vref vref 0 0.9

Lfb fb fbx 1G
Cin fbx src 1G
Vin src 0 dc 0 ac 1

X1 vref fbx gate vdd ib amp1
XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200
R1 vout fb 30k
R2 fb 0 45k

Cout vout c1 1u
Resr c1 0 ESR
Iload vout 0 ILOAD

.nodeset v(vout)=1.5 v(fb)=0.9 v(fbx)=0.9

.control
op
ac dec 50 0.1 1g
let t = -v(fb)
let gain_db = db(t)
let ph = 180/pi*cph(t)
meas ac ugf when gain_db=0 cross=last
meas ac ph_ugf find ph when gain_db=0 cross=last
let pm = 180 + ph_ugf
echo "CORNER,TEMP,ILOAD,ESR,$&ugf,$&pm" >> ldo_pm_load.csv
.endc
.end
EOF

cat > tb_psrr2.spice << 'EOF'
* LDO PSRR, ideal reference and bias
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include amp1.spice
.temp TEMP

Vdd vdd 0 dc 1.8 ac 1
Ib  vdd ib 8u
Vref vref 0 0.9

X1 vref fb gate vdd ib amp1
XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200
R1 vout fb 30k
R2 fb 0 45k

Cout vout c1 1u
Resr c1 0 0.5
Iload vout 0 ILOAD

.nodeset v(vout)=1.5 v(fb)=0.9

.control
op
ac dec 20 10 10meg
let psrr = -db(v(vout))
wrdata OUTFILE psrr
.endc
.end
EOF

rm -f ldo_pm_load.csv psrr_*.txt
echo "corner,temp,load,esr,ugf,pm" > ldo_pm_load.csv

for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  for load in 0 10u 100u 300u 1m 3m 10m
  do
    for esr in 0.1 0.5
    do
      sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/ILOAD/$load/g" -e "s/ESR/$esr/g" tb_pm.spice > run.spice
      ngspice -b run.spice > run.log 2>&1
    done
  done
  for load in 0 1m 10m
  do
    sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/ILOAD/$load/g" \
        -e "s/OUTFILE/psrr_$1_$2_$load.txt/" tb_psrr2.spice > run.spice
    ngspice -b run.spice > run.log 2>&1
  done
  echo "done: $1 $2"
done

python3 << 'EOF'
import csv
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

cases = [("tt", "27"), ("ss", "-40"), ("ss", "125"), ("ff", "-40"), ("ff", "125")]
colors = ["tab:blue", "tab:red", "tab:orange", "tab:green", "tab:purple"]
loads = ["0", "10u", "100u", "300u", "1m", "3m", "10m"]

# ---------- phase margin vs load ----------
rows = list(csv.DictReader(open("ldo_pm_load.csv")))
plt.figure(figsize=(8, 4.5))
worst = (999, None)
for (c, T), col in zip(cases, colors):
    for esr, style in [("0.5", "-"), ("0.1", "--")]:
        ys = []
        for ld in loads:
            m = [float(r["pm"]) for r in rows
                 if r["corner"] == c and r["temp"] == T and r["load"] == ld and r["esr"] == esr]
            ys.append(m[0] if m else np.nan)
            if m and m[0] < worst[0]:
                worst = (m[0], "%s %s C, %s A, ESR %s ohm" % (c, T, ld, esr))
        label = "%s %s C" % (c.upper(), T) if esr == "0.5" else None
        plt.plot(range(len(loads)), ys, style, color=col, marker="o", label=label)
plt.axhline(60, color="gray", linestyle=":")
plt.xticks(range(len(loads)), loads)
plt.xlabel("Load current (A)")
plt.ylabel("Phase margin (deg)")
plt.title("LDO phase margin vs load (solid: ESR 0.5 ohm, dashed: ESR 0.1 ohm)")
plt.grid(True)
plt.legend()
plt.tight_layout()
plt.savefig("ldo_pm_vs_load.png", dpi=150)
print("PHASE MARGIN: lowest %.1f deg at %s" % worst)

# ---------- PSRR vs frequency ----------
fig, ax = plt.subplots(1, 3, figsize=(13, 4), sharey=True)
fpts = [10, 1e3, 1e5, 1e6]
print("PSRR (dB) at 10 Hz, 1 kHz, 100 kHz, 1 MHz: lowest over the five corners")
for a, ld, title in zip(ax, ["0", "1m", "10m"], ["no load", "1 mA", "10 mA"]):
    vals = []
    for (c, T), col in zip(cases, colors):
        d = np.loadtxt("psrr_%s_%s_%s.txt" % (c, T, ld))
        a.semilogx(d[:, 0], d[:, 1], color=col, label="%s %s C" % (c.upper(), T))
        vals.append([np.interp(np.log10(f), np.log10(d[:, 0]), d[:, 1]) for f in fpts])
    low = np.min(np.array(vals), axis=0)
    print("  %-8s %s" % (title, "  ".join("%.1f" % x for x in low)))
    a.set_title(title)
    a.set_xlabel("Frequency (Hz)")
    a.grid(True, which="both")
ax[0].set_ylabel("PSRR (dB)")
ax[0].legend()
fig.suptitle("LDO PSRR (ideal reference and bias), Cout = 1 uF, ESR = 0.5 ohm")
plt.tight_layout()
plt.savefig("ldo_psrr.png", dpi=150)
print("saved ldo_pm_vs_load.png, ldo_psrr.png")
EOF
