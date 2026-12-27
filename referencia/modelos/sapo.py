#!/usr/bin/env python3
"""O sapo gigante do pântano: bocão, olho amarelo no alto da cabeça, papo claro e um nenúfar com flor em cima. Uma pele só, com esqueleto. Gera assets/modelos/sapo.glb (pele_de_tubos.py explica as medidas).
Uso: python3 referencia/modelos/sapo.py   (sempre sai igual). Mexa aqui, nunca no .glb. As poses estão em scripts/sistemas/corpo_de_sapo.gd."""
import math
from pathlib import Path
from pele_de_tubos import *

PELE, CLARA, ESCURO, FUNDO = map(cor, ("#5d8f3f", "#74a64c", "#3f6a35", "#31552c"))
BARRIGA, BARRIGA_E, BOCA, BOCA_E = map(cor, ("#e6dc9c", "#cfc47f", "#a63f4f", "#7d2b3b"))
OLHO, OLHO_E, PRETO, BRANCO, BOCHECHA = map(cor, ("#ffc93c", "#e89a2a", "#1a1418", "#ffffff", "#e98a4e"))
FOLHA, FOLHA_E, PETALA, PETALA_E, MIOLO = map(cor, ("#7fb648", "#5f9438", "#ffb6cf", "#f090b2", "#ffd057"))
s = Pele("sapo", 9)
LADOS = (("_e", 1), ("_d", -1))
QUEIXO = V(0, .76, -.04); MEIO_Z, MEIO_X, FUNDO_Z = .26, .505, .49      # a boca: onde dobra, e a oval dela

# ---------- ossos
s.osso("tronco", None, (0, .45, -.12)); s.osso("folego", "tronco", (0, .42, .05)); s.osso("cabeca", "tronco", QUEIXO); s.osso("queixo", "tronco", QUEIXO); s.osso("papo", "queixo", (0, .525, .36)); s.osso("lirio", "cabeca", (0, 1.06, .0))
OMBRO, COTOVELO, PULSO = (.41, .465, .19), (.57, .34, .17), (.50, .075, .36)
QUADRIL, JOELHO, CALCANHAR, DEDOS = (.33, .38, -.36), (.66, .47, -.03), (.55, .12, -.44), (.70, .045, -.06)
OLHAO, R_OLHO = (.285, 1.045, .235), .145
for l, k in LADOS:
    m = lambda p: V(p[0] * k, p[1], p[2])
    s.osso("palpebra" + l, "cabeca", m(OLHAO))
    s.osso("braco" + l, "tronco", m(OMBRO)); s.osso("ante" + l, "braco" + l, m(COTOVELO)); s.osso("mao" + l, "ante" + l, m(PULSO))
    s.osso("coxa" + l, "tronco", m(QUADRIL)); s.osso("canela" + l, "coxa" + l, m(JOELHO)); s.osso("pe" + l, "canela" + l, m(CALCANHAR)); s.osso("dedos" + l, "pe" + l, m(DEDOS))
ct, cc, cq = {"tronco": 1.0}, {"cabeca": 1.0}, {"queixo": 1.0}

# ---------- o tronco: anéis no comprido, cada um (y, z, meia largura, pra cima, pra baixo)
N = 12
T = [(.29, -.68, .15, .11, .11), (.34, -.60, .33, .25, .22), (.41, -.43, .47, .38, .31), (.48, -.20, .535, .42, .385), (.54, .04, .525, .39, .43), (.50, .24, .46, .03, .34), (.42, .38, .32, .03, .18)]
def do_lado(k): return min(k, N - 1 - k)     # 0 = as duas faces do meio das costas, 5 = as do meio da barriga
MANCHAS = {(1, 1), (2, 9), (2, 2), (3, 10), (3, 0), (4, 2)}
def cor_do_tronco(i, k, m):
    l = do_lado(k)
    if i == 5: return BARRIGA
    if l >= 4 and i > 0: return lerp(BARRIGA, BARRIGA_E, .5 * (l == 4) + .25 * (i < 3))
    if (i, k) in MANCHAS: return ESCURO
    return lerp(CLARA, PELE, float(macio(l / 2.2))) if l < 3 else lerp(PELE, ESCURO, .55)
