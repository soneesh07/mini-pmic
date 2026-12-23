# Design notes

How the design got to its final form, what went wrong on the way, and where each number in the README comes from.
All simulations use ngspice 47 with the open SKY130 models from the IIC-OSIC-TOOLS Docker image.

## 1. Architecture

Supply 1.8 V (1.6 to 2.0 V), temperature -40 to 125 C.

1. **Bandgap** (two-stage op-amp + PNP 1:8) makes Vref of about 1.22 V.
2. A 31.86k / 90k divider turns Vref into 0.9 V.
3. A **single-stage error amplifier** compares 0.9 V with the feedback voltage and drives the gate of a PMOS pass device (200 fingers of 5 um, L = 0.15 um).
4. A 30k / 45k feedback divider sets Vout = 0.9 V x 1.667 = 1.5 V. The output capacitor is 1 uF with 0.1 to 2 ohm ESR.

## 2. Op-amp

**Input pair.** The bandgap amplifier sees its inputs at about one Vbe: 0.85 V at -40 C and 0.565 V at 125 C (simulated PNP at 10 uA). A standard NMOS pair (Vth 0.569 V at 1 uA x W/L) has too little headroom, so the pair is low-Vth NMOS (Vth 0.461 V). The PMOS mirror load and the NMOS tail then still fit.

**First sizing** from gm/Id curves: 8 uA per input device, 16 uA tail, Cc 1.8 pF, nulling resistor Rz 3k. At TT it gave 69.9 dB, 10.8 MHz, 79.8 degrees. Lowering Cc to 1.5 pF gave 12.65 MHz and 75.6 degrees at 102.6 uA.

**Hot corner failure.** At 125 C with the input at 0.55 V the GBW fell to 6.5 to 8.2 MHz (target 10 MHz). The tail transistor had only 50 to 70 mV across it and left saturation. A wider input pair and tail (v2) brought the worst GBW to 10.76 MHz.

**Mismatch and area (v3).** The first Monte Carlo gave an offset sigma of 5.3 mV and a Vref sigma of 56 mV. Making the devices bigger with the `m` multiplier did nothing (offset sigma stayed about 6.3 mV). A test of two identical NMOS devices showed why: in these ngspice models mismatch averages with real width but not with `m`.

| Device | Current mismatch sigma |
|---|---|
| W = 1 um, m = 1 | 5.80 % |
| W = 1 um, m = 4 | 5.39 % |
| W = 4 um, m = 1 | 2.72 % |

Setting `nf` with the same total W wrongly shrank the finger width and broke the op-amp. The version that worked sets the total width and splits it into fingers of 5 um (W is the total). Scaling the input pair, the mirror and the second-stage PMOS by k = 1, 2, 4 gave offset sigma 3.66, 2.89 and 2.27 mV with all AC specs intact, and k = 4 became op-amp v3. The files `docs/opamp_v2.spice` and `docs/opamp_v1.spice` are the earlier versions.

## 3. Bandgap

Vref = Vbe(Q1) + (R2 / R1) x Vt x ln 8. With I = 10 uA per branch, R1 = 5.5k, R2 about 9 x R1. A sweep of R2 near 49.5k gave about 29 ppm/C; trimming to 48.7k (the ends of the temperature range were 4 mV apart) gave 18 ppm/C at TT.

**Dead state.** The first temperature sweep showed 5 of 12 temperatures with Vref near 0 V or 0.6 V (all nodes equal, no current). This is the usual zero-current solution. The startup circuit is an inverter (XS1, XS2) that senses ref and turns on XS3, which injects current into node a while ref is low. With it, every temperature settles at 1.221 to 1.227 V and a power-up from 0 V works at all nine corner and temperature combinations.

**Offset amplification.** An offset Vos in the amplifier appears at Vref multiplied by 1 + R2/R1, which is 9.85 here. That explains the spread: 2.28 mV x 9.9 is 22.6 mV, against a measured 25.6 mV.

## 4. LDO

**Pass device.** At 10 mA with the gate at 0.2 V, units of W = 5 um at L = 0.15 um needed for 100 mV dropout: 98 (TT), 152 (SS, -40 C), 113 (SS, 125 C); for 200 mV: 46, 69, 54. L = 0.5 um needs about four times more. 200 units (1000 um) were used.

