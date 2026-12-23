import schemdraw
import schemdraw.elements as elm
from common import *

with schemdraw.Drawing(show=False) as d:
    d.config(fontsize=10)
    TOP = 10.0
    wire(d, (-0.5, TOP), (11.8, TOP))
    text(d, (-1.3, TOP), "VDD", 11)

    m3 = pmos(d, 0, TOP - 1.0, "M3", "W/L=20/0.5", gate='right')
    m4 = pmos(d, 3, TOP - 1.0, "M4", "W/L=20/0.5", gate='left')
    wire(d, (0, TOP), (0, TOP - 1.0))
    wire(d, (3, TOP), (3, TOP - 1.0))
    wire(d, m3['gate'], m4['gate'])
    gmid = (1.5, m3['gate'][1])
    dot(d, gmid)
    wire(d, gmid, (1.5, 7.0), (0, 7.0))
    dot(d, (0, 7.0))
    text(d, (0.6, 6.75), "n1", 8)

    m1 = nmos(d, 0, 6.0, "M1", "W/L=80/0.5 lvt", gate='left', lab=(-1.9, 4.65))
    m2 = nmos(d, 3, 6.0, "M2", "W/L=80/0.5 lvt", gate='right', lab=(4.9, 4.65))
    wire(d, m3['drain'], m1['drain'])
    wire(d, m4['drain'], m2['drain'])
    wire(d, m1['gate'], (-1.9, m1['gate'][1]))
    text(d, (-1.9, 5.75), "inn (fb)", 10, 'center')
    wire(d, m2['gate'], (4.8, m2['gate'][1]))
    text(d, (4.9, 5.25), "inp  (vr)", 10, 'left')

    # output is the drain of M2 / M4
    out = (3, 7.0)
    dot(d, out)
    wire(d, out, (5.2, 7.0))
    d.add(elm.Dot(open=True).at((5.2, 7.0)))
    text(d, (5.6, 7.0), "out  (to pass gate)", 10, 'left')

    wire(d, m1['source'], (0, 3.5), (3, 3.5), m2['source'])
    dot(d, (1.5, 3.5))
    m5 = nmos(d, 1.5, 3.5, "M5", "W/L=3/0.5 x4", gate='right')
    gnd(d, m5['source'])

    m8 = nmos(d, 10.0, 3.5, "M8", "W/L=3/0.5 x2", gate='left')
    gnd(d, m8['source'])
    by = m5['gate'][1]
    wire(d, m5['gate'], (7.8, by))
    wire(d, m8['drain'], (7.8, 3.5), (7.8, by))
    dot(d, (7.8, by))
    wire(d, (7.8, by), m8['gate'])
    text(d, (5.5, by - 0.3), "ib2", 9)
    wire(d, m8['drain'], (11.5, 3.5))
    d.add(elm.SourceI().at((11.5, 3.5)).to((11.5, TOP)).reverse())
    text(d, (12.4, 6.75), "Ib2 = 8 uA", 9, 'left')

    text(d, (4.0, 11.0), "LDO error amplifier (amp1): single stage, NMOS low-Vth input pair", 12)
    text(d, (4.0, 0.2), "Output = drain of M2.  vr rising pulls out down, which turns the PMOS pass device on harder.  M1, M2: nfet_01v8_lvt.", 8)
    d.save("amp1.svg", transparent=False)
    d.save("amp1.png", dpi=150, transparent=False)
