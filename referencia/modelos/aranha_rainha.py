#!/usr/bin/env python3
"""A Aranha-rainha da árvore oca, mãe das roxas de meia laranja: uma pele só, com esqueleto. Gera assets/modelos/aranha_rainha.glb (pele_de_tubos.py explica as medidas).
Uso: python3 referencia/modelos/aranha_rainha.py   (sempre sai igual). Mexa aqui, nunca no .glb. As poses estão em scripts/sistemas/pose_de_rainha.gd."""
import math
from pathlib import Path
import numpy as np
from pele_de_tubos import *

PELO, PELO_E, ESCURO, FUNDO = map(cor, ("#7f4c73", "#643a5e", "#4a2f4a", "#372238"))
CREME, CREME_E, MEIA, MEIA_E, AMBAR = map(cor, ("#f0dcc0", "#cfae8e", "#f2a65a", "#cf7a3c", "#ffc24a"))
OLHO, BRANCO, DENTE, DENTE_E, GARRA = map(cor, ("#1a1420", "#ffffff", "#fff3dc", "#d9a05e", "#2a1b2b"))
r = Pele("aranha_rainha", 5)

# ---------- ossos
PEITO = V(0, 1.34, .10)
r.osso("peito", None, PEITO)
r.osso("bunda", "peito", (0, 1.37, -.42)); r.osso("folego", "bunda", (0, 1.69, -1.46)); r.osso("rabicho", "bunda", (0, 1.67, -2.14))
r.osso("cabeca", "peito", (0, 1.40, .66)); CAB = r.casa("cabeca")
LADOS = (("_e", 1), ("_d", -1))
PARES = [(52, .74, 1.10), (18, .46, .98), (-20, .14, .94), (-47, -.20, 1.14)]   # graus, onde nasce (z), quanto é comprida
COXA, JOELHO, TORNOZELO, PE = (.40, 1.27), (1.28, 2.16), (2.10, .80), (2.44, 0.0)   # (longe do meio do corpo, altura)
def da_perna(par, k, p):  # um ponto da perna, dela pro mundo
    g, z, t = PARES[par]; g = math.radians(g); return V(k * (.40 + (p[0] - .40) * t * math.cos(g)), p[1], z + (p[0] - .40) * t * math.sin(g))
for l, k in LADOS:
    for par in range(4):
        n = "%d%s" % (par + 1, l); r.osso("coxa_" + n, "peito", da_perna(par, k, COXA)); r.osso("canela_" + n, "coxa_" + n, da_perna(par, k, JOELHO)); r.osso("pe_" + n, "canela_" + n, da_perna(par, k, TORNOZELO))
    m = lambda p: V(p[0] * k, p[1], p[2])
    r.osso("olho" + l, "cabeca", CAB + m((.215, .115, .50))); r.osso("palpebra" + l, "cabeca", CAB + m((.215, .115, .50)))
    r.osso("presa" + l, "cabeca", CAB + m((.15, -.13, .56))); r.osso("dente" + l, "presa" + l, CAB + m((.175, -.45, .70)))
    r.osso("palpo" + l, "cabeca", CAB + m((.36, -.16, .38))); r.osso("palpo_b" + l, "palpo" + l, CAB + m((.55, -.02, .74)))

# ---------- o corpo: anéis no comprido, cada um (y, z, meia largura, pra cima, pra baixo)
def aneis(L, n, W, pinta, uv=lambda i, k: (0, 0), quina=.92, mexe=None):
    L = np.asarray(L, float); A, meio = [], []
    for i, (y, z, w, u, d) in enumerate(L):
        a = []
        for k in range(n):
            g = math.tau * (k + .5 * (i % 2)) / n + math.pi / 2; cs, sn = math.cos(g), math.sin(g)
            q = V(math.copysign(abs(cs) ** quina, cs) * w, y + (u if sn > 0 else d) * math.copysign(abs(sn) ** quina, sn), z); a.append(mexe(i, q) if mexe else q)
        A.append(np.array(a)); meio.append(V(0, y, z))
    r.rede(A, [W(l[1]) if not isinstance(W(l[1]), type(None)) else {} for l in L], meio, pinta, uv); return A, meio

