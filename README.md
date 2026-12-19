# Mini PMIC: op-amp, bandgap reference and LDO in SKY130

A small power-management chain designed at transistor level with the open SKY130 PDK and simulated with ngspice.

```mermaid
flowchart LR
  VDD["Supply 1.6 - 2.0 V"] --> BG["Bandgap<br/>two-stage op-amp, PNP 1:8, startup circuit"]
  BG -->|"Vref 1.22 V"| DIV["Divider 31.86k / 90k"]
  DIV -->|"0.9 V"| EA["Error amp<br/>single stage"]
  EA -->|gate| PASS["PMOS pass device<br/>W = 1000 um, L = 0.15 um"]
  VDD --> PASS
  PASS --> OUT["Vout 1.5 V<br/>Cout 1 uF, ESR"]
  OUT --> FB["Feedback divider 60k / 90k"]
  FB --> EA
```

- **Op-amp:** two-stage, Miller compensated (Cc with nulling resistor), low-Vth NMOS input pair, used as the bandgap amplifier.
- **Bandgap:** PTAT + CTAT with PNP devices (1:8 ratio), inverter-based startup circuit.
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

Targets were set before simulation. "Typical" is TT, 27 C, 1.8 V. "Worst" is the worst value found over the corners and temperatures listed in the notes column.

### Two-stage op-amp (CL = 5 pF)

| Spec | Target | Typical | Worst | Notes |
|---|---|---|---|---|
| DC gain | > 60 dB | 71.0 dB | 68.4 dB | TT/SS/FF, -40/27/125 C, input at 0.75 V and at about Vbe(T) |
| Unity-gain bandwidth | > 10 MHz | 17.7 MHz | 13.0 MHz | same 18 runs |
| Phase margin | > 60 deg | 70.0 deg | 67.9 deg | same 18 runs |
| Slew rate | > 5 V/us | 9.6 up, 8.6 down | not run | TT, 27 C only |
| Power | < 200 uW | 187 uW | not run | TT, 27 C, 1.8 V, includes bias branch |
| Input range (gain > 60 dB and GBW > 10 MHz) | report | 0.45 to 1.25 V | 0.55 to 1.15 V | worst is SS, -40 C |
| Output swing | report | 0.001 to 1.787 V | not run | TT, light load |
| Input offset | report | sigma 2.28 mV | not run | 100 mismatch runs, TT |

### Bandgap reference

| Spec | Target | Typical | Worst | Notes |
|---|---|---|---|---|
| Vref | about 1.2 V | 1.2208 V | 1.2165 to 1.2244 V | across TT/SS/FF at 25 C |
| Temperature coefficient | < 50 ppm/C | 17.8 ppm/C | 28.5 ppm/C (SS) | -40 to 125 C, box method |
| Supply sensitivity | report | 4.7 mV/V | 4.8 mV/V | 1.6 to 2.0 V, 27 C |
| Startup from 0 V | all corners | works | 9 of 9 | TT/SS/FF at -40/27/125 C, 10 us supply ramp |
| Vref spread | report | sigma 25.6 mV (2.1 %) | not run | 100 mismatch runs, TT |

### LDO (Vout 1.5 V, Cout = 1 uF)

| Spec | Target | Typical | Worst | Notes |
|---|---|---|---|---|
| Output at 10 mA, 1.8 V supply | about 1.5 V | 1.5001 V | 1.4983 to 1.5016 V | TT, SS, FF |
| Output at no load, 1.8 V supply | about 1.5 V | 1.516 V | 1.511 to 1.519 V | TT and SS only |
| Load regulation (0 to 10 mA) | report | 1.6 mV/mA | 2.0 mV/mA | TT and SS |
| Line regulation (1.7 to 2.0 V, 10 mA) | report | 5.7 mV/V | 7.8 mV/V | TT and SS |
| Dropout at 10 mA (30 mV drop) | report | 88 mV | 130 mV (SS, -40 C) | TT/SS/FF, hot and cold |
| PSRR at 10 mA | report | 45 dB at 10 Hz to 1 kHz, 51 dB at 1 MHz | 42.6 dB | TT and SS, 10 Hz to 1 MHz |
| PSRR at 1 mA | report | 64 dB at 10 Hz | 64 dB | at or above this up to 1 MHz |
| Phase margin vs load | > 60 deg | 71 to 138 deg | 68.8 deg | loads 0, 1, 10 mA; ESR 0.1, 0.5, 2 ohm; TT and SS |
| Load step 0 to 10 mA | report | droop 16 mV, settles in 1.2 us | droop 20 mV, 1.6 us | 1 us edge; mostly the DC load-regulation shift |
| Line step 1.7 to 2.0 V | report | 1.7 mV peak | 2.4 mV peak | 10 mA load |
| Power-up from 0 V (full chain) | settles | 99 % at 21 us | 99 % at 29 us | bandgap + divider + LDO, no overshoot |
| Output spread | report | sigma 29 mV (about 2 %) | not run | 100 mismatch runs, TT |

