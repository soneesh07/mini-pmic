#!/bin/bash
# HISTORICAL: compares LDO compensation options with the old op-amp v2 and the old amp1 sizes (written to amp1_old.spice, so the current amp1.spice is never touched).
# LDO loop gain and phase margin: compare compensation options (tt, 27 C)
# run inside the tools terminal:  bash run_ldo_ac.sh

# error amp without its Miller cap
sed -e 's/^\.subckt opamp /.subckt ampnc /' -e '/^Rz /d' -e '/^Cc /d' opamp_v2.spice > ampnc.spice

# single stage error amp (first stage only)
cat > amp1_old.spice << 'EOF'
.subckt amp1 inp inn out vdd ib
XM1 n1   inn tail 0   sky130_fd_pr__nfet_01v8_lvt L=0.5 W=5 m=4
XM2 out  inp tail 0   sky130_fd_pr__nfet_01v8_lvt L=0.5 W=5 m=4
XM3 n1   n1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=5 m=1
XM4 out  n1  vdd  vdd sky130_fd_pr__pfet_01v8     L=0.5 W=5 m=1
XM5 tail ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3 m=4
XM8 ib   ib  0    0   sky130_fd_pr__nfet_01v8     L=0.5 W=3 m=2
.ends
EOF

cat > tb_ldo_ac.spice << 'EOF'
* LDO loop gain, loop broken at the feedback node
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.include opamp_v2.spice
.include ampnc.spice
.include amp1_old.spice

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vref vref 0 0.9

* L closes the loop at DC, C injects the AC signal
Lfb fb fbx 1G
Cin fbx src 1G
Vin src 0 dc 0 ac 1

AMPLINE
XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200
R1 vout fb 60k
R2 fb 0 90k

COMPLINE
Cout vout c1 COUT
Resr c1 0 ESR
Iload vout 0 ILOAD

.nodeset v(vout)=1.5 v(fb)=0.9 v(fbx)=0.9

.control
op
set vo = $&v(vout)
ac dec 50 0.1 1g
let t = -v(fb)
let gain_db = db(t)
let ph = 180/pi*cph(t)
meas ac dcgain find gain_db at=0.1
meas ac ugf when gain_db=0 cross=last
meas ac ph_ugf find ph when gain_db=0 cross=last
let pm = 180 + ph_ugf
echo "NAME,ILOAD,$vo,$&dcgain,$&ugf,$&pm" >> ldo_ac.csv
.endc
.end
EOF

echo "config,load,vout,gain_db,ugf,pm" > ldo_ac.csv

# arguments: name, amp line, compensation line, Cout, ESR
run_case () {
  for load in 0 1m 10m
  do
    sed -e "s/NAME/$1/g" -e "s/AMPLINE/$2/" -e "s/COMPLINE/$3/" \
        -e "s/COUT/$4/g" -e "s/ESR/$5/g" -e "s/ILOAD/$load/g" tb_ldo_ac.spice > run.spice
    ngspice -b run.spice > run.log 2>&1
  done
  echo "done: $1"
}

two="X1 fbx vref gate vdd ib opamp"
nocc="X1 fbx vref gate vdd ib ampnc"
one="X1 vref fbx gate vdd ib amp1"

run_case A_2stage_100p     "$two"  "* no extra cap"    100p 0.01
run_case B_2stage_1u       "$two"  "* no extra cap"    1u   0.5
run_case C_noCc_1u         "$nocc" "* no extra cap"    1u   0.5
run_case D_2stage_Cm_100p  "$two"  "Cm vout gate 5p"   100p 0.01
run_case E_1stage_Cm_100p  "$one"  "Cm vout gate 5p"   100p 0.01
run_case F_1stage_1u       "$one"  "* no extra cap"    1u   0.5

echo
cat ldo_ac.csv
