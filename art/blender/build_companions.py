"""The four everyday companions, sculpted with the same kit as the chase pets.

    python art/blender/build_companions.py OUT_DIR [--render] [--only gull]

These are the pets most players hatch first, so they get real anatomy: layered feathers,
fur, jointed legs and soft eyes. Everything is authored here. Nose along +Y, units are studs.
"""
import math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_pets as B
from build_pets import Pet, V, catmull, wave, bump, span, ease


def down(i, j, n, s, a): return 1+(.022 if (i+j) % 2 else -.012)
def moss(i, j, n, s, a): return 1+(.055 if (i*3+j) % 3 == 0 else 0)+.02*math.sin(a*5+s*13)


for key, ring in (("Down", (1.8, 1.5)), ("Pale", (1.6, 1.4))):
    B.DETAIL[key], B.RELIEF[key] = ring, down
B.DETAIL["Moss"], B.RELIEF["Moss"] = (1.9, 1.5), moss


def eyes(p, x, y, z, r, bone, out=(.55, .6, .1)):
    for sg in (-1, 1):
        c = V((sg*x, y, z))
        p.gem("Eye", c, r, bone, 12, 8, (.62, 1, 1.08), True)
        d = V((sg*out[0], out[1], out[2])).normalized()
        p.gem("Glint", c+d*r*.62+V((0, .0, r*.42)), r*.27, bone, 8, 5, (1, 1, 1), True)


def feathers(p, mat, start, end, count, length, width, bone, sweep, flat, rise=0):
    """A row of overlapping feathers from start to end."""
    for i in range(count):
        s = i/max(1, count-1)
        a = V(start).lerp(V(end), s)
        d = V(sweep).normalized()
        p.blade(mat, a, a+d*length*(1-.25*abs(s-.45))+V((0, 0, rise*s)), width, .035, flat, bone, .55)


def legs(p, x, y, top, mat, webbed=True):
    names = []
    for sg in (-1, 1):
        tag = "LR"[sg > 0]
        thigh = p.bone("Leg"+tag, (sg*x, y, top), (sg*x, y-.05, top*.45), "Body")
        foot = p.bone("Foot"+tag, (sg*x, y-.05, .14), (sg*x, y+.5, .08), thigh)
        p.loft("Down", [(sg*x, y, top+.18), (sg*x, y-.02, top*.75), (sg*x, y-.04, top*.5)], [(.3, .34), (.22, .25), (.09, .1)], thigh, 10, up=(0, 1, 0))
        p.loft(mat, [(sg*x, y-.04, top*.58), (sg*x, y-.08, top*.34), (sg*x, y-.05, .1)], [(.075, .085), (.06, .07), (.085, .09)], thigh, 8, up=(0, 1, 0), smooth=False)
        toes = [V((sg*x+dx, y+dy, .05)) for dx, dy in ((-.3, .42), (0, .58), (.3, .42))]
        for t in toes: p.loft(mat, [(sg*x, y-.05, .1), V((sg*x, y, .09)).lerp(t, .6), t], [(.075, .06), (.06, .05), (.03, .03)], foot, 6, smooth=False)
        p.blade(mat, (sg*x, y-.02, .1), (sg*x, y-.3, .05), .05, .04, (1, 0, 0), foot)
        if webbed:
            for a, b in zip(toes, toes[1:]):
                h = V((sg*x, y-.02, .08))
                v = [h, a, a.lerp(b, .5)-V((0, .09, 0)), b]
                p.add(mat, v+[q-V((0, 0, .03)) for q in v], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], foot, False)
        names.append((thigh, foot))
    return names


def waddle(put, limbs, t, power=1):
    put("Body", rot=(0, 5*power*wave(t), 0), loc=(0, 0, .07*power*abs(wave(t))))
    for k, (thigh, foot) in enumerate(limbs):
        s = wave(t, 1, .5*k)
        put(thigh, rot=(26*power*s, 0, 0)); put(foot, rot=(-20*power*s+16*power*max(0, wave(t, 1, .5*k+.25)), 0, 0))


def arrive(t, put, extra):
    """Shared hatch: tucked small, a spring up, a look around."""
    up = span(t, .25, .5)
    put("Root", loc=(0, 0, .5*bump(t, .3, .45, .6)), scale=max(.05, .25+.75*up+.12*bump(t, .42, .5, .62)))
    extra(t, up)


