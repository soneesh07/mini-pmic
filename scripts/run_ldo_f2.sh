#!/bin/bash
# LDO option F: phase margin vs corner, load and ESR, then PSRR
# run inside the tools terminal:  bash run_ldo_f2.sh
# needs amp1.spice (made by run_ldo_ac.sh) in the same folder

cat > tb_f_ac.spice << 'EOF'
* LDO option F loop gain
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
meas ac dcgain find gain_db at=0.1
meas ac ugf when gain_db=0 cross=last
meas ac ph_ugf find ph when gain_db=0 cross=last
let pm = 180 + ph_ugf
echo "CORNER,TEMP,ILOAD,ESR,$&dcgain,$&ugf,$&pm" >> f_stab.csv
.endc
.end
EOF

cat > tb_f_psrr.spice << 'EOF'
* LDO option F PSRR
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
let g = db(v(vout))
meas ac p10 find g at=10
meas ac p1k find g at=1k
meas ac p100k find g at=100k
meas ac p1m find g at=1meg
let a10 = -p10
let a1k = -p1k
let a100k = -p100k
let a1m = -p1m
echo "CORNER,TEMP,ILOAD,$&a10,$&a1k,$&a100k,$&a1m" >> f_psrr.csv
.endc
.end
EOF

echo "corner,temp,load,esr,gain_db,ugf,pm" > f_stab.csv
echo "corner,temp,load,psrr_10Hz,psrr_1kHz,psrr_100kHz,psrr_1MHz" > f_psrr.csv

for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  for load in 0 1m 10m
  do
    for esr in 0.1 0.5 2
    do
      sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/ILOAD/$load/g" -e "s/ESR/$esr/g" tb_f_ac.spice > run.spice
      ngspice -b run.spice > run.log 2>&1
    done
    sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/ILOAD/$load/g" tb_f_psrr.spice > run.spice
    ngspice -b run.spice > run.log 2>&1
  done
  echo "done: $1 $2"
done

echo
echo "--- stability ---"
cat f_stab.csv
echo
echo "--- PSRR (dB) ---"
cat f_psrr.csv
