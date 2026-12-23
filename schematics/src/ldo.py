import schemdraw
import schemdraw.elements as elm
from common import *

def box(d, x0, y0, x1, y1):
    wire(d, (x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0))

with schemdraw.Drawing(show=False) as d:
    d.config(fontsize=10)
    RAIL = 10.0

    # bandgap block and the divider that brings Vref down to 0.9 V
    box(d, -1.2, 10.8, 2.2, 12.4)
    text(d, (0.5, 11.9), "Bandgap", 10)
    text(d, (0.5, 11.35), "Vref = 1.22 V", 8)
    wire(d, (0.5, 10.8), (0.5, 9.6))
    text(d, (0.9, 10.2), "ref", 9, 'left')
    d.add(elm.Resistor().at((0.5, 9.6)).to((0.5, 7.9)))
    text(d, (1.0, 8.75), "Rt 31.86k", 8, 'left')
    wire(d, (0.5, 7.9), (0.5, 6.62))
    dot(d, (0.5, 6.62))
    text(d, (0.1, 6.95), "vr 0.9 V", 8, 'right')
    d.add(elm.Resistor().at((0.5, 6.62)).to((0.5, 4.8)))
    text(d, (1.0, 5.7), "Rb 90k", 8, 'left')
    gnd(d, (0.5, 4.8))

    # error amplifier: single stage, its output is inverted, so vr goes to "-" and fb to "+"
    amp = elm.Opamp().theta(0).at((4.0, 6.0))
    d.add(amp)
    wire(d, (0.5, 6.62), (4.0, 6.62))
    text(d, (5.0, 7.3), "error amp (amp1)", 9, 'left')
    text(d, (5.0, 6.9), "single stage", 8, 'left')

    # pass transistor
    wire(d, (11.0, RAIL), (13.0, RAIL))
    text(d, (10.7, RAIL), "VDD", 10, 'right')
    xp = pmos(d, 12.0, 9.0, "XP", "W/L = 5/0.15 x 200", gate='left', lab=(13.4, 8.4), lha='left')
    wire(d, (12.0, RAIL), (12.0, 9.0))
    wire(d, (6.17, 6.0), (8.5, 6.0), (8.5, xp['gate'][1]), xp['gate'])
    text(d, (8.9, 8.5), "gate", 9, 'left')

    # output node and rail to the right
    vout = (12.0, 7.0)
    wire(d, xp['drain'], vout)
    dot(d, vout)
    wire(d, vout, (24.0, 7.0))
    d.add(elm.Dot(open=True).at((24.0, 7.0)))
    text(d, (24.0, 7.6), "Vout 1.5 V", 10, "center")

    # feedback divider
    FX = 14.5
    dot(d, (FX, 7.0))
    d.add(elm.Resistor().at((FX, 7.0)).to((FX, 5.3)))
    text(d, (FX + 0.5, 6.15), "Rf1 30k", 8, 'left')
    wire(d, (FX, 5.3), (FX, 4.4))
    dot(d, (FX, 4.4))
    text(d, (FX + 0.4, 4.75), "fb 0.9 V", 8, 'left')
    d.add(elm.Resistor().at((FX, 4.4)).to((FX, 2.7)))
    text(d, (FX + 0.5, 3.55), "Rf2 45k", 8, 'left')
    gnd(d, (FX, 2.7))
    wire(d, (FX, 4.4), (3.0, 4.4), (3.0, 5.38), (4.0, 5.38))

    # output capacitor with ESR
    CX = 17.0
    dot(d, (CX, 7.0))
    d.add(elm.Resistor().at((CX, 7.0)).to((CX, 5.5)))
    text(d, (CX + 0.5, 6.25), "Resr 0.1 to 2 ohm", 8, 'left')
    d.add(elm.Capacitor().at((CX, 5.5)).to((CX, 4.2)))
    text(d, (CX + 0.5, 4.85), "Cout 1u", 8, 'left')
    wire(d, (CX, 4.2), (CX, 3.4))
    gnd(d, (CX, 3.4))

    # load
    LX = 21.2
    dot(d, (LX, 7.0))
    d.add(elm.SourceI().at((LX, 4.0)).to((LX, 7.0)).reverse())
    text(d, (LX + 1.0, 5.5), "Iload", 9, "left")
    text(d, (LX + 1.0, 5.1), "0 to 10 mA", 8, "left")
    gnd(d, (LX, 4.0))

    text(d, (9.0, 13.5), "LDO: 1.5 V output from the bandgap reference", 12)
    text(d, (9.0, 13.0), "Vout = Vr * (1 + Rf1/Rf2) = 0.9 V * 1.667 = 1.5 V.  Pass device is 200 fingers of 5 um (1000 um total), L = 0.15 um.", 8)
    text(d, (9.0, 1.0), "amp1: NMOS low-Vth pair (W = 80 um), PMOS mirror load, tail current source.  The gate of the vr-side input transistor is the output, so vr is the '-' input here.", 7)
    d.save("ldo.svg", transparent=False)
    d.save("ldo.png", dpi=150, transparent=False)
