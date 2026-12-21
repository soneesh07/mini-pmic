#!/bin/bash
# op-amp over the plan's supply range (1.6 to 2.0 V) and load capacitor range (2 to 5 pF)
# run inside the tools terminal:  bash run_opamp_sweeps.sh

cat > tb_sweep.spice << 'EOF'
* op-amp AC test at one supply and load capacitor
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include opamp.spice
.temp TEMP

Vdd vdd 0 VDDVAL
Ib  vdd ib 8u
Vin inp 0 dc 0.75 ac 1
Lfb out inn 1G
Cfb inn 0 1G
X1 inp inn out vdd ib opamp
CL out 0 CLVAL

.control
op
ac dec 50 1 1g
let gain_db = db(v(out))
let ph = 180/pi*cph(v(out))
meas ac dcgain find gain_db at=1
meas ac ugf when gain_db=0
meas ac ph_ugf find ph when gain_db=0
let pm = 180 + ph_ugf
echo "CORNER,TEMP,VDDVAL,CLVAL,$&dcgain,$&ugf,$&pm" >> opamp_sweeps.csv
.endc
.end
EOF

echo "corner,temp,vdd,cl,gain_db,ugf,pm" > opamp_sweeps.csv

for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  for vdd in 1.6 1.8 2.0
  do
    for cl in 2p 5p
    do
      sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/VDDVAL/$vdd/g" -e "s/CLVAL/$cl/g" tb_sweep.spice > run.spice
      ngspice -b run.spice > run.log 2>&1
    done
  done
  echo "done: $1 $2"
done

cat opamp_sweeps.csv
echo
awk -F, 'NR > 1 {
  if (g == "" || $5 < g) g = $5
  if (u == "" || $6 < u) u = $6
  if (p == "" || $7 < p) p = $7
  n++ }
  END { printf "SWEEP SUMMARY over %d runs: lowest gain %.1f dB, lowest GBW %.2f MHz, lowest phase margin %.1f deg\n", n, g, u/1e6, p }' opamp_sweeps.csv
