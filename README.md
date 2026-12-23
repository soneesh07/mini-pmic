# Mini PMIC: op-amp, bandgap reference and LDO in SKY130

A small power-management chain designed at transistor level with the open SKY130 PDK and simulated with ngspice:
a two-stage op-amp, a PNP bandgap reference that uses it, and a 1.5 V low-dropout regulator driven by the bandgap.

```mermaid
flowchart LR
  VDD["Supply 1.6 - 2.0 V"] --> BG["Bandgap<br/>two-stage op-amp, PNP 1:8, startup circuit"]
  BG -->|"Vref 1.22 V"| DIV["Divider 31.86k / 90k"]
  DIV -->|"0.9 V"| EA["Error amp<br/>single stage"]
  EA -->|gate| PASS["PMOS pass device<br/>W = 1000 um, L = 0.15 um"]
  VDD --> PASS
  PASS --> OUT["Vout 1.5 V<br/>Cout 1 uF, ESR"]
  OUT --> FB["Feedback divider 30k / 45k"]
  FB --> EA
```

- **Op-amp:** two-stage, Miller compensated (Cc with nulling resistor), low-Vth NMOS input pair, used as the bandgap amplifier.
- **Bandgap:** PTAT + CTAT with PNP devices (1:8 ratio) and an inverter-based startup circuit.
- **LDO:** 1.5 V output, 0 to 10 mA, PMOS pass device, single-stage error amplifier (same input-stage topology as the op-amp), 1 uF output capacitor with ESR.

Tools: SKY130 open PDK (open_pdks), ngspice 47, IIC-OSIC-TOOLS Docker image (also provides Xschem), Python and matplotlib for plots. Circuits are simulated from SPICE netlists.

## Schematics

Transistor-level diagrams drawn from the netlists (see `schematics/README.md`).

**Two-stage op-amp (v3)**

![Op-amp schematic](schematics/opamp.png)

**Bandgap reference with startup circuit**

![Bandgap schematic](schematics/bandgap.png)

**LDO error amplifier (single stage)**

![Error amplifier schematic](schematics/amp1.png)

**LDO**

![LDO schematic](schematics/ldo.png)

## Results

Targets were set before simulation. "Typical" is TT, 27 C, 1.8 V. "Worst" is the worst value found over the corners listed in the notes column.

Corner coverage: the op-amp and the bandgap were run at TT, SS and FF, each at -40, 27 and 125 C. The LDO was run at five corners: TT 27 C, SS -40 and 125 C, FF -40 and 125 C. Monte Carlo is TT, 27 C.

### Two-stage op-amp (CL = 5 pF unless noted)

| Spec | Target | Typical | Worst | Notes |
|---|---|---|---|---|
| DC gain | > 60 dB | 71.0 dB | 67.6 dB | worst over the 18-run corner table and the 30-run supply / CL sweep |
| Unity-gain bandwidth | > 10 MHz | 17.7 MHz | 13.0 MHz | same runs |
| Phase margin | > 60 deg | 70.0 deg | 67.9 deg | same runs |
| Supply and load capacitor | 1.6 to 2.0 V, 2 to 5 pF | | passes | five corners x three supplies x two capacitors |
| Slew rate | > 5 V/us | 9.6 up, 8.6 down | not run | TT, 27 C only |
| Power | < 200 uW | 187 uW | not run | TT, 27 C, 1.8 V, includes the bias branch |
| Input range (gain > 60 dB and GBW > 10 MHz) | report | 0.45 to 1.25 V | 0.55 to 1.15 V | worst is SS, -40 C |
| Output swing | report | 0.001 to 1.787 V | not run | TT, light load |
| Input offset | report | sigma 2.3 to 2.6 mV | not run | two 100-run mismatch runs, TT |

### Bandgap reference

