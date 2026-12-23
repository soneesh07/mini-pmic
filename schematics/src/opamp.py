import schemdraw
import schemdraw.elements as elm
from common import *

with schemdraw.Drawing(show=False) as d:
    d.config(fontsize=10)
    TOP = 10.0
    # supply rail
    wire(d, (-0.5, TOP), (13.0, TOP))
    text(d, (-1.3, TOP), "VDD", 11)

    # stage 1: PMOS mirror load (M3 diode on the left, M4 on the right)
    m3 = pmos(d, 0, TOP - 1.0, "M3", "W/L=20/0.5", gate='right')
    m4 = pmos(d, 3, TOP - 1.0, "M4", "W/L=20/0.5", gate='left')
    wire(d, (0, TOP), (0, TOP - 1.0))
    wire(d, (3, TOP), (3, TOP - 1.0))
    # M3 and M4 gates joined, tied to M3 drain (n1)
    wire(d, m3['gate'], m4['gate'])
    gmid = (1.5, m3['gate'][1])
    dot(d, gmid)
    wire(d, gmid, (1.5, 7.0), (0, 7.0))
    dot(d, (0, 7.0))
    text(d, (0.6, 6.75), "n1", 8)

    # input pair (low-Vth NMOS)
    m1 = nmos(d, 0, 6.0, "M1", "W/L=80/0.5 lvt", gate='left', lab=(-1.9, 4.65), lha='center')
    m2 = nmos(d, 3, 6.0, "M2", "W/L=80/0.5 lvt", gate='right', lab=(4.9, 4.65), lha='center')
    wire(d, m3['drain'], m1['drain'])
    wire(d, m4['drain'], m2['drain'])
    text(d, (-2.0, 5.25), "inn", 10, 'right')
    wire(d, m1['gate'], (-1.9, m1['gate'][1]))
    wire(d, m2['gate'], (4.8, m2['gate'][1]))
    text(d, (4.9, 5.25), "inp", 10, 'left')

    # tail current source M5
    wire(d, m1['source'], (0, 3.5), (3, 3.5), m2['source'])
    dot(d, (1.5, 3.5))
    m5 = nmos(d, 1.5, 3.5, "M5", "W/L=3/0.5 x4", gate='right')
    gnd(d, m5['source'])

    # o1 node: from M4/M2 drains to second stage gate and to Rz-Cc
    o1 = (3, 7.0)
    dot(d, o1)
    text(d, (3.45, 7.3), "o1", 8)
    wire(d, o1, (5.2, 7.0))
    dot(d, (5.2, 7.0))

    # stage 2: common-source PMOS M6 with NMOS current sink M7
    m6 = pmos(d, 8, TOP - 1.0, "M6", "W/L=200/0.5", gate='left')
    wire(d, (8, TOP), (8, TOP - 1.0))
    wire(d, (5.2, 7.0), (5.2, m6['gate'][1]), m6['gate'])
    m7 = nmos(d, 8, 6.5, "M7", "W/L=3/0.5 x20", gate='left')
    wire(d, m6['drain'], m7['drain'])
    gnd(d, m7['source'])
    out = (8, 7.0)
    dot(d, out)
    wire(d, out, (10.2, 7.0))
    d.add(elm.Dot(open=True).at((10.2, 7.0)))
    text(d, (10.6, 7.0), "out", 10, 'left')

    # Miller compensation: Rz in series with Cc from o1 to out
    d.add(elm.Resistor().at((5.2, 7.0)).to((6.5, 7.0)).label("Rz 3k", loc='top', fontsize=8))
    d.add(elm.Capacitor().at((6.5, 7.0)).to((7.7, 7.0)).label("Cc 1.5p", loc='top', fontsize=8))
    wire(d, (7.7, 7.0), out)

    # bias: M8 diode-connected mirror reference with Ib
    m8 = nmos(d, 11, 3.5, "M8", "W/L=3/0.5 x2", gate='left')
    gnd(d, m8['source'])
    bias_y = m5['gate'][1]
    wire(d, m5['gate'], (9.0, bias_y))
    wire(d, (6.4, bias_y), (6.4, m7['gate'][1]), m7['gate'])
    dot(d, (6.4, bias_y))
    wire(d, m8['drain'], (9.0, 3.5), (9.0, bias_y))
    dot(d, (9.0, bias_y))
    wire(d, (9.0, bias_y), m8['gate'])
    text(d, (7.4, bias_y - 0.3), "ib", 9)
    wire(d, m8['drain'], (12.6, 3.5))
    d.add(elm.SourceI().at((12.6, 3.5)).to((12.6, TOP)).reverse())
    text(d, (13.7, 6.75), "Ib = 8 uA", 9, 'left')

    text(d, (6.0, 11.0), "Two-stage Miller-compensated op-amp (v3)", 12)
    text(d, (6.0, 0.2), "NMOS bulk to GND, PMOS bulk to VDD.  M1, M2: sky130_fd_pr__nfet_01v8_lvt.  Others: nfet_01v8 / pfet_01v8.", 8)
    d.save("opamp.svg", transparent=False)
    d.save("opamp.png", dpi=150, transparent=False)
