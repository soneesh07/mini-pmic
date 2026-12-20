#!/bin/bash
# HISTORICAL: written for op-amp v2 (kept in docs/opamp_v2.spice). It reads opamp_v2.spice, not the current opamp.spice.
# op-amp variants: total width scaled by k with fingers of 5 um (nf), AC check and offset Monte Carlo
# run inside the tools terminal:  bash run_variants.sh
# needs opamp.spice in the same folder (it is not changed)

N=100
rm -f var_*.txt

# AC template: loop closed at DC, open at AC
cat > tb_var_ac.spice << 'EOF'
* op-amp variant AC test
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include opamp_var.spice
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
ac dec 50 1 1g
let gain_db = db(v(out))
let ph = 180/pi*cph(v(out))
meas ac dcgain find gain_db at=1
meas ac ugf when gain_db=0
meas ac ph_ugf find ph when gain_db=0
let pm = 180 + ph_ugf
echo "AC CORNER TEMP VCM gain=$&dcgain ugf=$&ugf pm=$&pm"
.endc
.end
EOF

# offset template: unity gain buffer, mismatch on
cat > tb_var_mc.spice << 'EOF'
* op-amp variant offset Monte Carlo
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice tt
.param mc_mm_switch=1
.include opamp_var.spice

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vin inp 0 0.75
X1 inp out out vdd ib opamp
CL out 0 5p

.control
let n = 0
dowhile n < NRUNS
  op
  echo "$&v(out)" >> OUTFILE
  reset
  let n = n + 1
end
.endc
.end
EOF
sed -i "s/NRUNS/$N/" tb_var_mc.spice

# name, input pair m, mirror m, second stage PMOS m
# name and scale factor k (k=1 is the original electrical design)
run_variant () {
  name=$1
  k=$2

  pair_w=$((20 * k))
  pair_nf=$((4 * k))
  mir_w=$((5 * k))
  mir_nf=$k
  sec_w=$((50 * k))
  sec_nf=$((10 * k))

  # W is total width, nf splits it into fingers of 5 um
  sed -e "/^XM1 /s/W=5 m=4/W=$pair_w nf=$pair_nf/" -e "/^XM2 /s/W=5 m=4/W=$pair_w nf=$pair_nf/" \
      -e "/^XM3 /s/W=5 m=1/W=$mir_w nf=$mir_nf/" -e "/^XM4 /s/W=5 m=1/W=$mir_w nf=$mir_nf/" \
      -e "/^XM6 /s/W=5 m=10/W=$sec_w nf=$sec_nf/" opamp_v2.spice > opamp_var.spice

  echo "VARIANT $name (k=$k): pair W=$pair_w nf=$pair_nf, mirror W=$mir_w nf=$mir_nf, second stage W=$sec_w nf=$sec_nf"

  # typical case, and the hard cases
  for case in "tt 27 0.75" "ss 125 0.55" "ss -40 1.05"
  do
    set -- $case
    sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/VCM/$3/g" tb_var_ac.spice > run.spice
    ngspice -b run.spice 2>/dev/null | grep "^AC"
  done

  sed -e "s/OUTFILE/var_${name}.txt/" tb_var_mc.spice > run.spice
  ngspice -b run.spice > run.log 2>&1
  if [ ! -s var_${name}.txt ]
  then
    echo "MC FAILED for $name, error from ngspice:"
    grep -i -E "error|fatal|no model|unknown" run.log | head -3
  else
    awk -v name=$name '{d = $1 - 0.75; s += d; ss += d*d}
        END { m = s/NR; sig = sqrt((ss - NR*m*m)/(NR-1))*1000;
              printf "OFFSET %s: sigma %.2f mV over %d runs, predicted Vref sigma %.1f mV\n", name, sig, NR, sig*9.9 }' var_${name}.txt
  fi
  echo
}

run_variant A 1
run_variant B 2
run_variant C 4