| Spec | Target | Typical | Worst | Notes |
|---|---|---|---|---|
| Vref | about 1.2 V | 1.2208 V | 1.2165 to 1.2244 V | across TT/SS/FF at 25 C |
| Temperature coefficient | < 50 ppm/C | 17.8 ppm/C | 28.5 ppm/C (SS) | -40 to 125 C, box method |
| Supply sensitivity | report | 4.7 mV/V | 4.8 mV/V | 1.6 to 2.0 V, 27 C |
| Startup from 0 V | all corners | works | 9 of 9 | TT/SS/FF at -40/27/125 C, 10 us supply ramp |
| Vref spread | report | sigma 25.4 to 25.6 mV (2.1 %) | not run | two 100-run mismatch runs, TT |

### LDO (Vout 1.5 V, Cout = 1 uF)

| Spec | Target | Typical | Worst | Notes |
|---|---|---|---|---|
| Output at 10 mA, 1.8 V supply | about 1.5 V | 1.5001 V | 1.4983 to 1.5016 V | five corners |
| Output at no load, 1.8 V supply | about 1.5 V | 1.515 V | 1.510 to 1.530 V | worst is FF, 125 C |
| Load regulation (0 to 10 mA) | report | 1.5 mV/mA | 2.9 mV/mA | FF, 125 C |
| Line regulation (1.7 to 2.0 V, 10 mA) | report | 5.8 mV/V | 7.8 mV/V | SS and FF, 125 C |
| Dropout at 10 mA (30 mV drop) | report | 88 mV | 130 mV | SS, -40 C |
| Vout at 1.6 V supply, 10 mA | report | 1.494 V | 1.470 V | SS, -40 C |
| PSRR at 10 mA | report | 45.0 dB at 10 Hz to 1 kHz, 47.2 dB at 1 MHz | 42.5 dB (10 Hz, 1 kHz), 43.1 dB (100 kHz), 45.1 dB (1 MHz) | 10 Hz stands in for DC |
| PSRR at 1 mA | report | 63.8 dB at 10 Hz | 52.0 dB (10 Hz), 63.6 dB (1 MHz) | |
| PSRR at no load | report | 54.6 dB at 10 Hz | 29.9 dB (10 Hz), 94.7 dB (1 MHz) | worst is FF, 125 C |
| Phase margin vs load | > 60 deg | 71 to 138 deg | 68.8 deg | 7 load currents (0 to 10 mA), ESR 0.1 and 0.5 ohm; SS, 125 C, 10 mA, ESR 0.1 ohm is the lowest |
| Load step 0 to 10 mA | report | droop 15 mV, settles in 1.0 us | droop 29 mV, 2.5 us | 1 us edge; most of the droop is the DC load-regulation shift |
| Line step 1.7 to 2.0 V | report | 1.7 mV peak | 2.4 mV peak | 10 mA load |
| Power-up from 0 V (full chain) | settles | 99 % at 21 us | 99 % at 29 us | bandgap + divider + LDO, no overshoot |
| Output spread | report | sigma 29 to 34 mV (about 2 %) | not run | two 100-run mismatch runs, TT; includes the bandgap spread |

## Plots

**Op-amp open-loop response**

![Op-amp Bode plot](results/bode.png)

**Bandgap**

![Vref vs temperature](results/bg_temp.png)
![Vref vs supply](results/bg_supply.png)
![Bandgap startup](results/bg_startup.png)

**LDO**

![LDO phase margin vs load](results/ldo_pm_vs_load.png)
![LDO PSRR](results/ldo_psrr.png)
![LDO load step](results/ldo_tran_load.png)
![LDO line step](results/ldo_tran_line.png)

**Full chain and Monte Carlo**

![Full chain power-up](results/chain_powerup.png)
![Monte Carlo histograms](results/mc_hist.png)

## Design notes

The short version; the full story with numbers is in [`docs/design-notes.md`](docs/design-notes.md).

