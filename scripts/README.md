# Scripts

All simulation scripts run inside the IIC-OSIC-TOOLS terminal and expect every file in one flat folder.
Build that folder from this repo with `bash scripts/setup_workdir.sh`, run the scripts there, and copy the
results back with `bash scripts/collect_results.sh`.

| Script | What it does | Main outputs |
|---|---|---|
| `run_all.sh` | Runs every check below in order and saves a log for each in `results/` | logs, plots, CSVs |
| `run_corners.sh` | Op-amp gain, GBW and phase margin over TT/SS/FF, -40/27/125 C, input at 0.75 V and about Vbe | `corners.csv` |
| `run_icmr.sh` | Op-amp input common-mode range (gain above 60 dB and GBW above 10 MHz) | `icmr.csv` |
| `run_range.sh` | Op-amp output swing and Bode plot | `bode.png` |
| `run_final.sh` | Op-amp power and slew rate, output swing, LDO dropout at five corners | printed values |
| `run_opamp_sweeps.sh` | Op-amp at 1.6 / 1.8 / 2.0 V and 2 / 5 pF, five corners | `opamp_sweeps.csv` |
| `run_bandgap.sh` | Bandgap temperature coefficient, supply sweep and startup at TT/SS/FF | `bg_*.png` |
| `run_ldo_f.sh` | LDO DC: load regulation, line regulation, Vout at 1.6 V supply, five corners | printed values |
| `run_ldo_f2.sh` | LDO phase margin vs corner, load and ESR, and PSRR | `f_stab.csv`, `f_psrr.csv` |
| `run_ldo_plots.sh` | LDO phase margin at seven load currents and PSRR vs frequency | `ldo_pm_vs_load.png`, `ldo_psrr.png`, `ldo_pm_load.csv` |
| `run_ldo_tran.sh` | LDO load step and line step | `ldo_tran_*.png` |
| `run_chain.sh` | Full chain power-up: supply ramp, bandgap starts, LDO settles | `chain_powerup.png` |
| `run_mc.sh` | 100-run mismatch Monte Carlo: op-amp offset, Vref, Vout | `mc_hist.png` |
| `run_netlist_check.sh` | Checks that `netlists/pmic.spice` reproduces the chain results | printed values |
| `run_phase2.sh`, `run_phase2b.sh` | Reruns of groups of the scripts above that were used while closing out the project | logs in `results/` |
| `setup_workdir.sh`, `collect_results.sh` | Build the flat working folder and copy results back | |

`exploration/` holds earlier experiments and design iterations. See `exploration/README.md`.
