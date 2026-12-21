#!/bin/bash
# LDO no-load leakage: compare fixes at the fast-hot corner (and TT, SS cold to check nothing else breaks)
# run inside the tools terminal, in the working folder:  bash run_leak_test.sh
# needs amp1.spice in the same folder

cat > tb_leak.spice << 'EOF'
* LDO DC test with one candidate fix
.lib /foss/pdks/sky130A/libs.tech/ngspice/sky130.lib.spice CORNER
.include amp1.spice
.temp TEMP

Vdd vdd 0 1.8
Ib  vdd ib 8u
Vref vref 0 0.9

X1 vref fb gate vdd ib amp1
PASSLINE
Rf1 vout fb RF1VAL
Rf2 fb 0 RF2VAL
BLEEDLINE
Iload vout 0 1m

.nodeset v(vout)=1.5 v(fb)=0.9

.control
alter Iload dc = 0
op
set v0 = $&v(vout)
alter Iload dc = 10m
op
set v10 = $&v(vout)
let loadreg = ($v0 - $v10)/10*1000
echo "LEAK NAME CORNER TEMP noload=$v0 full=$v10 loadreg_mV_per_mA=$&loadreg"
.endc
.end
EOF

P0="XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.15 W=5 m=200"

# arguments: name, pass device line, Rf1, Rf2, bleeder line
run_variant () {
  for case in "ff 125" "tt 27" "ss -40"
  do
    set -- "$1" "$2" "$3" "$4" "$5" $case
    name=$1
    sed -e "s|PASSLINE|$2|" -e "s|RF1VAL|$3|" -e "s|RF2VAL|$4|" -e "s|BLEEDLINE|$5|" \
        -e "s/NAME/$name/" -e "s/CORNER/$6/g" -e "s/TEMP/$7/g" tb_leak.spice > run.spice
    ngspice -b run.spice 2>/dev/null | grep "^LEAK"
  done
}

echo "=== baseline: divider 60k / 90k (10 uA) ==="
run_variant base   "$P0" 60k 90k "* no bleeder"
echo "=== divider 30k / 45k (20 uA) ==="
run_variant div20  "$P0" 30k 45k "* no bleeder"
echo "=== divider 20k / 30k (30 uA) ==="
run_variant div30  "$P0" 20k 30k "* no bleeder"
echo "=== baseline divider plus 100k bleeder (15 uA extra) ==="
run_variant bleed  "$P0" 60k 90k "Rbl vout 0 100k"
echo "=== longer pass channel L = 0.18 um, 240 units (may not exist as a model bin) ==="
run_variant L018   "XP vout gate vdd vdd sky130_fd_pr__pfet_01v8 L=0.18 W=5 m=240" 60k 90k "* no bleeder"