- **Input stage:** the bandgap amplifier sees its inputs near one Vbe (0.565 V at 125 C to 0.85 V at -40 C), so a standard NMOS or PMOS pair has no headroom. Low-Vth NMOS devices are used, and the input range was checked at every corner.
- **Hot corner fix:** the first op-amp lost bandwidth at 125 C with a 0.55 V input because the tail transistor left saturation (GBW 6.5 MHz). A wider input pair and tail fixed it; the worst GBW is now 13.0 MHz.
- **Startup:** without a startup circuit the bandgap settled in a zero-current state at 5 of 12 temperatures. An inverter that senses Vref and injects current into the PNP branch fixed it at all 9 corner and temperature combinations.
- **LDO stability:** none of four two-stage error-amp options kept 60 degrees at all three loads. A single-stage amplifier with a 1 uF output capacitor and ESR was stable at every load, ESR and corner tested. The cost is lower loop gain, so regulation is quoted in mV/mA and mV/V.
- **Leakage at fast-hot:** with a 10 uA feedback divider the pass device leaked more than the divider could sink at FF, 125 C and no load (Vout 1.564 V). A 20 uA divider (30k / 45k) brought it to 1.530 V.
- **Mismatch scaling:** in these ngspice models the multiplier `m` does not average random mismatch, while real total width does. Widening the input pair and mirror 4x (fingers of 5 um) cut the op-amp offset sigma from 6.3 mV to 2.3 mV and the Vref sigma from 56 mV to 26 mV.
- **Vref spread explained:** an offset Vos in the bandgap amplifier appears at Vref multiplied by about 10 (1 + R2/R1), which matches the Monte Carlo (2.28 mV x 9.9 is 22.6 mV, measured 25.6 mV).

## Limitations

- Resistors and bias currents are **ideal**. Resistor mismatch and the bandgap's own supply sensitivity feeding the bias are not modelled, so spreads and PSRR are optimistic.
- Monte Carlo is mismatch only, at TT and 27 C, 100 runs, not seeded (results move a little from run to run). It does not combine process corners with mismatch.
- A 2 % (one sigma) output spread means about +/- 6 % at 3 sigma. Trimming would be needed for a tighter output.
- The no-load output sits 0.7 % to 2 % above 1.5 V because the single-stage error amplifier has limited gain.
- At FF, 125 C and no load the pass-device leakage still reduces the DC loop gain to 25 dB (44 to 48 dB elsewhere) and the PSRR at 10 Hz to 29.9 dB.
- At a 1.6 V supply and 10 mA, the output at SS, -40 C is 1.470 V (2 % low). The dropout is 130 mV there.
- Load transients used 1 us edges. A faster edge would give a larger dynamic droop.
- No layout, DRC or LVS. The schematics are diagrams drawn from the netlists, not Xschem files.

## Repository layout

```
mini-pmic/
  README.md
  netlists/       op-amp, LDO error amp, bandgap, LDO and top-level subcircuits
  schematics/     schematic diagrams (SVG and PNG) and the scripts that draw them
  testbenches/    ngspice decks used by the scripts
  scripts/        run_*.sh: sweeps, Monte Carlo, plots (see scripts/README.md)
  results/        plots (PNG), tables (CSV), logs; results/history holds earlier design versions
  docs/           design notes and the earlier op-amp versions
  layout/         empty (not done)
```

## How to run

1. Install Docker Desktop (WSL 2 on Windows) and clone IIC-OSIC-TOOLS (`https://github.com/iic-jku/iic-osic-tools`).
2. Start it with `./start_x.sh`. A terminal opens; the folder `~/eda/designs` is visible inside it as `/foss/designs`.
3. In Ubuntu, build a flat working folder from this repo: `bash scripts/setup_workdir.sh` (creates `~/eda/designs/mini-pmic-work`).
4. In the IIC-OSIC-TOOLS terminal: `cd /foss/designs/mini-pmic-work` and `bash run_all.sh`. It writes logs and plots to `results/`.
5. Optional, in Ubuntu: `bash scripts/collect_results.sh` copies the new results back into this repo.
6. `bash run_netlist_check.sh` checks that `netlists/pmic.spice` reproduces the full-chain numbers.