def peso_do_tronco(p):
    f = .85 * float(macio((p[2] + .42) / .3) * macio((.40 - p[2]) / .14) * macio((.62 - p[1]) / .3)); return {"tronco": 1 - f, "folego": f} if f > .001 else ct
A = [np.array([V(math.cos(g) * w, y + (u if math.sin(g) > 0 else d) * math.sin(g), z) for g in (math.tau * (k + .5) / N + math.pi / 2 for k in range(N))]) for y, z, w, u, d in T]
s.rede(A, [[peso_do_tronco(p) for p in a] for a in A], [V(0, t[0], t[1]) for t in T], cor_do_tronco)
s.tampa(A[0], ct, V(0, .27, -.725), ct, ESCURO, V(0, .4, -.4)); s.tampa(A[-1], ct, V(0, .35, .43), ct, BARRIGA, V(0, .35, .2))
for x, y, z, r in ((.19, .80, -.34, .058), (-.25, .78, -.24, .066), (.05, .74, -.50, .05), (-.10, .87, -.12, .046), (.33, .70, -.20, .05), (-.36, .62, -.42, .055)):   # as verrugas
    s.calota(V(x, y - .035, z), V(x * .8, 1, -.25), r, .12, 1.6, ct, lerp(CLARA, PELE, .3), 6, 2)

# ---------- a cabeça: duas conchas que se encontram na boca
M = 14
def oval(q, y, cresce=1.0, baixa=0.0):    # um anel da concha, do tamanho q, na altura y; o focinho é mais baixo que a testa
    P = []
    for k in range(M):
        g = math.tau * (k + .5) / M; x, z = math.cos(g), math.sin(g); P.append(V(x * MEIO_X * q, .76 + y * (1 - baixa * float(macio((z + .1) / 1.1))), MEIO_Z + z * FUNDO_Z * q * cresce))
    return np.array(P)
C = [oval(.985, .0), oval(1.02, .055), oval(.97, .15, 1.0, .12), oval(.79, .245, 1.0, .26), oval(.47, .30, 1.0, .30)]
def cor_da_cabeca(i, k, m):
    if i == 0: return lerp(ESCURO, PELE, .35)                         # o beiço
    return lerp(PELE, CLARA, .75 * float(macio((m[1] - .88) / .2))) if i > 1 else PELE
s.rede(C, [cc] * 5, [V(0, .80, MEIO_Z)] * 5, cor_da_cabeca); s.tampa(C[-1], cc, V(0, 1.055, MEIO_Z - .03), cc, CLARA, V(0, .8, MEIO_Z))
D = [oval(.985, .0), oval(.99, -.045), oval(.86, -.125), oval(.52, -.175)]
s.rede(D, [cq] * 4, [V(0, .70, MEIO_Z)] * 4, lambda i, k, m: lerp(BARRIGA_E, BARRIGA, .4 + .3 * i)); s.tampa(D[-1], cq, V(0, .575, MEIO_Z), cq, BARRIGA, V(0, .72, MEIO_Z))
for w, sobe, c in ((cc, 1, BOCA), (cq, -1, BOCA_E)):                 # o céu e o chão da boca, fundos: aberta, ela é um buraco cor de vinho
    B = [oval(.955, .003 * sobe), oval(.70, .085 * sobe if sobe > 0 else -.05)]
    s.rede(B, [w, w], [V(0, .76 + .4 * sobe, MEIO_Z)] * 2, lambda i, k, m: c, varia=.03)
    s.tampa(B[1], w, V(0, .76 + (.10 if sobe > 0 else -.06), MEIO_Z), w, lerp(c, BOCA_E, .5), V(0, .76 + .5 * sobe, MEIO_Z))