## Plots

| | |
|---|---|
| Op-amp open-loop response | `results/bode.png` |
| Bandgap Vref vs temperature | `results/bg_temp.png` |
| Bandgap Vref vs supply | `results/bg_supply.png` |
| Bandgap startup | `results/bg_startup.png` |
| LDO load step | `results/ldo_tran_load.png` |
| LDO line step | `results/ldo_tran_line.png` |
| Full chain power-up | `results/chain_powerup.png` |
| Monte Carlo histograms | `results/mc_hist.png` |

## Design notes

- **Input stage:** the bandgap amplifier sees an input near one Vbe (0.55 V hot to 0.85 V cold). A standard NMOS or PMOS pair does not have the headroom, so low-Vth NMOS devices are used and the input range was checked at each corner.
- **Hot corner fix:** the first op-amp lost bandwidth at 125 C with a 0.55 V input because the tail transistor fell out of saturation. A wider input pair and tail fixed it (worst GBW went from 6.5 to 10.8 MHz, now 13.0 MHz).
- **Startup:** without a startup circuit the bandgap settled into a zero-current state at several temperatures. An inverter that senses Vref and injects current into the PNP branch fixed it at all 9 corner and temperature combinations.
- **LDO stability:** none of four two-stage error-amp options (Miller compensation, with and without extra capacitors) kept 60 deg of phase margin at all three loads; the worst load of each option gave between -19 and 30 deg. A single-stage amplifier with a 1 uF output capacitor and ESR was stable at every load, ESR and corner tested. The cost is lower loop gain, so load and line regulation are in mV/mA and mV/V, not tens of uV.
- **Mismatch scaling:** in these ngspice models the multiplier `m` does not average random mismatch (a pair with m = 4 mismatched like m = 1), while real total width does. The input pair and mirror were widened by 4x with fingers of 5 um (offset sigma 6.3 mV to 2.3 mV, Vref sigma 56 mV to 26 mV).
- **Vref spread explained:** an offset Vos in the bandgap amplifier appears at Vref multiplied by about 10 (1 + R2/R1), which matches the Monte Carlo result (2.28 mV x 9.9 is 22.6 mV, measured 25.6 mV).

## Limitations

- Resistors and bias currents in the bandgap and LDO are **ideal**. Resistor mismatch and the bandgap's own supply sensitivity feeding the bias are not modelled, so spreads and PSRR are optimistic.
- Monte Carlo is mismatch only, at TT and 27 C, 100 runs. It does not combine process corners with mismatch.
- A 2 % (1 sigma) output spread means about +/- 6 % at 3 sigma. Trimming would be needed for a tighter output.
- No-load output sits about 1 % above 1.5 V because of the single-stage error amplifier's gain.
- LDO stability, PSRR and regulation were run at TT and SS corners. Dropout, the bandgap and the op-amp include FF.
- Load transients used 1 us edges. A faster edge would give a larger dynamic droop.
- No layout, DRC or LVS was done. The schematics in `schematics/` are diagrams drawn from the netlists, not Xschem files; the simulations ran from the SPICE netlists in `netlists/`.

## Repository layout

```
mini-pmic/
  README.md
  netlists/       op-amp, LDO error amp and bandgap netlists
  schematics/     schematic diagrams (SVG and PNG) and the scripts that draw them
  testbenches/    ngspice decks used by the scripts
  scripts/        run_*.sh: sweeps, Monte Carlo, plots
  results/        plots (PNG), tables (CSV), logs
  docs/           design notes
```

## How to run

1. Install Docker Desktop (WSL 2 on Windows) and clone IIC-OSIC-TOOLS (`https://github.com/iic-jku/iic-osic-tools`).
2. Start it with `./start_x.sh`, put this folder in the design directory, and open the terminal that appears.
3. Copy the netlists, testbenches and scripts into one working folder (the scripts expect them side by side).
4. Run `bash run_all.sh` to repeat every check. It writes logs and plots to `results/`.