# peito e cabeça, com a cintura entre os dois
T = [(1.35, -.50, .17, .14, .14), (1.35, -.38, .40, .29, .24), (1.35, -.14, .60, .42, .31), (1.35, .16, .66, .46, .33), (1.36, .42, .58, .41, .31), (1.38, .62, .45, .32, .27), (1.41, .80, .52, .42, .30), (1.43, .98, .565, .47, .33), (1.42, 1.14, .52, .42, .32), (1.40, 1.27, .40, .30, .26), (1.38, 1.35, .22, .15, .15)]
def peso_da_frente(z): return mistura("peito", "cabeca", macio((z - .50) / .24))
def cor_da_frente(i, k, m):
    alto = (m[1] - 1.38) / .45; c = lerp(PELO_E, PELO, macio((alto + .3) / .9)) if m[2] > .62 else lerp(ESCURO, PELO_E, macio((alto - .1) / .8))
    if alto < -.35: c = FUNDO
    if m[2] < .5 and alto > .45 and abs(m[0]) < .2: c = lerp(c, CREME_E, .45)      # a risca que desce pro meio do peito
    return c
A, M = aneis(T, 12, peso_da_frente, cor_da_frente)
r.tampa(A[-1], {"cabeca": 1.0}, V(0, 1.375, 1.385), {"cabeca": 1.0}, ESCURO, M[-2]); r.tampa(A[0], {"peito": 1.0}, V(0, 1.35, -.52), {"peito": 1.0}, FUNDO, M[1])

# a barriga
B = [(1.37, -.40, .14, .13, .13), (1.42, -.52, .36, .36, .28), (1.50, -.72, .64, .63, .48), (1.60, -1.02, .87, .85, .65), (1.665, -1.36, .98, .94, .74), (1.67, -1.70, .97, .90, .75), (1.62, -2.02, .84, .77, .69), (1.54, -2.30, .62, .55, .53), (1.45, -2.52, .37, .33, .34), (1.39, -2.66, .17, .15, .16)]
GORDA = 1.17; B = [(y + (GORDA - 1) * .42, z if k < 2 else -.52 + (z + .52) * 1.13, w * (GORDA if k > 1 else 1), u * (GORDA if k > 1 else 1), d * (GORDA if k > 1 else 1)) if k else (y, z, w, u, d) for k, (y, z, w, u, d) in enumerate(B)]
N_B = 16; B = curva(B, 2)[:-1]; ULTIMO = len(B) - 1
def do_lado(k): return min(k, N_B - 1 - k)                       # 0 = as duas faces do alto das costas, 7 = as duas do meio da barriga
DIVISAS = {3: 4, 6: 5, 9: 5, 12: 4, 14: 3, 16: 2}; PINTAS = ((5, 6), (8, 6), (11, 6), (13, 5))
def ampulheta(i, k): return do_lado(k) == 7 and 4 <= i < 10
def cintura(i): return .13 + .52 * abs(i - 7) / 3                # a marca é larga nas pontas e fina no meio: quem faz isso é o lugar dos pontos
def giro(i, k):
    j = k - N_B // 2; a = abs(j) * math.tau / N_B
    if 4 <= i <= 10 and 0 < abs(j) < 4: a = lerp(cintura(i), 4 * math.tau / N_B, (abs(j) - 1) / 3)
    return math.pi * 1.5 + math.copysign(a, j)
def cor_da_barriga(i, k, m):
    l = do_lado(k)
    if ampulheta(i, k): return MEIA
    if l < DIVISAS.get(i, 0): return lerp(CREME, CREME_E, .10 + .16 * l)
    if (i, l) in PINTAS: return lerp(MEIA, MEIA_E, .25)
    c = lerp(PELO, ESCURO, float(macio((l - 1.5) / 4.5))); return lerp(c, FUNDO, .5) if l > 5 else lerp(c, PELO_E, .5 * i / ULTIMO)
