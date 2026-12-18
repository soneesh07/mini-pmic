for case in "tt 27" "ss -40" "ss 125"
do
  set -- $case
  sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" pass.spice > run.spice
  ngspice -b run.spice 2>/dev/null | grep "^UNITS"
done
