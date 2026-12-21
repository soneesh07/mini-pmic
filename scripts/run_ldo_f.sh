for case in "tt 27" "ss -40" "ss 125" "ff -40" "ff 125"
do
  set -- $case
  sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" ldo_dc_f.spice > run.spice
  ngspice -b run.spice 2>/dev/null | grep "^F "
done
