import schemdraw
import schemdraw.elements as elm

def wire(d, *pts):
    for a, b in zip(pts[:-1], pts[1:]):
        d.add(elm.Line().at(a).to(b))

def dot(d, p):
    d.add(elm.Dot().at(p))

def text(d, p, s, size=9, ha='center', va='center', color='black'):
    d.add(elm.Label().at(p).label(s, fontsize=size, halign=ha, valign=va, color=color))

def nmos(d, x, y, name, size, gate='right', lab=None, lha='center'):
    """drain at (x, y); source 1.5 below. gate side 'right' or 'left'."""
    e = elm.NFet().theta(0).at((x, y)).anchor('drain')
    if gate == 'left':
        e = e.reverse()
    d.add(e)
    side = 1 if gate == 'left' else -1      # label on the side opposite the gate
    lx, ly = lab if lab else (x + side * 0.9, y - 0.55)
    text(d, (lx, ly), name, 10, lha)
    text(d, (lx, ly - 0.45), size, 8, lha)
    return dict(drain=(x, y), source=(x, y - 1.5),
                gate=(x + (-1.37 if gate == 'left' else 1.37), y - 0.75))

def pmos(d, x, y, name, size, gate='right', lab=None, lha='center'):
    """source at (x, y); drain 1.5 below."""
    e = elm.PFet().theta(0).at((x, y)).anchor('source')
    if gate == 'left':
        e = e.reverse()
    d.add(e)
    side = 1 if gate == 'left' else -1
    lx, ly = lab if lab else (x + side * 0.9, y - 0.55)
    text(d, (lx, ly), name, 10, lha)
    text(d, (lx, ly - 0.45), size, 8, lha)
    return dict(source=(x, y), drain=(x, y - 1.5),
                gate=(x + (-1.37 if gate == 'left' else 1.37), y - 0.75))

def gnd(d, p):
    d.add(elm.Ground().at(p))

def vdd_label(d, p, s="VDD"):
    d.add(elm.Vdd().at(p).label(s))
