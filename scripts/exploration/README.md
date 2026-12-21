# Exploration scripts

Earlier experiments that led to the final design. They are kept as a record of how the design evolved.
`setup_workdir.sh` copies them into the working folder, so they run there.

| Script | Status | What it was for |
|---|---|---|
| `run_pass.sh` | Still valid | Sizes the LDO pass transistor (units of W = 5 um needed for 10 mA at 100 and 200 mV dropout) |
| `run_mm.sh` | Still valid | Shows that the mismatch switch must be set after the library line |
| `run_mmscale.sh` | Still valid | Shows that mismatch averages with real width but not with the `m` multiplier |
| `run_startup.sh` | Superseded by `run_bandgap.sh` | First startup test of the bandgap |
| `run_variants.sh` | Historical | Op-amp area scaling with `m` (no mismatch improvement) |
| `run_variants_nf.sh` | Historical | Area scaling with fingers and the wrong total width (it broke the op-amp) |
| `run_variants_w.sh` | Historical | Area scaling with total width (the version that worked, now op-amp v3) |
| `run_ldo_ac.sh` | Historical | Six LDO compensation options with the old two-stage op-amp. Result: only the single-stage amp was stable |
| `run_ldo_dc.sh` | Historical | LDO DC test with the two-stage amp (unstable option) |
| `run_leak_test.sh` | Record of the fix decision | Tests fixes for the LDO no-load leakage at fast-hot (smaller divider, bleeder, longer pass channel). The 30k / 45k divider was chosen |

The historical scripts read `opamp_v2.spice` and `amp1_old.spice` (copies of the earlier designs in `docs/`),
so they never touch the current `opamp.spice` and `amp1.spice`.
