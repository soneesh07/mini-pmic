#!/bin/bash
# build the repo folder ~/mini-pmic from the working folder
# run in Ubuntu (not in the tools terminal):  bash make_repo.sh
# README.md must be in the working folder or in your Windows Downloads folder

WORK=~/eda/designs/mini-pmic
REPO=~/mini-pmic

mkdir -p $REPO/netlists $REPO/testbenches $REPO/scripts $REPO/results $REPO/docs $REPO/schematics $REPO/layout

cd $WORK

# design netlists
for f in opamp.spice amp1.spice bg_start.spice
do
  [ -f $f ] && cp $f $REPO/netlists/
done

# older versions kept for the design notes
for f in opamp_v2.spice amp1_v1.spice opamp_v1.spice
do
  [ -f $f ] && cp $f $REPO/docs/
done

# testbenches that were written by hand or templates the scripts fill in
for f in nmos_iv.spice gmid.spice vbe.spice pass.spice mm_scale.spice ldo_dc.spice ldo_dc_f.spice \
         bandgap.spice bg_curve.spice tb_ac.spice tb_tran.spice tb_corner.spice tb_cm.spice \
         tb_f_ac.spice tb_f_psrr.spice tb_f_tran.spice tb_var_ac.spice tb_var_mc.spice \
         tb_drop.spice tb_ldo_ac.spice tb_icmr.spice tb_swing.spice tb_bode.spice
do
  [ -f $f ] && cp $f $REPO/testbenches/
done

# scripts
cp run_*.sh $REPO/scripts/ 2>/dev/null
cp make_repo.sh $REPO/scripts/ 2>/dev/null

# results
cp -r results/* $REPO/results/ 2>/dev/null
cp *.png $REPO/results/ 2>/dev/null
cp corners.csv corners_v1.csv icmr.csv f_stab.csv f_psrr.csv ldo_ac.csv $REPO/results/ 2>/dev/null

# README
if [ -f README.md ]
then
  cp README.md $REPO/
elif [ -f /mnt/c/Users/Soneesh/Downloads/README.md ]
then
  cp /mnt/c/Users/Soneesh/Downloads/README.md $REPO/
else
  echo "README.md not found, copy it into $REPO yourself"
fi

# files that should not be uploaded
cat > $REPO/.gitignore << 'EOF'
run.spice
run.log
mc_run.log
core.spice
mc_base.spice
chain_part.spice
mc_*.txt
var_*.txt
curve_*.txt
line_*.txt
start_*.txt
chain_*.txt
load_*.txt
drop_*.txt
EOF

# a note about the empty folders
echo "Xschem schematics are not drawn yet. The designs are in ../netlists." > $REPO/schematics/README.md
echo "No layout done." > $REPO/layout/README.md

cd $REPO
git init -q 2>/dev/null
git add -A

echo
echo "repo folder: $REPO"
find $REPO -maxdepth 2 -not -path '*/.git*' | sort | head -60
echo
echo "next: set your name and email once, commit, then push"
echo "  git config --global user.name \"Your Name\""
echo "  git config --global user.email \"you@example.com\""
echo "  git commit -m \"Mini PMIC: op-amp, bandgap and LDO in SKY130\""
