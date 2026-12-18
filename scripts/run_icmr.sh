#!/bin/bash
# input common mode range, judged by the specs: gain > 60 dB and UGF > 10 MHz
# run inside the tools terminal:  bash run_icmr.sh

cat > tb_cm.spice << 'EOF'
* gain and UGF at one input common mode, output held at 0.9 V
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include opamp.spice
.temp TEMP

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vin inp 0 dc VCM ac 1

* Vsh shifts the feedback so the output sits at 0.9 V for any VCM
Vsh out fb dc {0.9-VCM}
Lfb fb inn 1G
Cfb inn 0 1G

X1 inp inn out vdd ib opamp
CL out 0 5p

.control
ac dec 50 1 1g
let gain_db = db(v(out))
meas ac dcgain find gain_db at=1
meas ac ugf when gain_db=0
echo "CORNER,TEMP,VCM,$&dcgain,$&ugf" >> icmr.csv
.endc
.end
EOF

echo "corner,temp,vcm,gain_db,ugf" > icmr.csv

for case in "tt 27" "ss 125" "ss -40"
do
  set -- $case
  corner=$1
  temp=$2
  for vcm in $(seq 0.40 0.05 1.40)
  do
    sed -e "s/CORNER/$corner/g" -e "s/TEMP/$temp/g" -e "s/VCM/$vcm/g" tb_cm.spice > run.spice
    ngspice -b run.spice > run.log 2>&1
  done
  echo "done: $corner $temp"
done

echo
# lowest and highest input voltage that still meets both specs
awk -F, 'NR > 1 && $4 > 60 && $5 > 1e7 {
           k = $1 " " $2
           if (!(k in lo)) lo[k] = $3
           hi[k] = $3
         }
         END { for (k in lo) print k " : " lo[k] " V to " hi[k] " V" }' icmr.csv
