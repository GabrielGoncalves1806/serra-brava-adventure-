#!/usr/bin/env python3
"""O morcego da caverna: bola de pelo azul, orelhão, olho amarelo que acende no escuro, e asa cor de vinho com braço, punho e três dedos. Uma pele só, com esqueleto. Gera assets/modelos/morcego.glb (pele_de_tubos.py explica as medidas).
Uso: python3 referencia/modelos/morcego.py   (sempre sai igual). Mexa aqui, nunca no .glb. As poses estão em scripts/sistemas/corpo_de_morcego.gd. A asa aberta fica em pé, de frente pra quem olha: quem deita ela no voo é a pose."""
import math
from pathlib import Path
from pele_de_tubos import *

PELO, PELO_C, ESCURO, FUNDO = map(cor, ("#5b6592", "#7480ad", "#3a3f63", "#2b2f4d"))
CLARO, CLARO_E, ROSA, ROSA_E, COURO, COURO_C, COURO_E = map(cor, ("#e3cfb4", "#c9b091", "#ee9a86", "#c9705f", "#a8485c", "#bf5c6e", "#7f3347"))
OLHO, PRETO, BRANCO, DENTE, BOCA = map(cor, ("#ffc83c", "#1a1418", "#ffffff", "#fff6e2", "#6b2236"))
b = Pele("morcego", 4)
LADOS = (("_e", 1), ("_d", -1)); ACESO = (3.0, 0)

# ---------- ossos
b.osso("tronco", None, (0, .30, 0)); b.osso("folego", "tronco", (0, .29, .04)); b.osso("cabeca", "tronco", (0, .42, .02)); b.osso("mandibula", "cabeca", (0, .475, .13)); CAB = V(0, .515, .055)
OMBRO, COTOVELO, PULSO = (.105, .405, -.015), (.265, .335, -.03), (.425, .505, -.01)
D1, D2, D3 = [(.67, .555, 0), (.925, .475, .0)], [(.625, .325, .012), (.805, .115, .0)], [(.475, .245, .014), (.545, .025, .0)]
for l, k in LADOS:
    m = lambda p: V(p[0] * k, p[1], p[2])
    b.osso("orelha" + l, "cabeca", m((.095, .625, .01))); b.osso("palpebra" + l, "cabeca", m((.092, .548, .175)))
    b.osso("braco" + l, "tronco", m(OMBRO)); b.osso("ante" + l, "braco" + l, m(COTOVELO))
    for d in ("mao", "dedo_b", "dedo_c"): b.osso(d + l, "ante" + l, m(PULSO))
    b.osso("perna" + l, "tronco", m((.065, .165, .0)))
ct, cc = {"tronco": 1.0}, {"cabeca": 1.0}

# ---------- o corpo: uma gota de pelo, com a barriga clara. Anéis de baixo pra cima (y, raio pros lados, raio pra frente e pra trás)
N = 9
def aneis(L, W, pinta, z=0., n=N):
    A = [np.array([V(math.cos(t) * w, y, z + math.sin(t) * d) for t in (math.tau * (k + .5 * (i % 2)) / n + math.pi / 2 for k in range(n))]) for i, (y, w, d) in enumerate(L)]
    b.rede(A, [W(l[0]) for l in L], [V(0, l[0], z) for l in L], pinta); return A
def peso_do_corpo(y): f = .7 * float(macio((y - .10) / .10) * macio((.42 - y) / .12)); return {"tronco": 1 - f, "folego": f} if f > .001 else ct
def cor_do_corpo(i, k, m): return lerp(CLARO, CLARO_E, .25 * i) if m[2] > .062 and abs(m[0]) < .105 and m[1] < .42 else lerp(ESCURO, PELO, float(macio((m[1] - .12) / .22)))
A = aneis([(.125, .075, .07), (.185, .140, .130), (.275, .168, .158), (.365, .150, .142), (.43, .105, .100)], peso_do_corpo, cor_do_corpo)
b.tampa(A[0], ct, V(0, .085, -.01), ct, ESCURO, V(0, .3, 0))
for x, y, z, fx, fy in ((0, .405, .115, 0, -.5), (.062, .40, .10, .5, -.55), (-.062, .40, .10, -.5, -.55)): b.tufo(V(x, y, z), V(fx, fy, .75), .085, .034, ct, CLARO, V(0, -.25, 0), n=3)   # o peitilho