def peso_da_barriga(p):
    s = .52 + (-p[2] - .52) / 1.13; w = mistura("bunda", "rabicho", macio((s - 1.55) / .75)); f = .8 * float(macio((s - .5) / .7) * macio((2.45 - s) / .7)); w = {o: q * (1 - f) for o, q in w.items()}; w["folego"] = w.get("folego", 0) + f; return {o: q for o, q in w.items() if q > .001}
AB, MB = [], []
for i, (y, z, w, u, d) in enumerate(B):  # em cima os anéis fazem um V: as divisas claras acompanham as faces
    g = [giro(i, k) for k in range(N_B)]; v = .34 * math.sin(math.pi * min(1, i / ULTIMO * 1.05))
    AB.append(np.array([V(math.cos(a) * w, y + (u if math.sin(a) > 0 else d) * math.sin(a), z + v * (1 - max(math.sin(a), 0)) * max(0, math.sin(a) + .35) - v * .12) for a in g])); MB.append(V(0, y, z))
r.rede(AB, [[peso_da_barriga(p) for p in a] for a in AB], MB, cor_da_barriga, lambda i, k: (0, .5) if ampulheta(i, k) else (0, 0), .06)
r.tampa(AB[-1], {"rabicho": 1.0}, V(0, 1.45, -3.0), {"rabicho": 1.0}, ESCURO, MB[-2])
for x, y, c in ((.075, 1.48, .17), (-.075, 1.48, .17), (0, 1.38, .13)): r.tubo([V(x, y, -2.87), V(x * 1.25, y - .02, -3.02)], [.06, .045], {"rabicho": 1.0}, CREME_E, 5, bico=V(x * 1.4, y - .03, -3.0 - c))   # por onde sai o fio

# ---------- pelo: a gola de rainha, em volta do pescoço, feita de três voltas e meia de tufo
for fila, (z, n, comp, abre, w, u) in enumerate(((.60, 17, .34, 1.25, .46, .33), (.50, 19, .44, 1.05, .52, .37), (.36, 17, .50, .80, .59, .42), (.20, 15, .46, .55, .645, .455))):
    for j in range(n):
        g = math.radians(lerp(-28, 208, (j + .5 * (fila % 2)) / (n - .5))); cs, sn = math.cos(g), math.sin(g); p = V(cs * w, 1.36 + sn * u, z); f = V(cs * abre, sn * abre + .06, -.72)
        q = .85 + .3 * r.acaso.random(); r.tufo(p, f, comp * q, .10, {"peito": 1.0} if fila else peso_da_frente(z), lerp(CREME, CREME_E, (.0, .12, .4, .75)[fila] + .15 * r.acaso.random()), V(0, -.10, 0))

# ---------- cabeça
c1 = {"cabeca": 1.0}; cab = lambda x, y, z: CAB + V(x, y, z)
# a coroa: cinco pontas de âmbar saindo de tufos claros
for x, z, alto, abre in ((0, .30, .80, 0), (.19, .27, .64, .30), (-.19, .27, .64, -.30), (.34, .16, .46, .66), (-.34, .16, .46, -.66)):
    b = cab(x, .415 - abs(x) * .42, z); f = reto(V(abre, 1, -.22)); r.tubo([b - f * .06, b + f * alto * .30, b + f * alto * .68 + V(abre * .05, 0, -.02)], [.098, .088, .056], c1, lambda i, k, m: lerp(MEIA, AMBAR, .5 * i), 5, V(0, 0, 1), b + f * alto + V(abre * .10, .03, -.05), lambda i, k: (.30, 0))
    for a in range(3): t = a * math.tau / 3 + x; r.tufo(b + V(math.cos(t) * .06, -.02, math.sin(t) * .06), V(math.cos(t) * .8 + abre * .5, .55, math.sin(t) * .8), .13, .045, c1, CREME, n=3)
