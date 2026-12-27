#!/usr/bin/env python3
"""A aranha da mata, filha da Aranha-rainha: roxa, de meia laranja, olhão preto e topete claro. Uma pele só, com esqueleto. Gera assets/modelos/aranha.glb (pele_de_tubos.py explica as medidas).
Uso: python3 referencia/modelos/aranha.py   (sempre sai igual). Mexa aqui, nunca no .glb. As poses estão em scripts/sistemas/corpo_de_aranha.gd."""
import math
from pathlib import Path
from pele_de_tubos import *

PELO, PELO_E, ESCURO, FUNDO = map(cor, ("#7f4c73", "#6a3f62", "#4c3049", "#382338"))
CREME, CREME_E, MEIA, MEIA_E = map(cor, ("#f0dcc0", "#cfae8e", "#f2a65a", "#d98343"))
OLHO, BRANCO, DENTE = map(cor, ("#1a1420", "#ffffff", "#fff3dc"))
a = Pele("aranha", 3)
LADOS = (("_e", 1), ("_d", -1))

# ---------- ossos
a.osso("peito", None, (0, .40, .02)); a.osso("bunda", "peito", (0, .43, -.13)); a.osso("folego", "bunda", (0, .50, -.47)); a.osso("rabicho", "bunda", (0, .48, -.70))
a.osso("cabeca", "peito", (0, .43, .17)); CAB = a.casa("cabeca")
OLHAO, R_OLHO = (.105, .085, .315), .104    # contado da cabeça
PARES = [(50, .13, 1.06), (17, .05, .94), (-18, -.03, .94), (-48, -.10, 1.10)]   # graus, onde nasce (z), quanto é comprida
COXA, JOELHO, TORNOZELO, PE = (.15, .385), (.40, .635), (.605, .235), (.70, 0.0)  # (longe do meio do corpo, altura)
def da_perna(par, k, p):
    g, z, t = PARES[par]; g = math.radians(g); return V(k * (.13 + (p[0] - .13) * t * math.cos(g)), p[1], z + (p[0] - .13) * t * math.sin(g))
for l, k in LADOS:
    m = lambda p: CAB + V(p[0] * k, p[1], p[2])
    a.osso("palpebra" + l, "cabeca", m(OLHAO)); a.osso("presa" + l, "cabeca", m((.07, -.05, .30))); a.osso("palpo" + l, "cabeca", m((.15, -.06, .24)))
    for par in range(4):
        n = "%d%s" % (par + 1, l); a.osso("coxa_" + n, "peito", da_perna(par, k, COXA)); a.osso("canela_" + n, "coxa_" + n, da_perna(par, k, JOELHO)); a.osso("pe_" + n, "canela_" + n, da_perna(par, k, TORNOZELO))

# ---------- o corpo: anéis no comprido, cada um (y, z, meia largura, pra cima, pra baixo)
def aneis(L, n, W, pinta, varia=.05):
    A = [np.array([V(math.cos(g) * w, y + (u if math.sin(g) > 0 else d) * math.sin(g), z) for g in (math.tau * (k + .5) / n + math.pi / 2 for k in range(n))]) for y, z, w, u, d in L]
    a.rede(A, [W(l[1]) for l in L], [V(0, l[0], l[1]) for l in L], pinta, varia=varia); return A
c1 = {"cabeca": 1.0}
T = [(.40, -.16, .10, .09, .08), (.40, -.09, .185, .14, .115), (.40, .04, .205, .155, .125), (.405, .14, .165, .125, .105), (.45, .20, .215, .175, .135), (.475, .31, .262, .215, .165), (.475, .42, .235, .19, .155), (.465, .50, .15, .125, .11)]
def cor_da_frente(i, k, m):
    alto = (m[1] - .42) / .2; c = lerp(PELO_E, PELO, macio((alto + .2) / .8)) if m[2] > .17 else lerp(FUNDO, ESCURO, macio((alto + .4) / .8))
    return lerp(c, FUNDO, .45) if alto < -.35 else c
A = aneis(T, 10, lambda z: mistura("peito", "cabeca", macio((z - .12) / .08)), cor_da_frente)
a.tampa(A[0], {"peito": 1.0}, V(0, .40, -.18), {"peito": 1.0}, FUNDO, V(0, .4, 0)); a.tampa(A[-1], c1, V(0, .46, .525), c1, ESCURO, V(0, .46, .4))

# a barriga: redonda e empinada, com as duas divisas claras em V
N = 12; B = [(.42, -.11, .07, .06, .06), (.445, -.17, .20, .19, .155), (.475, -.27, .305, .315, .235), (.50, -.41, .365, .385, .285), (.50, -.56, .35, .365, .285), (.48, -.69, .272, .275, .235), (.455, -.79, .155, .155, .145)]
def do_lado(k): return min(k, N - 1 - k)
def cor_da_barriga(i, k, m):
    l = do_lado(k)
    if i in (2, 4) and l < 3 - (i == 4): return lerp(CREME, CREME_E, .12 * l + .08 * (i == 4))
    c = lerp(PELO, ESCURO, float(macio((l - 1.2) / 3.4))); return lerp(c, FUNDO, .5) if l > 4 else c
def peso_da_barriga(p):
    s = -p[2]; w = mistura("bunda", "rabicho", macio((s - .48) / .26)); f = .75 * float(macio((s - .16) / .18) * macio((.80 - s) / .2)); w = {o: q * (1 - f) for o, q in w.items()}; w["folego"] = f; return {o: q for o, q in w.items() if q > .001}