# a garganta: uma pele cor de vinho esticada entre as duas conchas, que abre com elas; de boca fechada não se vê
G0, Gu = V(0, .745, .275), reto(V(0, 1, -1.05)); G = [(G0 + V(1, 0, 0) * math.cos(t) * .43 + Gu * math.sin(t) * (.15 if math.sin(t) > 0 else .13), mistura("queixo", "cabeca", .5 + .9 * math.sin(t))) for t in np.arange(12) / 12 * math.tau]; gm = mistura("queixo", "cabeca", .5)
for (x, wx), (y, wy) in zip(G, G[1:] + G[:1]): s.tri([G0, x, y], [gm, wx, wy], BOCA_E, G0 - V(0, .3, .3), varia=.03)
# o papo: uma bola embaixo do queixo, que incha
P0 = s.casa("papo"); wp = {"papo": 1.0}; s.calota(P0, V(0, -1, .62), .27, .05, 1.72, wp, BARRIGA, 10, 4, cima=V(0, 0, 1))

for l, k in LADOS:
    m = lambda p: V(p[0] * k, p[1], p[2]); o = m(OLHAO); f = reto(V(.46 * k, .20, .86)); wl = {"palpebra" + l: 1.0}
    s.calota(o - V(.012 * k, .055, .045), V(.15 * k, 1, -.10), .185, .05, 1.75, cc, lerp(PELE, CLARA, .5), 9, 3)            # o calombo
    s.calota(o, f, R_OLHO, .05, 1.65, cc, OLHO, 9, 3); s.calota(o, f, R_OLHO * 1.03, .05, .62, cc, PRETO, 8, 2, achata=.62)   # a menina deitada, de sapo
    for dx, dy, r in ((.34, .42, .24), (-.30, -.30, .11)): s.calota(o, reto(f + V(dx * k, dy, 0)), R_OLHO * 1.045, .05, r, cc, BRANCO, 5, 1, (1, 0))
    s.calota(o, reto(V(.20 * k, 1, -.38)), R_OLHO * 1.20, .05, 1.34, wl, lerp(PELE, ESCURO, .35), 8, 2, cima=V(0, 0, 1))       # a pálpebra
    s.calota(m((.40, .845, .475)), V(.72 * k, .15, .72), .075, .05, .9, cc, BOCHECHA, 6, 1)
    s.calota(m((.085, .905, .655)), V(.2 * k, .7, .7), .030, .05, 1.4, cc, FUNDO, 5, 1)

# ---------- o nenúfar, meio torto, com a flor
s.tubo([V(0, 1.02, .02), V(0, 1.09, -.01)], [.10, .06], {"lirio": 1.0}, lerp(PELE, CLARA, .6), 6, V(0, 0, 1))
wl = {"lirio": 1.0}; L0 = V(0, 1.135, -.03); cima = reto(V(.10, 1, -.16)); u, v = lados(cima); borda = [L0 + (u * math.cos(t) + v * math.sin(t)) * .27 * (1 + .05 * math.cos(3 * t)) + cima * (.03 + .02 * math.sin(2 * t)) for t in np.linspace(.32, math.tau - .32, 10)]
for a, b in zip(borda, borda[1:]):
    n = s.acaso.integers(0, 2); s.tri([L0, a, b], [wl] * 3, (FOLHA, FOLHA_E)[n], L0 - cima); s.tri([L0 - cima * .02, a - cima * .004, b - cima * .004], [wl] * 3, FOLHA_E, L0 + cima)
F0 = L0 + cima * .03 + v * -.05 + u * .02
for volta, (n, comp, abre, c) in enumerate(((6, .125, .95, PETALA_E), (5, .105, .45, PETALA))):
    for a in range(n):
        t = a * math.tau / n + volta * .5; d = u * math.cos(t) + v * math.sin(t); p = F0 + d * .02; ponta = p + (d * math.sin(abre) + cima * math.cos(abre)) * comp; meio = (p + ponta) / 2; e = np.cross(cima, d) * .036
        for q in ([p, meio + e, meio - e], [ponta, meio - e, meio + e]): s.tri(q, [wl] * 3, c, meio - cima); s.tri(q, [wl] * 3, lerp(c, PETALA_E, .5), meio + cima)
