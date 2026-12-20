# 1) temperature curve with the new R2
sed '/^\.control/,$d' bg_start.spice > tb_curve.spice
cat >> tb_curve.spice << 'EOF'
.control
dc temp -40 125 5
meas dc vmax max v(ref)
meas dc vmin min v(ref)
meas dc v25 find v(ref) at=25
let ppm = (vmax - vmin)/(v25*165)*1e6
echo "CURVE vref=$&v25 ppm=$&ppm"
.endc
.end
EOF
ngspice -b tb_curve.spice 2>/dev/null | grep CURVE

# 2) power up from 0 V: supply and bias ramp in 10 us
for temp in -40 27 125
do
  sed -e '/^\.control/,$d' \
      -e 's/^Vdd vdd 0 .*/Vdd vdd 0 pwl(0 0 10u 1.8)/' \
      -e 's/^Ib *vdd ib .*/Ib vdd ib pwl(0 0 10u 8u)/' bg_start.spice > tb_up.spice
  cat >> tb_up.spice << EOF
.temp $temp
.control
tran 10n 60u uic
meas tran vpeak max v(ref)
meas tran vlo min v(ref) from=40u to=60u
meas tran vhi max v(ref) from=40u to=60u
echo "START temp=$temp peak=\$&vpeak low=\$&vlo high=\$&vhi"
.endc
.end
EOF
  ngspice -b tb_up.spice 2>/dev/null | grep START
done
