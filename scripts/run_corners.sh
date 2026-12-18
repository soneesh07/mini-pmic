#!/bin/bash
# op-amp corner + temperature test
# run inside the tools terminal:  bash run_corners.sh
# needs opamp.spice in the same folder

cat > tb_corner.spice << 'EOF'
* op-amp corner test
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include opamp.spice
.temp TEMP

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vin inp 0 dc VCM ac 1
Lfb out inn 1G
Cfb inn 0 1G
X1 inp inn out vdd ib opamp
CL out 0 5p

.control
op
set vo = $&v(out)
set tail = $&v(x1.tail)

ac dec 50 1 1g
let gain_db = db(v(out))
let ph = 180/pi*cph(v(out))
meas ac dcgain find gain_db at=1
meas ac ugf when gain_db=0
meas ac ph_ugf find ph when gain_db=0
let pm = 180 + ph_ugf

echo "CORNER,TEMP,VCM,$vo,$tail,$&dcgain,$&ugf,$&pm" >> corners.csv
.endc
.end
EOF

echo "corner,temp,vcm,vout,vtail,gain_db,ugf,pm" > corners.csv

for corner in tt ss ff
do
  for temp in -40 27 125
  do
    # approximate Vbe at this temperature
    if [ $temp = -40 ]; then vbe=0.83; fi
    if [ $temp = 27 ];  then vbe=0.70; fi
    if [ $temp = 125 ]; then vbe=0.55; fi

    for vcm in 0.75 $vbe
    do
      sed -e "s/CORNER/$corner/g" -e "s/TEMP/$temp/g" -e "s/VCM/$vcm/g" tb_corner.spice > run.spice
      ngspice -b run.spice > run.log 2>&1
      echo "done: $corner $temp $vcm"
    done
  done
done

echo
cat corners.csv