s.calota(F0 + cima * .025, cima, .034, .05, 1.5, wl, MIOLO, 6, 1)

# ---------- as patas: cada uma um tubo que afina, e um leque de dedos com a pele no meio
def leque(base, pra, comp, abre, dedos, w, wb, c, alto):
    pra = reto(pra); lado = np.cross(V(0, 1, 0), pra); B = [base]
    for a in range(2 * dedos - 1):
        t = lerp(-abre, abre, a / (2 * dedos - 2)); r = comp * (1.0 if a % 2 == 0 else .66); B.append(V(base[0], .012, base[2]) + (pra * math.cos(t) + lado * math.sin(t)) * r)
    topo = base + V(0, alto, 0); fundo = V(base[0], .004, base[2])
    for a, b in zip(B[1:], B[2:]): s.tri([topo, a, b], [wb, w, w], c, V(base[0], -1, base[2]), varia=.07); s.tri([fundo, a, b], [wb, w, w], lerp(c, FUNDO, .5), V(base[0], 1, base[2]))
    tr = pra * -comp * .22; costa = V(base[0], .012, base[2]) + tr
    for a in (B[1], B[-1]): s.tri([topo, a, costa], [wb, w, wb], c, V(base[0], -1, base[2]))
for l, k in LADOS:
    m = lambda p: V(p[0] * k, p[1], p[2]); mx = lambda a, b, t: mistura(a + l, b + l, t)
    P = [m((.27, .41, .12)), m(OMBRO), m((.505, .415, .18)), m(COTOVELO), m((.555, .20, .27)), m(PULSO)]
    s.tubo(P, [.11, .135, .120, .10, .085, .066], [ct, mistura("tronco", "braco" + l, .55), {"braco" + l: 1.0}, mx("braco", "ante", .5), {"ante" + l: 1.0}, mx("ante", "mao", .5)], lambda i, q, z: PELE if i < 3 else lerp(PELE, ESCURO, .4), 7, V(0, 0, 1))
    leque(m(PULSO) * V(1, 0, 1) + V(0, .035, .02), V(.42 * k, 0, 1), .235, .95, 4, {"mao" + l: 1.0}, {"mao" + l: 1.0}, ESCURO, .065)
    P = [m((.22, .40, -.40)), m(QUADRIL), m((.50, .455, -.22)), m(JOELHO)]                     # a coxa gorda
    s.tubo(P, [.15, .205, .195, .125], [ct, mistura("tronco", "coxa" + l, .5), {"coxa" + l: 1.0}, mx("coxa", "canela", .5)], lambda i, q, z: lerp(PELE, CLARA, .4 * (z[1] > .5)) if i < 2 else PELE, 8, V(0, 1, 0), bico=m((.725, .475, .03)))
    P = [m((.67, .43, -.02)), m((.65, .33, -.17)), m((.59, .21, -.33)), m(CALCANHAR)]
    s.tubo(P, [.105, .125, .095, .068], [mx("coxa", "canela", .6), {"canela" + l: 1.0}, {"canela" + l: 1.0}, mx("canela", "pe", .5)], lambda i, q, z: lerp(PELE, ESCURO, .35 + .2 * i), 7, V(0, 0, 1))
    P = [m((.545, .085, -.47)), m((.60, .075, -.30)), m(DEDOS)]
    s.tubo(P, [.058, .066, .062], [mx("canela", "pe", .6), {"pe" + l: 1.0}, mx("pe", "dedos", .5)], ESCURO, 6, V(0, 1, 0))
    leque(m(DEDOS) * V(1, 0, 1) + V(0, .03, -.02), V(.38 * k, 0, 1), .36, .62, 4, {"dedos" + l: 1.0}, mx("pe", "dedos", .6), ESCURO, .068)

if __name__ == "__main__":
    s.grava(Path(__file__).resolve().parents[2] / "assets" / "modelos" / "sapo.glb")