for l, k in LADOS:
    m = lambda x, y, z: cab(x * k, y, z)
    # o olho grande: bola escura, íris, menina e dois brilhos; e a pálpebra por cima
    o = r.casa("olho" + l); we, wp = {"olho" + l: 1.0}, {"palpebra" + l: 1.0}; f = reto(V(.30 * k, .06, 1)); R = .215
    r.calota(o, f, R, .05, 1.9, we, OLHO, 10, 4); r.calota(o, f, R * 1.015, .1, .98, we, AMBAR, 10, 2, (.35, 0)); r.calota(o, f, R * 1.03, .1, .62, we, OLHO, 10, 2)
    for dx, dy, a in ((.42, .42, .27), (-.34, -.36, .13)): r.calota(o, reto(f + V(dx, dy, 0) * .9), R * 1.045, .05, a, we, BRANCO, 6, 1, (1, 0))
    r.calota(o, reto(V(.12 * k, 1, -.05)), R * 1.12, .03, 1.42, wp, PELO_E, 9, 3, cima=V(0, 0, 1))
    r.tubo([m(.045, .285, .64), m(.20, .375, .62), m(.42, .43, .42)], [.035, .058, .03], c1, PELO, 5)   # a sobrancelha
    # os outros três de cada lado
    for x, y, z, R2, fx, fy in ((.47, .15, .30, .092, .9, .15), (.085, .375, .50, .058, .15, .7), (.46, .33, .22, .064, .7, .6)):
        q = m(x, y, z); e = reto(V(fx * k, fy, .75)); r.calota(q, e, R2, .05, 1.75, c1, OLHO, 8, 3); r.calota(q, reto(e + V(.35, .45, .2)), R2 * 1.05, .05, .33, c1, BRANCO, 5, 1, (1, 0))
    # a presa: a bochecha de pelo, e o dente que dobra na ponta dela
    w1, w2 = {"presa" + l: 1.0}, {"dente" + l: 1.0}
    r.tubo([m(.14, -.04, .50), m(.155, -.16, .60), m(.17, -.30, .67), m(.178, -.43, .69), m(.178, -.50, .685)], [.10, .152, .158, .12, .07], [c1, mistura("cabeca", "presa" + l, .7), w1, w1, w1], lambda i, q, z: lerp(PELO, CREME, (.0, .12, .55, .9)[i]) if z[2] > CAB[2] + .60 else ESCURO, 8, V(0, 0, 1))
    D = curva([m(.175, -.45, .70), m(.185, -.60, .735), m(.150, -.75, .70), m(.095, -.85, .60)], 2); r.tubo(D, np.linspace(.062, .018, len(D)), w2, lambda i, q, z: lerp(DENTE_E, DENTE, i / 5), 6, V(0, 0, 1), D[-1] + (D[-1] - D[-2]) * .5)
    # o palpo: um bracinho que tateia, de meia também
    na, nb = "palpo" + l, "palpo_b" + l; P = curva([m(.30, -.15, .30), m(.42, -.10, .50), m(.55, -.02, .74), m(.565, -.20, .92), m(.50, -.40, 1.0)], 2); W, d, J = r.pesos_do_membro(P, [na, nb], .08)
    r.tubo(P, [.065, .074, .070, .062, .052, .056, .062, .058, .038], W, lambda i, q, z: PELO_E if i < 4 else ESCURO if i == 4 else MEIA, 6, bico=m(.47, -.46, .99))