**Compensation.** Six options, phase margin in degrees at 0 / 1 / 10 mA, rounded (TT, 27 C, old op-amp; exact values in `results/history/ldo_ac.csv`):

| Option | 0 mA | 1 mA | 10 mA |
|---|---|---|---|
| A: two-stage op-amp, 100 pF output | 2 | 16 | 38 |
| B: two-stage, 1 uF, ESR 0.5 ohm | 31 | 30 | 56 |
| C: two-stage without Cc, 1 uF | 94 | 46 | 19 |
| D: two-stage, 5 pF from output to gate, 100 pF | -19 | 9 | 18 |
| E: single stage, 5 pF Miller, 100 pF | 13 | 83 | 89 |
| **F: single stage, 1 uF, ESR 0.5 ohm** | **90** | **95** | **100** |

Only F keeps more than 60 degrees at every load. The cost is lower loop gain (about 45 dB), which sets the load and line regulation numbers.

**Leakage at fast-hot.** With the first divider (60k / 90k, 10 uA) the no-load output at FF, 125 C rose to 1.564 V. 1.564 V over 150 kohm is 10.4 uA: the pass device leaks that much even when off, more than the divider can sink. Fixes tried at that corner:

| Variant | No-load Vout | Load regulation |
|---|---|---|
| 60k / 90k (original) | 1.564 V | 6.29 mV/mA |
| 30k / 45k (20 uA) | 1.530 V | 2.89 mV/mA |
| 20k / 30k (30 uA) | 1.525 V | 2.34 mV/mA |
| 60k / 90k plus 100k bleeder | 1.527 V | 2.53 mV/mA |
| Pass L = 0.18 um, 240 units | 1.523 V | 2.5 mV/mA |

The 30k / 45k divider was adopted: same ratio, 10 uA more supply current, and TT and SS barely move. It is recorded in `scripts/exploration/run_leak_test.sh`.

## 5. Monte Carlo

100 runs, mismatch only, TT, 27 C, with `.param mc_mm_switch=1` set **after** the `.lib` line (before it, the library resets it to 0). The runs are not seeded, so each execution gives slightly different numbers: Vref sigma 25.4 to 25.6 mV (2.1 %), LDO output sigma 29 to 34 mV, op-amp offset sigma 2.3 to 2.6 mV. Resistors are ideal, so resistor mismatch is not in these numbers.

## 6. What would come next

- Real poly resistors and a real bias current generator (the bandgap's own supply sensitivity would then limit PSRR at low frequency).
- A trim of R2 (digital code) to bring the 2 % one-sigma spread down.
- Layout, DRC and LVS, and a post-layout comparison.

## 7. Where each number comes from

| Result | Script | Output |
|---|---|---|
| Op-amp corners | `run_corners.sh` | `results/corners.csv` |
| Op-amp input range | `run_icmr.sh` | `results/icmr.csv` |
| Op-amp supply and load capacitor sweep | `run_opamp_sweeps.sh` | `results/opamp_sweeps.csv` |
| Op-amp power, slew, swing, LDO dropout | `run_final.sh`, `run_range.sh` | `results/run_final.log`, `bode.png` |
| Bandgap temperature, supply, startup | `run_bandgap.sh` | `results/run_bandgap.log`, `bg_*.png` |
| LDO DC regulation | `run_ldo_f.sh` | `results/run_ldo_f.log` |
| LDO stability and PSRR | `run_ldo_f2.sh`, `run_ldo_plots.sh` | `f_stab.csv`, `f_psrr.csv`, `ldo_pm_load.csv`, `ldo_pm_vs_load.png`, `ldo_psrr.png` |
| LDO transients | `run_ldo_tran.sh` | `ldo_tran_load.png`, `ldo_tran_line.png` |
| Full chain power-up | `run_chain.sh` | `chain_powerup.png` |
| Monte Carlo | `run_mc.sh` | `mc_hist.png` |
| Netlist check | `run_netlist_check.sh` | printed values |

Conventions: the dropout is the supply minus the output at the point where Vout has fallen 30 mV (2 %) below its 1.8 V value, at 10 mA. PSRR is quoted at 10 Hz in place of DC.
