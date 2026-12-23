import schemdraw
import schemdraw.elements as elm
from common import *

def pnp_diode(d, ex, ey, name, area):
    """PNP with emitter at (ex, ey), base and collector tied to ground (diode connected)."""
    q = elm.BjtPnp().theta(0).at((ex, ey)).anchor('emitter')
    d.add(q)
    a = q.absanchors
    base = (a['base'].x, a['base'].y)
    coll = (a['collector'].x, a['collector'].y)
    gy = coll[1] - 1.1
    wire(d, coll, (coll[0], gy))
    gnd(d, (coll[0], gy))
    tie = coll[1] - 0.5
    wire(d, base, (base[0], tie), (coll[0], tie))
    dot(d, (coll[0], tie))
    text(d, (ex + 1.3, ey - 0.6), name + "  (" + area + ")", 9, 'left')
    return (ex, ey)

with schemdraw.Drawing(show=False) as d:
    d.config(fontsize=10)
    BUS = 10.0
    XB, XA = 2.0, 10.0             # branch B (left) and branch A (right)
    YN = 6.5                       # height of the amplifier inputs and nodes a, b

    # op-amp, rotated so the inputs face down: left input is "-", right input is "+"
    AMPY = YN + 0.8
    amp = elm.Opamp().theta(90).at((6.0, AMPY))
    d.add(amp)
    text(d, (6.0, 5.4), "op-amp v3", 9, 'center')
    text(d, (6.0, 5.0), "(VDD and Ib not drawn)", 7, 'center')
    out = (6.0, AMPY + 2.17)

    # ref bus
    wire(d, out, (6.0, BUS))
    wire(d, (XB, BUS), (12.0, BUS))
    dot(d, (6.0, BUS))
    wire(d, (6.0, BUS), (6.0, 11.2))
    d.add(elm.Dot(open=True).at((6.0, 11.2)))
    text(d, (6.5, 11.2), "ref  (to LDO divider)", 10, 'left')

    # branch B: R2b, node b, R1, node e, Q2 (8x)
    d.add(elm.Resistor().at((XB, BUS)).to((XB, BUS - 2.0)))
    text(d, (XB - 0.5, BUS - 1.0), "R2b", 9, 'right'); text(d, (XB - 0.5, BUS - 1.45), "48.7k", 8, 'right')
    wire(d, (XB, BUS - 2.0), (XB, YN))
    dot(d, (XB, YN))
    text(d, (XB - 0.35, YN + 0.3), "b", 10, 'right')
    i1 = amp.absanchors['in1']
    wire(d, (XB, YN), (i1.x, YN), (i1.x, i1.y))
    d.add(elm.Resistor().at((XB, YN)).to((XB, YN - 2.0)))
    text(d, (XB - 0.5, YN - 1.0), "R1", 9, 'right'); text(d, (XB - 0.5, YN - 1.45), "5.5k", 8, 'right')
    dot(d, (XB, YN - 2.0))
    text(d, (XB + 0.3, YN - 2.0), "e", 9, 'left')
    pnp_diode(d, XB, YN - 2.0, "Q2", "8x")

    # branch A: R2a, node a, Q1 (1x)
    d.add(elm.Resistor().at((XA, BUS)).to((XA, BUS - 2.0)))
    text(d, (XA + 0.5, BUS - 1.0), "R2a", 9, 'left'); text(d, (XA + 0.5, BUS - 1.45), "48.7k", 8, 'left')
    wire(d, (XA, BUS - 2.0), (XA, YN))
    dot(d, (XA, YN))
    text(d, (XA - 0.35, YN + 0.3), "a", 10, 'left')
    i2 = amp.absanchors['in2']
    wire(d, (XA, YN), (i2.x, YN), (i2.x, i2.y))
    pnp_diode(d, XA, YN, "Q1", "1x")

    # load capacitor on ref
    wire(d, (8.0, BUS), (8.0, 9.2))
    dot(d, (8.0, BUS))
    d.add(elm.Capacitor().at((8.0, 9.2)).to((8.0, 8.4)))
    gnd(d, (8.0, 8.4))
    text(d, (8.4, 8.8), "CL 5p", 8, 'left')

    # startup circuit: inverter senses ref, XS3 injects current into node a while ref is low
    RAIL = 13.5
    wire(d, (12.5, RAIL), (17.0, RAIL))
    text(d, (12.2, RAIL), "VDD", 10, 'right')
    xs1 = pmos(d, 13.5, 12.5, "XS1", "W/L=5/0.5", gate='left', lab=(14.7, 11.9), lha='left')
    wire(d, (13.5, RAIL), (13.5, 12.5))
    xs2 = nmos(d, 13.5, 10.0, "XS2", "W/L=1/4", gate='left', lab=(14.7, 9.4), lha='left')
    gnd(d, xs2['source'])
    det = (13.5, 10.5)
    wire(d, xs1['drain'], xs2['drain'])
    dot(d, det)
    text(d, (13.2, 10.8), "det", 9, 'right')
    # both inverter gates tied to ref
    gx = xs1['gate'][0]
    wire(d, xs1['gate'], (gx, xs2['gate'][1]))
    wire(d, (gx, BUS), (12.0, BUS))
    dot(d, (gx, BUS))
    xs3 = nmos(d, 16.0, 11.25, "XS3", "W/L=1/4", gate='left', lab=(17.2, 10.65), lha='left')
    wire(d, (16.0, RAIL), xs3['drain'])
    wire(d, det, (det[0] + 1.0, det[1]))
    wire(d, (14.5, 10.5), xs3['gate'])
    wire(d, xs3['source'], (16.0, YN), (XA, YN))

    text(d, (8.5, 14.6), "Bandgap reference with startup circuit", 12)
    text(d, (8.5, 14.1), "Vref = Vbe(Q1) + (R2/R1) * Vt ln(8).  R2 = R2a = R2b.  Op-amp inputs: b to '-', a to '+'.", 8)
    text(d, (8.5, 0.6), "PNP: sky130_fd_pr__pnp_05v5_W3p40L3p40 (base and collector grounded).  Q2 is eight devices in parallel.", 8)
    d.save("bandgap.svg", transparent=False)
    d.save("bandgap.png", dpi=150, transparent=False)