# --------------------------------------------------------------------------
def comet():
    """A wild drake in storm blue, with a comet burning off its tail."""
    p = Pet("CometDuck", {
        "Down": ("4E8FD8", 0, .7, 0, 1), "Pale": ("CFE4F6", 0, .75, 0, 1), "Quill": ("24508F", 0, .6, 0, 1), "Night": ("1D3566", .1, .45, 0, 1),
        "Beak": ("F2A33A", 0, .4, 0, 1), "Eye": ("0B1220", 0, .1, 0, 1), "Glint": ("FFFFFF", 0, .2, 0, 1),
        "Star": ("6FC6FF", 0, .3, 5, 1), "Core": ("FFF6DA", 0, .3, 8, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    p.bone("Body", (0, -.9, 1.45), (0, .7, 1.6), "Root")
    p.bone("Neck", (0, .75, 1.95), (0, 1.05, 2.75), "Body")
    p.bone("Head", (0, 1.05, 2.8), (0, 1.75, 2.95), "Neck")
    p.bone("Beak", (0, 1.62, 2.78), (0, 2.25, 2.7), "Head")
    p.loft("Down", catmull([(0, -1.75, 1.86), (0, -1.2, 1.62), (0, -.4, 1.45), (0, .45, 1.5), (0, 1.02, 1.78), (0, 1.22, 2.05)], 16),
           [(.12, .1), (.3, .24), (.48, .38), (.64, .52), (.77, .64), (.86, .72), (.91, .78), (.93, .81), (.93, .83), (.9, .83), (.85, .8), (.78, .75), (.68, .67), (.55, .55), (.38, .4), (.14, .16)], "Body", 16)
    p.loft("Pale", catmull([(0, -.8, 1.2), (0, .1, 1.08), (0, .8, 1.3), (0, 1.16, 1.75)], 10),
           [(.2, .12), (.46, .28), (.62, .38), (.7, .44), (.73, .47), (.72, .47), (.66, .44), (.56, .38), (.4, .28), (.14, .1)], "Body", 14)
    p.loft("Night", catmull([(0, .72, 1.85), (0, .98, 2.25), (0, 1.02, 2.62), (0, 1.06, 2.9)], 9), [(.5, .48), (.46, .44), (.42, .4), (.39, .37), (.37, .36), (.37, .37), (.39, .4), (.4, .42), (.36, .38)], ["Body", "Neck", "Head"], 14)
    p.loft("Pale", [(0, .83, 2.12), (0, .92, 2.2), (0, .97, 2.28)], [(.47, .46), (.49, .47), (.44, .43)], "Neck", 14)       # collar
    p.gem("Night", (0, 1.16, 2.98), .52, "Head", 20, 13, (.86, 1.04, .9), True)
    for sg in (-1, 1): p.gem("Pale", (sg*.25, 1.42, 2.8), .24, "Head", 12, 8, (.75, 1, .8), True)
    for k in range(5): p.blade("Star" if k == 2 else "Quill", (0, .98-.1*k, 3.36-.05*k), (0, .38-.12*k, 3.5-.12*k), .06, .05, (0, 0, 1), "Head", .4)
    p.loft("Beak", [(0, 1.56, 2.92), (0, 1.8, 2.87), (0, 2.08, 2.77), (0, 2.3, 2.75)], [(.2, .16), (.22, .1), (.26, .065), (.13, .04)], "Head", 12, smooth=False)
    p.loft("Beak", [(0, 1.55, 2.76), (0, 1.82, 2.74), (0, 2.18, 2.68)], [(.16, .07), (.18, .045), (.11, .03)], "Beak", 12, smooth=False)
    eyes(p, .385, 1.38, 3.08, .115, "Head")
    for sg in (-1, 1):
        w = p.bone("Wing"+"LR"[sg > 0], (sg*.72, .55, 1.85), (sg*.95, -.8, 1.6), "Body")
        p.loft("Down", catmull([(sg*.7, .75, 1.75), (sg*.88, .3, 1.75), (sg*.92, -.35, 1.68), (sg*.75, -1.0, 1.65)], 9), [(.08, .2), (.14, .38), (.17, .47), (.18, .5), (.17, .48), (.15, .42), (.12, .33), (.09, .22), (.04, .08)], w, 12)
        feathers(p, "Quill", (sg*1.06, -.1, 1.36), (sg*.99, -.62, 2.0), 7, 1.1, .17, w, (-sg*.2, -1, .12), (0, 0, 1))
        feathers(p, "Pale", (sg*1.1, .22, 1.42), (sg*1.06, -.12, 2.02), 6, .6, .13, w, (-sg*.03, -1, .02), (0, 0, 1))
        feathers(p, "Down", (sg*1.08, .52, 1.5), (sg*1.03, .3, 2.05), 5, .55, .15, w, (sg*.07, -1, 0), (0, 0, 1))
        p.blade("Star", (sg*1.15, -.32, 1.6), (sg*1.05, -1.0, 1.7), .07, .05, (0, 0, 1), w, .4)
    tail = p.bone("Tail", (0, -1.35, 1.8), (0, -2.6, 2.3), "Body")
    for k in range(-3, 4): p.blade("Quill", (k*.09, -1.35, 1.8), (k*.24, -2.15, 2.1-.05*abs(k)), .13, .04, (1, 0, .1), tail, .6)
    for k, (dx, dz, l) in enumerate(((0, .28, 1.5), (-.3, .1, 1.15), (.3, .1, 1.15), (-.14, .46, .95), (.14, .46, .95))):
        p.blade("Star", (dx*.4, -1.7, 1.95+dz*.4), (dx*1.7, -1.7-l, 2.05+dz*1.5), .13, .09, (1, 0, 0), tail, .25)
    p.gem("Core", (0, -1.85, 2.06), .2, tail, 10, 7, (1, 1.4, 1), True)
    limbs = legs(p, .36, -.05, .9, "Beak")
    p.build()

    def idle(t, put):
        put("Body", rot=(1.5*wave(t, 2), 0, 0))
        put("Neck", rot=(-3*wave(t, 1), 0, 10*bump(t, .1, .2, .4)-12*bump(t, .5, .6, .8)))
        put("Head", rot=(0, 0, 14*bump(t, .1, .2, .4)-16*bump(t, .5, .6, .8)))
        put("Tail", rot=(3*wave(t, 2), 0, 9*wave(t, 4)*bump(t, .82, .9, 1)))
        for s, g in (("L", 1), ("R", -1)): put("Wing"+s, rot=(0, g*(2+8*bump(t, .84, .9, .97)), 0))

    def move(t, put):
        waddle(put, limbs, t)
        put("Neck", rot=(-7*wave(t, 2), 0, 0)); put("Head", rot=(7*wave(t, 2), 0, 0)); put("Tail", rot=(0, 0, 10*wave(t, 1)))

    def hatch(t, put):
        def more(t, up):
            flap = bump(t, .4, .5, .85)
            for s, g in (("L", 1), ("R", -1)): put("Wing"+s, rot=(0, g*flap*(50+26*wave(t, 9)), 0))
            put("Neck", rot=(24*(1-up)-10*bump(t, .5, .6, .8), 0, 0)); put("Beak", rot=(-22*bump(t, .58, .64, .78), 0, 0))
        arrive(t, put, more)

    def skill(t, put):
        back, go = bump(t, 0, .28, .42), bump(t, .34, .5, .85)
        put("Body", rot=(9*back-14*go, 0, 0), loc=(0, 0, .5*go))
        put("Neck", rot=(16*back-26*go, 0, 0)); put("Beak", rot=(-24*go, 0, 0)); put("Tail", rot=(-20*go, 0, 0), scale=1+.7*go)
        for s, g in (("L", 1), ("R", -1)): put("Wing"+s, rot=(0, g*(20*back+go*(62+20*wave(t, 7))), 0))
    p.clip("Idle", 4, idle); p.clip("Move", .7, move, step=1)
    p.clip("Hatch", 2.6, hatch, {"Lands": .5}); p.clip("Skill", 1.6, skill, {"Impact": .5, "Recovery": .85})
    return p


def gull():
    """A slim night gull on long wings, hovering, with a crescent moon at its breast."""
    p = Pet("MoonGull", {
        "Pale": ("F3F4FA", 0, .7, 0, 1), "Down": ("B9BCDD", 0, .7, 0, 1), "Quill": ("8186B8", 0, .6, 0, 1), "Night": ("2B2F57", 0, .5, 0, 1),
        "Beak": ("F0B24A", 0, .4, 0, 1), "Eye": ("0B1220", 0, .1, 0, 1), "Glint": ("FFFFFF", 0, .2, 0, 1), "Star": ("C9B8FF", 0, .3, 5, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    p.bone("Body", (0, -.9, 2.2), (0, .7, 2.25), "Root")
    p.bone("Neck", (0, .75, 2.4), (0, 1.25, 2.75), "Body")
    p.bone("Head", (0, 1.25, 2.78), (0, 1.8, 2.8), "Neck")
    p.bone("Beak", (0, 1.72, 2.68), (0, 2.3, 2.6), "Head")
    p.loft("Pale", catmull([(0, -1.6, 2.3), (0, -.8, 2.18), (0, .1, 2.12), (0, .75, 2.25), (0, 1.12, 2.56), (0, 1.35, 2.78)], 17),
           [(.1, .08), (.22, .18), (.34, .28), (.45, .39), (.54, .48), (.6, .55), (.63, .6), (.64, .62), (.63, .61), (.59, .58), (.53, .52), (.46, .46), (.41, .41), (.38, .38), (.37, .37), (.36, .36), (.3, .3)],
           ["Body", "Body", "Neck"], 16)
    p.loft("Down", catmull([(0, -1.5, 2.42), (0, -.6, 2.6), (0, .2, 2.62), (0, .72, 2.6)], 9), [(.12, .05), (.26, .1), (.38, .14), (.46, .17), (.5, .18), (.5, .18), (.45, .16), (.35, .12), (.12, .05)], "Body", 12)
    p.gem("Pale", (0, 1.42, 2.88), .43, "Head", 20, 13, (.86, 1.08, .9), True)
    p.loft("Beak", [(0, 1.76, 2.86), (0, 2.05, 2.84), (0, 2.34, 2.78), (0, 2.46, 2.64)], [(.13, .12), (.1, .1), (.075, .085), (.02, .03)], "Head", 10, smooth=False)
    p.loft("Beak", [(0, 1.76, 2.72), (0, 2.05, 2.7), (0, 2.32, 2.68)], [(.1, .05), (.075, .045), (.03, .025)], "Beak", 10, smooth=False)
    eyes(p, .325, 1.62, 2.97, .092, "Head")
    for sg in (-1, 1): p.blade("Night", (sg*.35, 1.56, 2.95), (sg*.36, 1.08, 2.96), .055, .03, (0, 0, 1), "Head", .4)     # soft mark behind the eye
    p.ring("Star", (0, .98, 2.02), .22, .05, "Body", (0, .86, -.5), 18, -.4, math.pi+.8, 6)                                  # crescent
    p.gem("Star", (0, .02, 2.83), .1, "Body", 8, 5, (1, 1.6, .6))
    for sg in (-1, 1):
        tag = "LR"[sg > 0]
        a, b, c = V((sg*.42, .42, 2.5)), V((sg*1.55, .72, 2.86)), V((sg*3.0, .05, 2.78))
        inner = p.bone("Wing"+tag, a, b, "Body"); outer = p.bone("Tip"+tag, b, c, inner)
        p.loft("Down", catmull([a, a.lerp(b, .5)+V((0, .08, .04)), b], 7), [(.3, .13), (.32, .13), (.3, .12), (.26, .1), (.22, .09), (.18, .08), (.15, .07)], inner, 10, up=(0, 0, 1))
        p.loft("Down", catmull([b-V((sg*.08, 0, 0)), b.lerp(c, .5)+V((0, .1, 0)), c], 7), [(.16, .07), (.15, .06), (.13, .05), (.1, .045), (.08, .04), (.05, .03), (.02, .02)], outer, 10, up=(0, 0, 1))
        for i in range(8):      # secondaries, then long dark-tipped primaries
            s = i/7
            q = a.lerp(b, s)+V((0, -.12, -.02))
            p.blade("Pale" if i % 2 else "Down", q, q+V((sg*.12*s, -1.0+.1*s, -.1)), .15, .025, (1, 0, 0), inner, .6)
            p.blade("Quill", q+V((0, .02, .06)), q+V((sg*.1*s, -.6, .02)), .12, .025, (1, 0, 0), inner, .55)
        for i in range(8):
            s = i/7
            q = b.lerp(c, s*.96)+V((0, -.05, -.01))
            tip = q+V((sg*(.16+.75*s), -.98+.42*s, -.08))
            p.blade("Quill", q, tip, .125-.03*s, .025, (1, .3*sg, 0), outer, .6)
            if i > 3: p.blade("Night", q.lerp(tip, .55)+V((0, 0, .015)), tip+(tip-q)*.06, .095-.02*s, .025, (1, .3*sg, 0), outer, .5)
    tail = p.bone("Tail", (0, -1.4, 2.32), (0, -2.3, 2.35), "Body")
    for k in range(-3, 4): p.blade("Pale" if k % 2 else "Down", (k*.07, -1.3, 2.32), (k*.24, -2.3+.06*abs(k), 2.36), .14, .03, (1, 0, 0), tail, .65)
    for sg in (-1, 1):
        f = p.bone("Leg"+"LR"[sg > 0], (sg*.2, -.35, 1.75), (sg*.2, -1.0, 1.62), "Body")
        p.loft("Beak", [(sg*.2, -.3, 1.72), (sg*.2, -.75, 1.62), (sg*.2, -1.02, 1.66)], [.05, .04, .05], f, 6, smooth=False)
        for k in (-1, 0, 1): p.blade("Beak", (sg*.2, -.98, 1.66), (sg*.2+.1*k, -1.32, 1.7), .05, .025, (1, 0, 0), f)
    p.build()

    def fly(put, t, beats, amp, lift):
        f = wave(t, beats)
        put("Body", loc=(0, 0, -.12*lift*wave(t, beats, -.06)), rot=(2*wave(t, beats, .2), 0, 0))
        for s, g in (("L", 1), ("R", -1)):
            put("Wing"+s, rot=(0, g*(amp*f+4), 0)); put("Tip"+s, rot=(0, g*amp*.9*wave(t, beats, -.14), 0))
        put("Neck", rot=(-2*wave(t, beats, .2), 0, 0)); put("Tail", rot=(5*wave(t, beats, -.2), 0, 0))

    def idle(t, put):
        fly(put, t, 4, 17, 1)
        put("Head", rot=(0, 0, 16*bump(t, .15, .25, .45)-16*bump(t, .55, .65, .85)))

    def move(t, put): fly(put, t, 1, 30, 1.2); put("Head", rot=(4, 0, 0))

    def hatch(t, put):
        def more(t, up):
            for s, g in (("L", 1), ("R", -1)):
                open_ = span(t, .42, .6)
                put("Wing"+s, rot=(0, g*(-58*(1-open_)+18*open_*wave(t, 7)), 0)); put("Tip"+s, rot=(0, g*(-40*(1-open_)), 0))
            put("Beak", rot=(-26*bump(t, .62, .68, .8), 0, 0)); put("Head", rot=(-14*bump(t, .58, .68, .85), 0, 0))
        arrive(t, put, more)

    def skill(t, put):
        rise, dive = bump(t, 0, .3, .46), bump(t, .4, .54, .9)
        put("Body", loc=(0, 0, .7*rise-.5*dive), rot=(16*rise-30*dive, 0, 0))
        for s, g in (("L", 1), ("R", -1)): put("Wing"+s, rot=(0, g*(38*rise-34*dive), 0)); put("Tip"+s, rot=(0, g*(26*rise-30*dive), 0))
        put("Beak", rot=(-24*dive, 0, 0)); put("Tail", rot=(12*dive, 0, 0))
    p.clip("Idle", 3.2, idle); p.clip("Move", .7, move, step=1)
    p.clip("Hatch", 2.6, hatch, {"Lands": .5}); p.clip("Skill", 1.6, skill, {"Impact": .54, "Recovery": .9})
    return p


def sproutling():
    """A mossy fox cub with leaves for ears and a fern for a tail."""
    p = Pet("Sproutling", {
        "Moss": ("6FAE5E", 0, .9, 0, 1), "Pale": ("E9E6C2", 0, .85, 0, 1), "Leaf": ("3F8F4C", 0, .6, 0, 1), "Fresh": ("A6D96A", 0, .6, 0, 1),
        "Bark": ("6B4B35", 0, .8, 0, 1), "Eye": ("1A120C", 0, .1, 0, 1), "Nose": ("1A120C", 0, .1, 0, 1), "Glint": ("FFFFFF", 0, .2, 0, 1), "Petal": ("FFD0DC", 0, .6, 0, 1), "Core": ("FFE58A", 0, .4, 3, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    p.bone("Body", (0, -.9, 1.35), (0, .5, 1.4), "Root")
    p.bone("Neck", (0, .55, 1.6), (0, .95, 2.05), "Body")
    p.bone("Head", (0, .95, 2.1), (0, 1.7, 2.2), "Neck")
    p.bone("Jaw", (0, 1.4, 2.0), (0, 1.85, 1.95), "Head")
    p.loft("Moss", catmull([(0, -1.25, 1.42), (0, -.8, 1.36), (0, -.1, 1.38), (0, .5, 1.48), (0, .88, 1.8), (0, 1.0, 2.1)], 15),
           [(.14, .15), (.36, .38), (.46, .48), (.5, .52), (.5, .51), (.49, .5), (.49, .5), (.5, .53), (.52, .56), (.52, .57), (.49, .54), (.44, .48), (.4, .43), (.38, .4), (.32, .34)], ["Body", "Body", "Neck"], 14)
    p.loft("Pale", catmull([(0, .35, 1.12), (0, .75, 1.35), (0, 1.02, 1.72)], 8), [(.14, .1), (.28, .2), (.36, .26), (.39, .28), (.39, .28), (.36, .25), (.3, .2), (.12, .08)], ["Body", "Neck"], 12)
    p.gem("Moss", (0, 1.15, 2.32), .6, "Head", 20, 13, (1.02, .92, .84), True)
    for sg in (-1, 1): p.gem("Pale", (sg*.3, 1.42, 2.12), .3, "Head", 14, 9, (.9, .95, .72), True)
    p.loft("Moss", [(0, 1.45, 2.27), (0, 1.75, 2.2), (0, 1.98, 2.16)], [(.3, .22), (.2, .15), (.09, .07)], "Head", 12)
    p.loft("Pale", [(0, 1.42, 2.04), (0, 1.72, 2.03), (0, 1.93, 2.06)], [(.24, .09), (.17, .07), (.07, .04)], "Jaw", 12)
    p.gem("Nose", (0, 2.02, 2.21), .075, "Head", 10, 7, (1.2, .8, .85), True)
    eyes(p, .37, 1.55, 2.44, .125, "Head", (.4, .8, .1))
    for sg in (-1, 1):
        ear = p.bone("Ear"+"LR"[sg > 0], (sg*.34, 1.05, 2.72), (sg*.75, .85, 3.7), "Head")
        p.blade("Leaf", (sg*.32, 1.05, 2.7), (sg*.85, .82, 3.85), .3, .07, (.9, .5*sg, -.3*sg), ear, .42)
        p.blade("Fresh", (sg*.35, 1.12, 2.8), (sg*.78, .93, 3.6), .15, .075, (.9, .5*sg, -.3*sg), ear, .42)
        for k in range(3): p.blade("Moss", (sg*(.5+.04*k), 1.15-.13*k, 2.2-.06*k), (sg*(.78+.02*k), .9-.2*k, 2.05-.1*k), .1, .05, (0, 0, 1), "Head", .4)
    for k in range(6):          # leaf mane down the back
        y = .62-.3*k
        p.blade("Fresh" if k % 2 else "Leaf", (0, y, 2.0-.05*k-(.0 if k else -.08)), (0, y-.5, 2.28-.07*k), .13, .04, (1, 0, 0), "Neck" if k == 0 else "Body", .45)
        for sg in (-1, 1): p.blade("Leaf", (sg*.22, y, 1.88-.03*k), (sg*.5, y-.42, 2.0-.05*k), .1, .035, (.6, .5*sg, .4), "Neck" if k == 0 else "Body", .45)
    c = V((.42, .92, 2.86))      # one blossom by the ear
    for k in range(5):
        a = math.tau*k/5
        p.blade("Petal", c, c+V((.2*math.cos(a), .12, .2*math.sin(a))), .085, .03, (-math.sin(a), 0, math.cos(a)), "Head", .6)
    p.gem("Core", c+V((0, .1, 0)), .065, "Head", 8, 5)
    limbs = []
    for front in (True, False):
        for sg in (-1, 1):
            tag, x, y = ("F" if front else "B")+"LR"[sg > 0], sg*.31, .42 if front else -.72
            up_ = p.bone(tag+"1", (x, y, 1.15), (x, y-.03, .5), "Body"); lo = p.bone(tag+"2", (x, y-.03, .5), (x, y+.05, .06), up_)
            p.loft("Moss", [(x, y, 1.4), (x, y-(.0 if front else .06), 1.0), (x, y-.04, .5)], [(.2, .24), (.21, .25 if front else .31), (.13, .14)], up_, 11, up=(0, 1, 0))
            p.loft("Bark", [(x, y-.04, .56), (x, y-.01, .28), (x, y+.03, .1)], [(.125, .135), (.11, .12), (.14, .16)], lo, 10, up=(0, 1, 0))
            for k in (-1, 0, 1): p.gem("Bark", (x+.085*k, y+.17, .085), .08, lo, 8, 6, (.8, 1.2, .8), True)
            limbs.append((up_, lo, front, sg))
    pts, chain, prev = catmull([(0, -1.2, 1.5), (0, -1.7, 1.65), (0, -2.15, 2.15), (0, -2.2, 2.85), (0, -1.85, 3.3)], 13), [], "Body"
    for i in range(3): prev = p.bone(f"Tail{i+1}", pts[i*4], pts[i*4+4], prev); chain.append(prev)
    p.loft("Bark", pts, [.1, .1, .095, .09, .085, .08, .07, .065, .055, .045, .04, .03, .015], chain, 8, up=(1, 0, 0))
    for i in range(1, 13):
        t = (pts[min(i+1, 12)]-pts[i-1]).normalized()
        for sg in (-1, 1):
            l = .72*math.sin(math.pi*(.18+.72*i/13))
            p.blade("Fresh" if i > 8 else "Leaf", pts[i], pts[i]+V((sg*l, 0, 0))+t*l*.55, .1, .03, t, chain[min(2, i//4)], .45)
    p.blade("Fresh", pts[11], pts[12]+(pts[12]-pts[11])*2.2, .12, .04, (1, 0, 0), chain[2], .4)
    p.build()

    def wag(put, t, cyc, amp):
        for i, b in enumerate(chain): put(b, rot=(3*wave(t, cyc, -.1*i), 0, amp*wave(t, cyc, -.12*i)))

    def idle(t, put):
        wag(put, t, 3, 11)
        put("Body", rot=(1.2*wave(t, 2), 0, 0)); tilt = bump(t, .45, .55, .8)
        put("Head", rot=(0, 18*tilt, 8*bump(t, .1, .2, .35)))
        put("EarL", rot=(0, 0, 13*bump(t, .28, .32, .38))); put("EarR", rot=(-10*bump(t, .85, .89, .95), 0, 0)); put("Jaw", rot=(-9*tilt, 0, 0))

    def move(t, put):
        wag(put, t, 1, 14)
        put("Body", loc=(0, 0, .1*abs(wave(t))), rot=(3*wave(t, 2), 0, 0)); put("Neck", rot=(-3*wave(t, 2, .2), 0, 0)); put("Jaw", rot=(-10, 0, 0))
        for a, b, front, sg in limbs:
            ph = 0 if front == (sg > 0) else .5
            put(a, rot=(30*wave(t, 1, ph), 0, 0)); put(b, rot=(-26*max(0, wave(t, 1, ph+.25)), 0, 0))
        for e in ("EarL", "EarR"): put(e, rot=(-12+6*wave(t, 2), 0, 0))

    def hatch(t, put):
        def more(t, up):
            wag(put, t, 6, 16*up)
            put("Neck", rot=(-26*(1-up), 0, 0)); shake = bump(t, .56, .64, .8)
            put("Head", rot=(0, 20*shake*wave(t, 9), 0)); put("Jaw", rot=(-16*bump(t, .78, .86, .98), 0, 0))
        arrive(t, put, more)

    def skill(t, put):
        low, spring = bump(t, 0, .28, .42), bump(t, .36, .5, .82)
        wag(put, t, 4, 12)
        put("Body", loc=(0, 0, -.3*low+.75*spring), rot=(-9*low+15*spring, 0, 0)); put("Jaw", rot=(-26*spring, 0, 0)); put("Head", rot=(12*spring, 0, 0))
        for a, b, front, sg in limbs: put(a, rot=((38 if front else -34)*spring+(18 if front else -14)*low, 0, 0)); put(b, rot=(-30*low, 0, 0))
    p.clip("Idle", 4, idle); p.clip("Move", .55, move, step=1)
    p.clip("Hatch", 2.6, hatch, {"Lands": .5}); p.clip("Skill", 1.6, skill, {"Impact": .5, "Recovery": .82})
    return p


def lantern():
    """An old brass harbor lantern woken by a small spirit, drifting on trailing cloth."""
    p = Pet("LanternWisp", {
        "Brass": ("B98A45", .8, .35, 0, 1), "Iron": ("38404A", .6, .5, 0, 1), "Velvet": ("8C4A3C", 0, .9, 0, 1), "Cloth": ("D98F4E", 0, .85, 0, 1),
        "Eye": ("2A1608", 0, .1, 0, 1), "Mouth": ("2A1608", 0, .1, 0, 1), "Glint": ("FFFFFF", 0, .2, 0, 1), "Core": ("FFD98A", 0, .3, 7, 1), "Star": ("FFA640", 0, .3, 4, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    p.bone("Body", (0, 0, 1.6), (0, 0, 2.6), "Root")
    p.bone("Spirit", (0, 0, 1.9), (0, 0, 2.5), "Body")
    p.bone("Hood", (0, 0, 2.75), (0, 0, 3.5), "Body")
    def turned(mat, rows, bone, sides=16): p.loft(mat, [(0, 0, z) for z, _ in rows], [r for _, r in rows], bone, sides, up=(0, 1, 0), smooth=False)
    turned("Brass", [(1.18, .3), (1.26, .62), (1.4, .72), (1.48, .66), (1.56, .6)], "Body")
    turned("Iron", [(1.0, .1), (1.08, .22), (1.2, .28)], "Body", 12)
    turned("Brass", [(2.66, .62), (2.74, .8), (2.82, .84), (2.92, .62), (3.12, .4), (3.3, .3), (3.36, .34), (3.44, .2)], "Hood")
    turned("Iron", [(3.42, .16), (3.5, .2), (3.58, .1)], "Hood", 12)
    p.ring("Brass", (0, 0, 3.78), .22, .045, "Hood", (0, 1, 0), 18, tube=6)
    for k in range(8):
        a = math.tau*(k+.5)/8
        c, s = math.cos(a), math.sin(a)
        if k not in (1, 2): p.loft("Brass", [(.62*c, .62*s, 1.52), (.72*c, .72*s, 2.1), (.62*c, .62*s, 2.7)], [.045, .04, .045], "Body", 6, smooth=False)
        p.blade("Brass", (.8*c, .8*s, 2.8), (1.02*c, 1.02*s, 2.62), .12, .05, (-s, c, 0), "Hood", .4)
        p.gem("Star", (.66*c, .66*s, 1.42), .06, "Body", 6, 4)
    p.gem("Core", (0, 0, 2.05), .46, "Spirit", 20, 13, (1, .95, 1.05), True)
    p.blade("Core", (0, 0, 2.4), (.1, -.05, 2.95), .16, .14, (1, 0, 0), "Spirit", .25)
    p.blade("Star", (-.1, .06, 2.38), (-.22, 0, 2.72), .09, .08, (1, 0, 0), "Spirit", .25)
    for sg in (-1, 1):
        p.gem("Eye", (sg*.17, .42, 2.12), .095, "Spirit", 12, 8, (.8, .6, 1.25), True); p.gem("Glint", (sg*.17-.03, .475, 2.18), .028, "Spirit", 8, 5, (1, 1, 1), True)
    p.ring("Mouth", (0, .455, 1.99), .055, .014, "Spirit", (0, 1, 0), 10, math.pi*.0, math.pi, 5)
    ribbons = []
    for k in range(6):
        a = math.tau*k/6
        d = V((math.cos(a), math.sin(a), 0))
        pts = catmull([d*.42+V((0, 0, 1.3)), d*.66+V((0, -.05, .98)), d*.62+V((0, -.25, .55)), d*.8+V((0, -.5, .12))], 10)
        chain, prev = [], "Body"
        for i in range(3): prev = p.bone(f"Cloth{k}{i}", pts[i*3], pts[i*3+3], prev); chain.append(prev)
        p.loft("Velvet" if k % 2 else "Cloth", pts, [(.2, .035), (.21, .035), (.2, .03), (.185, .03), (.165, .03), (.14, .025), (.115, .025), (.085, .02), (.05, .02), (.012, .01)], chain, 8, up=tuple(d))
        p.gem("Star", pts[-1], .05, chain[-1], 6, 4)
        ribbons.append(chain)
    for sg in (-1, 1):          # small cuffed arms
        arm = p.bone("Arm"+"LR"[sg > 0], (sg*.68, .12, 2.1), (sg*1.15, .45, 1.85), "Body")
        p.loft("Velvet", catmull([(sg*.64, .1, 2.12), (sg*.92, .22, 1.98), (sg*1.12, .45, 1.88)], 7), [(.07, .07), (.09, .09), (.11, .11), (.13, .13), (.15, .15), (.17, .16), (.16, .15)], arm, 9)
        p.gem("Core", (sg*1.16, .52, 1.87), .1, arm, 10, 7, (1, 1, 1), True)
    p.build()

    def drift(put, t, amp, cyc, back=0):
        for k, chain in enumerate(ribbons):
            for i, b in enumerate(chain): put(b, rot=(amp*wave(t, cyc, .16*k-.14*i)-back, 0, amp*.6*wave(t, cyc, .21*k-.1*i)))

    def idle(t, put):
        drift(put, t, 9, 2)
        put("Body", loc=(0, .16*wave(t), 0), rot=(0, 0, 4*wave(t, 1, .2))); put("Hood", rot=(2.5*wave(t, 1, .1), 0, 0))
        put("Spirit", scale=1+.05*wave(t, 3), rot=(0, 12*bump(t, .2, .3, .45)-12*bump(t, .55, .65, .8), 0))
        for s, g in (("L", 1), ("R", -1)): put("Arm"+s, rot=(8*wave(t, 1, .15), 0, g*(5*wave(t, 1)+24*bump(t, .7, .78, .92)*(s == "R"))))

    def move(t, put):
        drift(put, t, 12, 1, 24); put("Body", rot=(-13, 0, 0), loc=(0, .1*wave(t), 0)); put("Hood", rot=(4+2*wave(t), 0, 0))
        for s in "LR": put("Arm"+s, rot=(-20+6*wave(t), 0, 0))

    def hatch(t, put):
        def more(t, up):
            drift(put, t, 10*up, 4, 40*(1-up)); put("Hood", loc=(0, .5*bump(t, .45, .55, .75), 0), rot=(0, 200*(1-up), 0))
            put("Spirit", scale=max(.05, up*(1+.35*bump(t, .5, .58, .75))))
        arrive(t, put, more)

    def skill(t, put):
        wind, glow = bump(t, 0, .3, .45), bump(t, .38, .5, .85)
        drift(put, t, 14, 3, -30*glow); put("Body", rot=(10*wind-10*glow, 0, 0), loc=(0, .4*glow, 0))
        put("Spirit", scale=1-.25*wind+.55*glow); put("Hood", loc=(0, .35*glow, 0))
        for s, g in (("L", 1), ("R", -1)): put("Arm"+s, rot=(46*glow, 0, g*(-20*wind+30*glow)))
    p.clip("Idle", 4, idle); p.clip("Move", 1.1, move)
    p.clip("Hatch", 2.6, hatch, {"Lands": .5}); p.clip("Skill", 1.6, skill, {"Impact": .5, "Recovery": .85})
    return p


COMPANIONS = {"sproutling": sproutling, "lantern": lantern, "comet": comet, "gull": gull}

if __name__ == "__main__":
    B.PETS = COMPANIONS
    B.main()
