#!/bin/bash
# redraw every schematic (needs: pip install schemdraw matplotlib)
# run from this folder; writes .svg and .png next to the scripts (white background), copy them up one level
python3 opamp.py && python3 bandgap.py && python3 amp1.py && python3 ldo.py
