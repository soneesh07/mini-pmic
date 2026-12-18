rm -f mm_scale.txt
ngspice -b mm_scale.spice > /dev/null 2>&1
awk '{ for (k = 0; k < 3; k++) {
         a = $(1 + 2*k); b = $(2 + 2*k);
         d = (a - b) / ((a + b) / 2);
         s[k] += d; q[k] += d*d }
     }
     END { split("W=1_m=1 W=1_m=4 W=4_m=1", nm, " ");
           for (k = 0; k < 3; k++) {
             m = s[k]/NR; sig = sqrt((q[k] - NR*m*m)/(NR-1)) * 100;
             printf "%s : current mismatch sigma %.2f %% (%d runs)\n", nm[k+1], sig, NR } }' mm_scale.txt
