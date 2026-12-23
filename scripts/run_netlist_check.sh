#!/bin/bash
# Check that the clean subcircuit netlists (bandgap, ldo, pmic) reproduce the chain results.
# run inside the tools terminal, in the working folder:  bash run_netlist_check.sh
#
# expected from the full-chain power-up runs (within a few mV; those were transients):
#   tt 27 C:  vref 1.2196 V, vout 1.5159 V at no load, 1.5013 V at 10 mA
#   ss -40 C: vref 1.2183 V, vout 1.5100 V at no load, 1.4979 V at 10 mA

for case in "tt 27" "ss -40"
do
  set -- $case
  for load in 0 10m
  do
    sed -e "s/CORNER/$1/g" -e "s/TEMP/$2/g" -e "s/ILOAD/$load/g" tb_pmic.spice > run.spice
    ngspice -b run.spice 2>/dev/null | grep "^NETLIST"
  done
done
