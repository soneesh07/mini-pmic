echo "--- A: switch before the library ---"
ngspice -b mm_a.spice 2>/dev/null | grep -E "^i[12] ="
echo "--- B: switch after the library ---"
ngspice -b mm_b.spice 2>/dev/null | grep -E "^i[12] ="