# ---------- a cabeça
H = aneis([(.405, .095, .085), (.455, .160, .145), (.525, .182, .168), (.595, .150, .140), (.645, .085, .080)], lambda y: cc if y > .43 else mistura("tronco", "cabeca", .6), lambda i, k, m: lerp(PELO, PELO_C, float(macio((m[1] - .47) / .14))), z=.045)
b.tampa(H[-1], cc, V(0, .665, .045), cc, PELO_C, V(0, .5, .04))
for x, comp, fx in ((0, .10, 0), (.035, .075, .5), (-.035, .075, -.5)): b.tufo(V(x, .645, .075), V(fx, 1, .35), comp, .024, cc, PELO_C, V(0, 0, -.2), n=3)
b.tubo([V(0, .500, .16), V(0, .502, .225), V(0, .503, .262)], [(.078, .050), (.068, .043), (.040, .028)], cc, CLARO, 7)                                    # o focinho
b.calota(V(0, .527, .262), V(0, .5, 1), .028, .05, 1.6, cc, ROSA, 6, 1)
wm = {"mandibula": 1.0}; b.tubo([V(0, .468, .15), V(0, .461, .205), V(0, .463, .238)], [(.058, .020), (.050, .019), (.028, .012)], wm, CLARO_E, 6)       # o queixo
b.tubo([V(0, .480, .165), V(0, .474, .222)], [(.046, .010), (.030, .006)], wm, BOCA, 6); b.tubo([V(0, .478, .170), V(0, .480, .235)], [(.050, .012), (.034, .008)], cc, BOCA, 6)
for l, k in LADOS:
    m = lambda x, y, z: V(x * k, y, z); o = b.casa("palpebra" + l); f = reto(V(.38 * k, .08, 1))
    b.tubo([m(.034, .478, .228), m(.035, .452, .238)], [.013, .010], cc, DENTE, 4, V(0, 0, 1), bico=m(.032, .412, .240))                                     # as presas
    b.calota(o, f, .064, .05, 1.18, cc, OLHO, 8, 2, ACESO); b.calota(o, f, .067, .05, .56, cc, PRETO, 7, 1)
    b.calota(o, reto(f + V(.28 * k, .40, 0)), .070, .05, .26, cc, BRANCO, 4, 1, (1, 0)); b.calota(o, reto(V(.15 * k, 1, -.35)), .078, .05, 1.36, {"palpebra" + l: 1.0}, PELO, 7, 2, cima=V(0, 0, 1))
    # a orelha: concha comprida, rosa por dentro
    w = {"orelha" + l: 1.0}; wb = mistura("cabeca", "orelha" + l, .4); P = [m(.050, .620, .035), m(.165, .575, .020), m(.215, .720, .005), m(.190, .900, -.035), m(.095, .770, .010)]; meio = m(.135, .715, -.045); fr = m(.128, .700, .012)
    W = [wb, wb, w, w, w]
    for i in range(5):
        j = (i + 1) % 5; b.tri([P[i], P[j], meio], [W[i], W[j], w], lerp(PELO, ESCURO, .3), fr + V(0, 0, .3)); q, r = lerp(P[i], fr, .27), lerp(P[j], fr, .27); atras = meio - V(0, 0, .3)   # a borda de pelo, e o rosa
        b.tri([P[i], P[j], r], [W[i], W[j], W[j]], PELO, atras); b.tri([P[i], r, q], [W[i], W[j], W[i]], PELO, atras); b.tri([q, r, fr], [W[i], W[j], w], lerp(ROSA, ROSA_E, .5 * (i in (0, 4))), atras)
    # o pé: gancho de três dedos
    w = {"perna" + l: 1.0}; b.tubo([m(.062, .165, .0), m(.066, .095, .012), m(.066, .055, .020)], [.036, .024, .020], [mistura("tronco", "perna" + l, .5), w, w], ESCURO, 5, V(0, 0, 1))
    for a in (-1, 0, 1): b.tubo([m(.066 + a * .012, .058, .024), m(.066 + a * .022, .032, .044)], [.010, .008], w, CLARO_E, 3, V(0, 0, 1), bico=m(.066 + a * .024, .006, .030))

    # ---------- a asa
    br, an, ma, d2, d3 = ("braco" + l, "ante" + l, "mao" + l, "dedo_b" + l, "dedo_c" + l); u = lambda o: {o: 1.0}
    S, E, W0 = m(*OMBRO), m(*COTOVELO), m(*PULSO); Q = m(.055, .165, -.03); c12, c23, c3 = m(.775, .305, .004), m(.625, .150, .006), m(.285, .115, -.012)
    p1, t1 = [m(*q) for q in D1]; p2, t2 = [m(*q) for q in D2]; p3, t3 = [m(*q) for q in D3]; me = mistura(br, an, .5); mc = {d2: .5, d3: .5}; mb = {ma: .5, d2: .5}; mq = {"tronco": .55, d3: .45}
    PANO = [((S, E, W0), (u(br), me, u(an)), 0), ((S, Q, E), (mistura("tronco", br, .5), ct, me), 0), ((E, Q, c3), (me, ct, mq), 1), ((E, c3, p3), (me, mq, u(d3)), 0), ((c3, t3, p3), (mq, u(d3), u(d3)), 1), ((E, p3, W0), (me, u(d3), u(an)), 0),
            ((W0, p3, p2), (u(an), u(d3), u(d2)), 0), ((p3, c23, p2), (u(d3), mc, u(d2)), 1), ((p3, t3, c23), (u(d3), u(d3), mc), 1), ((c23, t2, p2), (mc, u(d2), u(d2)), 1),
            ((W0, p2, p1), (u(an), u(d2), u(ma)), 0), ((p2, c12, p1), (u(d2), mb, u(ma)), 1), ((p2, t2, c12), (u(d2), u(d2), mb), 1), ((c12, t1, p1), (mb, u(ma), u(ma)), 1)]
    for P, W, beira in PANO:
        c = COURO_C if beira else COURO; g = np.mean(P, axis=0); b.tri(P, W, c, g - V(0, 0, 1), varia=.06); b.tri(P, W, lerp(c, COURO_E, .6), g + V(0, 0, 1), varia=.06)
    b.tubo([m(.07, .395, -.01), S, (S + E) / 2, E, (E + W0) / 2, W0], [.036, .036, .030, .026, .022, .024], [ct, mistura("tronco", br, .6), u(br), me, u(an), u(an)], lambda i, q, z: PELO if i < 2 else ESCURO, 5, V(0, 0, 1))
    for (p, t), w in (((p1, t1), u(ma)), ((p2, t2), u(d2)), ((p3, t3), u(d3))): b.tubo([W0, p, lerp(p, t, .9)], [.017, .013, .007], [u(an), w, w], ESCURO, 4, V(0, 0, 1), bico=t + (t - p) * .06)
    b.tubo([W0 + V(0, .012, .01), W0 + V(.006 * k, .055, .022)], [.014, .011], u(an), CLARO_E, 4, V(0, 0, 1), bico=W0 + V(-.006 * k, .095, .040))                 # a unha do punho

if __name__ == "__main__":
    b.grava(Path(__file__).resolve().parents[2] / "assets" / "modelos" / "morcego.glb")