AB = []
for i, (y, z, w, u, d) in enumerate(B):
    g = [math.tau * (k + .5) / N + math.pi / 2 for k in range(N)]; v = .13 * math.sin(math.pi * min(1, i / 6))
    AB.append(np.array([V(math.cos(t) * w, y + (u if math.sin(t) > 0 else d) * math.sin(t), z + v * (1 - max(math.sin(t), 0)) * max(0, math.sin(t) + .4)) for t in g]))
a.rede(AB, [[peso_da_barriga(p) for p in q] for q in AB], [V(0, l[0], l[1]) for l in B], cor_da_barriga)
r1 = {"rabicho": 1.0}; a.tampa(AB[-1], r1, V(0, .44, -.845), r1, ESCURO, V(0, .47, -.6))
for x in (.035, -.035): a.tubo([V(x, .445, -.80), V(x * 1.2, .435, -.86)], [.032, .022], r1, CREME_E, 4, bico=V(x * 1.3, .43, -.905))   # por onde sai o fio
for x, y, z, fx, fy in ((.17, .72, -.60, .5, .7), (-.17, .72, -.60, -.5, .7), (0, .78, -.66, 0, .8), (.27, .58, -.66, .8, .25), (-.27, .58, -.66, -.8, .25)): a.tufo(V(x, y, z), V(fx, fy, -.75), .115, .034, {"rabicho": .6, "bunda": .4}, PELO, V(0, -.1, 0), n=3)

# ---------- a cabeça
for l, k in LADOS:
    m = lambda x, y, z: CAB + V(x * k, y, z)
    # o olhão: bola escura e dois brilhos, o de cima grande; a pálpebra, por cima, é só um capuz de pelo
    o = m(*OLHAO); f = reto(V(.34 * k, .10, 1)); wp = {"palpebra" + l: 1.0}
    a.calota(o, f, R_OLHO, .05, 1.75, c1, OLHO, 8, 3)
    for dx, dy, r in ((.30, .46, .33), (-.34, -.38, .15)): a.calota(o, reto(f + V(dx * k, dy, 0)), R_OLHO * 1.05, .05, r, c1, BRANCO, 5, 1, (1, 0))
    a.calota(o, reto(V(.14 * k, 1, -.42)), R_OLHO * 1.13, .05, 1.36, wp, PELO, 8, 2, cima=V(0, 0, 1))
    # os miúdos: um de lado, um em cima
    for x, y, z, r, fx, fy in ((.212, .125, .185, .046, .8, .3), (.062, .232, .235, .034, .25, .75)):
        q = m(x, y, z); e = reto(V(fx * k, fy, .7)); a.calota(q, e, r, .05, 1.7, c1, OLHO, 6, 2); a.calota(q, reto(e + V(.25 * k, .45, .2)), r * 1.08, .05, .42, c1, BRANCO, 4, 1, (1, 0))
    # a presa: bochecha de pelo claro e o dente
    w = {"presa" + l: 1.0}; a.tubo([m(.066, -.005, .275), m(.072, -.055, .325), m(.076, -.105, .335)], [.045, .062, .042], [c1, w, w], lambda i, q, z: lerp(PELO, CREME, .25 + .5 * i), 6, V(0, 0, 1))
    a.tubo([m(.076, -.10, .337), m(.078, -.155, .342)], [.031, .023], w, DENTE, 5, V(0, 0, 1), bico=m(.066, -.225, .325))
    # o palpo: um bracinho que tateia, de meia também
    P = [m(.14, -.05, .22), m(.185, -.035, .30), m(.20, -.075, .375), m(.185, -.145, .41)]; w = {"palpo" + l: 1.0}
    a.tubo(P, [.030, .034, .032, .030], [mistura("cabeca", "palpo" + l, .4), w, w, w], lambda i, q, z: PELO_E if i < 1 else MEIA, 5, bico=m(.17, -.178, .41))
for t, comp, abre in ((0, .19, 0), (.055, .145, .55), (-.055, .145, -.55)): a.tufo(CAB + V(t, .245, .10), V(abre, 1, .28), comp, .042, c1, CREME, V(0, -.05, -.1), n=4)   # o topete
for k in (1, -1): a.tufo(CAB + V(.235 * k, .02, .06), V(k, .15, -.55), .11, .035, c1, CREME_E, n=3)

# ---------- as pernas: três gomos, joelho pra cima, meia laranja
for l, k in LADOS:
    for par in range(4):
        n = "%d%s" % (par + 1, l); nomes = ["coxa_" + n, "canela_" + n, "pe_" + n]; ponto = lambda p: da_perna(par, k, p); grosso = 1.08 if par in (0, 3) else 1.0
        gomos = [(.09, .375, .044, ESCURO), (*COXA, .056, ESCURO), (.28, .535, .072, PELO_E), (*JOELHO, .056, PELO), (.505, .47, .064, PELO), (.578, .30, .046, FUNDO), (*TORNOZELO, .062, MEIA), (.665, .105, .050, MEIA), (.697, .02, .028, MEIA_E)]
        P = [ponto(q[:2]) for q in gomos]; m = lambda x, y, t: mistura(x, y, t); c, b, p = nomes
        W = [{"peito": 1.0}, m("peito", c, .6), {c: 1.0}, m(c, b, .5), {b: 1.0}, m(b, p, .25), m(b, p, .75), {p: 1.0}, {p: 1.0}]
        a.tubo(P, [q[2] * grosso for q in gomos], W, lambda i, q, z: gomos[i + 1][3] if i in (0, 5) else gomos[i][3], 5, V(0, 0, 1), bico=ponto(PE))
        a.tufo(ponto(JOELHO) + V(0, .035, 0), V(0, 1, 0) - (ponto(PE) - ponto(COXA)) * .5, .085, .026, m(c, b, .5), CREME_E, n=3)

if __name__ == "__main__":
    a.grava(Path(__file__).resolve().parents[2] / "assets" / "modelos" / "aranha.glb")
