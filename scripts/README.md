# Scripts

All scripts run inside the IIC-OSIC-TOOLS terminal and expect every file in one flat folder.
Build that folder from this repo with `bash scripts/setup_workdir.sh`, run the scripts there, and copy the
results back with `bash scripts/collect_results.sh`.

| Script | What it does | Main outputs |
|---|---|---|
| `run_all.sh` | Runs every check below in order and saves a log for each in `results/` | logs, plots, CSVs |
| `run_corners.sh` | Op-amp gain, GBW and phase margin over TT/SS/FF, -40/27/125 C, input at 0.75 V and about Vbe | `corners.csv` |
| `run_icmr.sh` | Op-amp input common-mode range (gain above 60 dB and GBW above 10 MHz) | `icmr.csv` |
| `run_range.sh` | Op-amp output swing and Bode plot | `bode.png` |
| `run_final.sh` | Op-amp power and slew rate, output swing, LDO dropout at five corners | printed values |
| `run_bandgap.sh` | Bandgap temperature coefficient, supply sweep and startup at TT/SS/FF | `bg_*.png` |
| `run_ldo_f.sh` | LDO DC: load regulation, line regulation, V_out at 1.6 V supply | printed values |
| `run_ldo_f2.sh` | LDO phase margin vs corner, load and ESR, and PSRR | `f_stab.csv`, `f_psrr.csv` |
| `run_ldo_tran.sh` | LDO load step and line step | `ldo_tran_*.png` |
| `run_chain.sh` | Full chain power-up: supply ramp, bandgap starts, LDO settles | `chain_powerup.png` |
| `run_mc.sh` | 100-run mismatch Monte Carlo: op-amp offset, V_ref, V_out | `mc_hist.png` |

`exploration/` holds earlier experiments and design iterations. See `exploration/README.md`.