# ---------- as pernas: três gomos, joelho pra cima, meia laranja
for l, k in LADOS:
    for par in range(4):
        n = "%d%s" % (par + 1, l); nomes = ["coxa_" + n, "canela_" + n, "pe_" + n]; ponto = lambda p: da_perna(par, k, p); grosso = 1.12 if par in (0, 3) else 1.0
        # cada gomo com a sua curva e a sua barriga: [longe, altura, raio, cor]
        gomos = [(.28, 1.22, .11, ESCURO), (*COXA, .165, ESCURO), (.60, 1.65, .235, PELO_E), (.84, 1.95, .235, PELO), (1.08, 2.13, .155, PELO), (1.19, 2.17, .105, ESCURO), (*JOELHO, .150, CREME_E), (1.38, 2.13, .100, ESCURO),
                 (1.60, 1.96, .150, PELO), (1.84, 1.60, .140, PELO), (2.01, 1.20, .098, PELO_E), (2.08, .96, .080, FUNDO), (*TORNOZELO, .112, MEIA), (2.21, .56, .094, MEIA), (2.33, .28, .066, MEIA), (2.42, .05, .036, MEIA_E)]
        P = curva([ponto(q[:2]) for q in gomos], 2); u = np.arange(len(P)) / 2; R = np.interp(u, np.arange(len(gomos)), [q[2] for q in gomos]) * grosso; W, d, J = r.pesos_do_membro(P, nomes, .09)
        W[0] = {"peito": 1.0}; W[1] = mistura("peito", nomes[0], .5)
        def tinta(i, q, z):
            c = gomos[min(int((i + 1) / 2), len(gomos) - 1)][3]; s = i / 2
            if 1 < s < 5: c = lerp(c, ESCURO, .45 * (1 - macio((z[1] - 1.35) / .6)))                 # embaixo da coxa é mais escuro
            if s >= 12: c = lerp(c, MEIA_E, .32 * (i % 2))
            return c
        r.tubo(P, R, W, tinta, 7, V(0, 0, 1))
        w = {nomes[2]: 1.0}; fora = reto(ponto(PE) - ponto((1.0, 0))); de_lado = np.cross(fora, V(0, 1, 0)); p = ponto((2.42, .05))
        for a in (-.6, .6): b = p + de_lado * a * .07; f = reto(fora + de_lado * a); r.tubo([b, b + f * .09 + V(0, .012, 0)], [.038, .028], w, GARRA, 4, bico=(b + f * .19) * V(1, 0, 1) + V(0, .005, 0))   # as duas unhas
        # pelo: no joelho, pra cima; e uma barra dele em cima da meia
        j = ponto(JOELHO)
        for a in range(5): t = lerp(-1.1, 1.1, a / 4); r.tufo(j + V(0, .06, 0), de_lado * math.sin(t) * .8 + V(0, 1, 0) * math.cos(t) - fora * .25, .19, .048, mistura(nomes[0], nomes[1], .5), lerp(CREME, CREME_E, .2 + .3 * (a % 2)), n=3)
        for t in (-.8, .8): r.tufo(ponto((.95, 2.06)) + de_lado * math.sin(t) * .13 * grosso, de_lado * math.sin(t) + V(0, .75, 0) + fora * .7, .20, .055, {nomes[0]: 1.0}, PELO, n=3)
        b = ponto((2.06, 1.02)); e = reto(ponto(TORNOZELO) - ponto((1.96, 1.30))); u, v = lados(e)
        for a in range(6): t = a * math.tau / 6; f = u * math.cos(t) + v * math.sin(t); r.tufo(b + f * .07 * grosso, f * .62 + e * .8, .19, .052, {nomes[1]: 1.0}, lerp(CREME, CREME_E, .35 * (a % 2)), n=3)

# a cabeça cresce inteira, com tudo que está nela: bicho de cabeça grande é mais bonitinho
CRESCE = 1.16; dela = lambda o: o.split("_")[0] in ("cabeca", "olho", "palpebra", "presa", "dente", "palpo")
for t, W in zip(r.p, r.w):
    for v in range(3): t[v] = CAB + (t[v] - CAB) * (1 + (CRESCE - 1) * sum(q for o, q in W[v].items() if dela(o)))
for o, (pai, p) in list(r.ossos.items()):
    if dela(o): r.ossos[o] = (pai, CAB + (p - CAB) * CRESCE)

if __name__ == "__main__":
    r.grava(Path(__file__).resolve().parents[2] / "assets" / "modelos" / "aranha_rainha.glb")
