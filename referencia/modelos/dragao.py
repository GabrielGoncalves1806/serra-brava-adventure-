#!/usr/bin/env python3
"""O dragão da geleira: uma pele só, com esqueleto, escrita ponto a ponto. Gera assets/modelos/dragao.glb. Precisa de numpy.
Uso: python3 referencia/modelos/dragao.py   (sempre sai igual). Mexa aqui, nunca no .glb.
Frente em +Z, em metros, o chão em y = 0; "_e" é a esquerda dele, +X. Em repouso nenhum osso tem giro, só lugar: as poses contam disso (scripts/sistemas/pose_de_dragao.gd).
UV.x = quanto a face brilha sozinha (olho, boca); UV.y = de 0,01 a 1, a altura dela no caminho do fogo, da barriga à boca (0 = não acende)."""
import json, math, struct
from pathlib import Path
import numpy as np

V = lambda *p: np.array(p, float)
acaso = np.random.default_rng(7)
def cor(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
COURO, COSTAS, LADO, VENTRE, VENTRE_E = map(cor, ("#b5402f", "#74262b", "#cc5a38", "#eab468", "#c98a48"))
GELO, GELO_E, NEVE, OSSO, OSSO_E, GARRA = map(cor, ("#c4f1fb", "#63b9dc", "#eef8fc", "#f0e4c8", "#a8957a", "#33262a"))
PELE, PELE_E, OLHO, PRETO, BRASA = map(cor, ("#e07a42", "#9c3a2c", "#ffd83a", "#1a1012", "#ff8f2e"))

# ---------- ossos: nome -> (pai, lugar)
OSSOS = {}
def osso(nome, pai, p): OSSOS[nome] = (pai, V(*p))

# A linha do dorso, da ponta do rabo à nuca: (y, z, meia largura, pra cima, pra baixo)
LINHA = np.array([
 (1.10, -6.05, .035, .035, .035), (.86, -5.45, .085, .085, .08), (.80, -4.75, .13, .13, .125), (.92, -4.05, .175, .18, .17), (1.14, -3.4, .225, .235, .22), (1.42, -2.8, .29, .30, .29),
 (1.70, -2.25, .38, .38, .38), (1.92, -1.72, .50, .47, .48), (2.03, -1.15, .64, .56, .57), (2.02, -.55, .57, .54, .52), (2.03, .05, .68, .58, .72), (2.12, .62, .80, .63, .93),
 (2.28, 1.12, .76, .60, .97), (2.52, 1.50, .55, .50, .70), (2.86, 1.80, .41, .40, .47), (3.24, 1.98, .34, .345, .375), (3.62, 2.07, .30, .31, .32), (3.98, 2.20, .28, .29, .295), (4.27, 2.43, .285, .285, .28), (4.42, 2.72, .31, .28, .26)])
def curva(P, n):  # Catmull-Rom pelos pontos, n por trecho
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); s = []
    for i in range(1, len(Q) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = Q[i - 1:i + 3]; s.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    s.append(Q[-2]); return np.array(s)
def na_linha(s): i = int(np.clip(math.floor(s), 0, len(LINHA) - 2)); C = curva(LINHA, 24); return C[int(round(np.clip(s, 0, len(LINHA) - 1) * 24))]

# as juntas da espinha, pelo lugar delas na LINHA
ESPINHA = [("rabo_8", .9), ("rabo_7", 1.9), ("rabo_6", 2.9), ("rabo_5", 3.8), ("rabo_4", 4.7), ("rabo_3", 5.5), ("rabo_2", 6.3), ("rabo_1", 7.2), ("quadril", 8.1), ("lombo", 9.1), ("costela", 10.1), ("peito", 11.2),
 ("pescoco_1", 12.7), ("pescoco_2", 13.6), ("pescoco_3", 14.4), ("pescoco_4", 15.2), ("pescoco_5", 16.1), ("pescoco_6", 17.1), ("cabeca", 18.5)]
_pai = {"quadril": None, "rabo_1": "quadril", "lombo": "quadril"}
for k, (n, s) in enumerate(ESPINHA):
    if n.startswith("rabo") and n != "rabo_1": _pai[n] = "rabo_%d" % (int(n[-1]) - 1)
    elif k > 9: _pai[n] = ESPINHA[k - 1][0]
for n, s in sorted(ESPINHA, key=lambda e: abs(e[1] - 8.1) if e[1] > 8 else 20 - e[1]):
    y, z = na_linha(s)[:2]; osso(n, _pai[n], (0, y, z))
osso("folego", "peito", (0, 1.95, .75))
CAB = OSSOS["cabeca"][1]
osso("mandibula", "cabeca", CAB + V(0, -.10, .16))
LADOS = (("_e", 1), ("_d", -1))
PATA_F = dict(ombro=(.60, 2.02, .98), cotovelo=(.80, 1.27, .60), pulso=(.82, .40, .84), dedo=(.82, .13, 1.12))
PATA_T = dict(anca=(.50, 1.98, -1.12), joelho=(.76, 1.30, -.60), jarrete=(.76, .62, -1.30), dedo=(.76, .13, -.98))
ASA = dict(raiz=(.44, 2.72, .70), cotovelo=(1.62, 3.05, .22), pulso=(2.98, 3.24, .98))
DEDOS = [V(2.75, .02, -.62), V(2.30, 0, -1.95), V(1.15, -.02, -2.75)]
for l, k in LADOS:
    m = lambda p: V(p[0] * k, p[1], p[2])
    osso("olho" + l, "cabeca", CAB + m((.30, .15, .44))); osso("palpebra" + l, "cabeca", CAB + m((.30, .15, .44))); osso("orelha" + l, "cabeca", CAB + m((.34, .02, .02)))
    osso("braco" + l, "peito", m(PATA_F["ombro"])); osso("ante" + l, "braco" + l, m(PATA_F["cotovelo"])); osso("mao" + l, "ante" + l, m(PATA_F["pulso"])); osso("dedos" + l, "mao" + l, m(PATA_F["dedo"]))
    osso("coxa" + l, "quadril", m(PATA_T["anca"])); osso("canela" + l, "coxa" + l, m(PATA_T["joelho"])); osso("pe" + l, "canela" + l, m(PATA_T["jarrete"])); osso("dedos_pe" + l, "pe" + l, m(PATA_T["dedo"]))
    osso("asa" + l, "peito", m(ASA["raiz"])); osso("asa_ante" + l, "asa" + l, m(ASA["cotovelo"]))
    for i in range(3): osso("asa_dedo%d%s" % (i + 1, l), "asa_ante" + l, m(ASA["pulso"]))
NUM = {n: i for i, n in enumerate(OSSOS)}

# ---------- a pele: triângulos soltos, cada um com a sua normal e a sua cor
tri_p, tri_c, tri_u, tri_w = [], [], [], []
def tri(P, W, c, uv=(0, 0), varia=.05):  # P: 3 pontos; W: 3 dicionários osso -> peso
    P = np.array(P, float)
    if np.linalg.norm(np.cross(P[1] - P[0], P[2] - P[0])) < 1e-9: return
    q = acaso.uniform(-varia, varia); tri_p.append(P); tri_c.append(np.clip(np.asarray(c) * (1 + q), 0, 1)); tri_u.append(uv); tri_w.append(W)
def rede(P, W, pinta, fecha_volta=True, uv=lambda i, k: (0, 0), vira=False, varia=.05):  # P[anel][volta]; pinta(i, k, centro) -> cor
    n = len(P[0])
    for i in range(len(P) - 1):
        for k in range(n if fecha_volta else n - 1):
            j = (k + 1) % n; q = [(i, k), (i, j), (i + 1, j), (i + 1, k)]
            meio = np.mean([P[a][b] for a, b in q], axis=0); c = pinta(i, k, meio)
            d1 = np.linalg.norm(P[i][k] - P[i + 1][j]); d2 = np.linalg.norm(P[i][j] - P[i + 1][k])
            for t in (((0, 1, 2), (0, 2, 3)) if d1 <= d2 else ((0, 1, 3), (1, 2, 3))):
                t = t[::-1] if vira else t
                tri([P[q[a][0]][q[a][1]] for a in t], [W[q[a][0]][q[a][1]] if isinstance(W[q[a][0]], list) else W[q[a][0]] for a in t], c, uv(i, k), varia)
def tampa(P, W, ponta, wp, c, vira=False, uv=(0, 0)):
    for k in range(len(P)):
        a, b = P[k], P[(k + 1) % len(P)]; tri([a, b, ponta] if not vira else [b, a, ponta], [W, W, wp], c, uv)
def quadro(t, cima=V(0, 1, 0)):  # dois eixos em volta de uma direção
    t = t / np.linalg.norm(t); l = np.cross(cima, t)
    if np.linalg.norm(l) < 1e-4: l = np.cross(V(0, 0, 1), t)
    l /= np.linalg.norm(l); return l, np.cross(t, l)
def mistura(a, b, t): t = float(np.clip(t, 0, 1)); return {a: 1 - t, b: t} if a != b else {a: 1.0}
def macio(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def lerp(a, b, t): return a + (b - a) * t
# tubo por uma linha de pontos; raios (lado, frente) em cada um; W = peso de cada anel
def tubo(P, R, W, pinta, n=8, cima=V(0, 1, 0), bico=None, uv=lambda i, k: (0, 0), giro=0., varia=.05, vira=False):
    P = np.asarray(P, float); A = []
    for i, p in enumerate(P):
        l, f = quadro(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)], cima); r = R[i] if np.ndim(R[i]) else (R[i], R[i])
        A.append(np.array([p + l * math.cos(t) * r[0] + f * math.sin(t) * r[1] for t in (np.arange(n) / n * math.tau + giro)]))
    rede(A, W, pinta, uv=uv, varia=varia, vira=vira)
    if bico is not None: tampa(A[-1], W[-1], V(*bico), W[-1], pinta(len(P) - 2, 0, A[-1].mean(axis=0)), vira, uv(len(P) - 2, 0))
    return A

# ---------- tronco, rabo e pescoço: um tubo só
def pesos_da_espinha(s):
    S = [e[1] for e in ESPINHA]; N = [e[0] for e in ESPINHA]   # cada osso manda no trecho que sai dele, pro lado de fora do quadril
    q = N.index("quadril"); centro = []
    for i in range(len(S)):
        if i < q: a, b = (S[i - 1] if i > 0 else 0.0), S[i]
        elif i == q: a, b = S[q - 1], S[q + 1]
        else: a, b = S[i], (S[i + 1] if i + 1 < len(S) else len(LINHA) - 1 + .6)
        centro.append((a + b) / 2)
    if s <= centro[0]: return {N[0]: 1.0}
    for i in range(len(S) - 1):
        if s <= centro[i + 1]: return mistura(N[i], N[i + 1], macio((s - centro[i]) / (centro[i + 1] - centro[i])))
    return {N[-1]: 1.0}
N_VOLTA = 14
S = np.concatenate([np.arange(0, 6, .5), np.arange(6, 13, .5), np.arange(13, 19.01, .5)])
C = curva(LINHA, 24)
aneis, pesos, linhas = [], [], []
for i, s in enumerate(S):
    y, z, w, u, d = C[int(round(s * 24))]; a = C[max(int(round(s * 24)) - 6, 0)]; b = C[min(int(round(s * 24)) + 6, len(C) - 1)]
    t = V(0, b[0] - a[0], b[1] - a[1]); t /= np.linalg.norm(t); cima = V(0, t[2], -t[1]); anel, pw = [], []
    for k in range(N_VOLTA):
        g = math.tau * k / N_VOLTA + math.pi / 2; cs, sn = math.cos(g), math.sin(g)
        x = math.copysign(abs(cs) ** .92, cs) * w; v = (u if sn > 0 else d) * math.copysign(abs(sn) ** .95, sn)
        if k == 0: v *= 1.07                                                                       # a quina do dorso
        if sn < -.55 and 7 < s: v *= 1.0 + (.055 if i % 2 else 0) * (1 if s < 18 else 0)              # as placas da barriga, em degrau
        p = V(x, y, z) + cima * v
        for ombro, r, forca in ((V(.66, 2.18, .95), .52, .15), (V(.58, 2.12, -1.12), .55, .15)):         # o músculo do ombro e o da anca
            q = V(abs(p[0]), p[1], p[2]); dist = np.linalg.norm(q - ombro)
            if dist < r: p[0] += math.copysign(forca * macio(1 - dist / r), p[0]) if abs(p[0]) > .05 else 0
        anel.append(p); peso = dict(pesos_da_espinha(s))
        if sn < .2 and 9.3 < s < 13.2:                                                              # o fôlego enche a barriga e o peito
            f = .85 * macio((.2 - sn) / .9) * macio((s - 9.3) / 1.2) * macio((13.2 - s) / 1.2); peso = {**{o: q * (1 - f) for o, q in peso.items()}, "folego": f}
        pw.append(peso)
    aneis.append(np.array(anel)); pesos.append(pw)
def cor_do_corpo(i, k, m):
    s = (S[i] + S[min(i + 1, len(S) - 1)]) / 2; sn = math.sin(math.tau * (k + .5) / N_VOLTA + math.pi / 2)
    if sn < -.62: return VENTRE if i % 2 else lerp(VENTRE, VENTRE_E, .55)
    if sn < -.35: return lerp(VENTRE_E, LADO, .55)
    c = lerp(LADO, COURO, macio((sn + .35) / .7)); c = lerp(c, COSTAS, macio((sn - .35) / .6)); c = lerp(c, COSTAS, .55 * macio((3.5 - s) / 3.5))
    if sn > .72 and 8.2 < s < 12.6 and acaso.random() < .5: c = lerp(c, NEVE, .85)                         # neve que não derreteu
    return c
def fogo_no_corpo(i, k):
    s = S[i]; sn = math.sin(math.tau * (k + .5) / N_VOLTA + math.pi / 2)
    return (0, float(np.clip((s - 10) / 9, .01, 1))) if sn < -.35 and s >= 10 else (0, 0)
rede(aneis, pesos, cor_do_corpo, uv=fogo_no_corpo)
tampa(aneis[0], pesos[0][0], aneis[0].mean(axis=0) - V(0, -.02, .05), {"rabo_8": 1.0}, COSTAS, vira=True)

# ---------- cristais no dorso, da nuca ao rabo, e a maça de gelo da ponta
def cristal(p, dire, alto, r, w, torto=0.):
    dire = dire / np.linalg.norm(dire); l, f = quadro(dire, V(0, 0, 1)); g = np.arange(5) / 5 * math.tau + torto
    base = np.array([p - dire * .1 + l * math.cos(a) * r + f * math.sin(a) * r * 1.3 for a in g]); meio = np.array([p + dire * alto * .5 + l * math.cos(a + .2) * r * .86 + f * math.sin(a + .2) * r for a in g])
    rede([base, meio], [w, w], lambda i, k, m: lerp(GELO, GELO_E, (.75, .15, .5, .9, .3)[k]), varia=.03)
    tampa(meio, w, p + dire * alto, w, lerp(GELO, NEVE, .4))
def dorso(s): y, z, w, u, d = na_linha(s); a, b = na_linha(s - .3), na_linha(s + .3); t = V(0, b[0] - a[0], b[1] - a[1]); t /= np.linalg.norm(t); c = V(0, t[2], -t[1]); return V(0, y, z) + c * u, c, t
for j, s in enumerate(np.concatenate([np.arange(17.4, 12.9, -.72), np.arange(12.3, 7.2, -.56), np.arange(6.7, 1.1, -.62)])):
    p, c, t = dorso(s); perto = math.exp(-((s - 11.6) / 2.6) ** 2); alto = .20 + .62 * perto + .10 * macio((s - 13) / 3); w = pesos_da_espinha(s)
    cristal(p, c - t * .55, alto, .07 + .10 * perto + .02 * (s > 13), w, j * .7)
    if perto > .45:
        for k in (1, -1): cristal(p + V(.20 * k, -.05, .05), c - t * .5 + V(.42 * k, 0, 0), alto * (.62 if j % 2 else .48), .09, w, j)
for d, a, r in ((V(0, .25, -1), .85, .15), (V(.8, .2, -.75), .5, .1), (V(-.8, .2, -.75), .5, .1), (V(0, 1, -.35), .42, .1), (V(0, -.8, -.6), .34, .085), (V(.6, .75, -.2), .3, .08), (V(-.6, .75, -.2), .3, .08)):
    cristal(V(0, 1.07, -5.95), d, a, r, {"rabo_8": 1.0}, a * 5)

# ---------- cabeça
def cab(x, y, z): return CAB + V(x, y - .06 * z, z)
K = [(-.24, .25, .22, .22), (-.02, .36, .33, .25), (.20, .42, .37, .22), (.42, .40, .345, .19), (.62, .315, .27, .165), (.84, .245, .20, .145), (1.06, .225, .175, .13), (1.26, .235, .185, .125), (1.42, .19, .15, .11), (1.50, .10, .08, .07)]
def anel_da_cabeca(z, w, u, d, n=12):
    r = []
    for k in range(n):
        g = math.tau * k / n + math.pi / 2; cs, sn = math.cos(g), math.sin(g); x = math.copysign(abs(cs) ** .85, cs) * w; v = (u if sn > 0 else d) * math.copysign(abs(sn) ** .85, sn)
        if .1 < sn < .75 and .1 < z < .6: x *= .90                       # a cova do olho
        r.append(cab(x, v, z))
    return np.array(r)
H = [anel_da_cabeca(*q) for q in K]; wc = {"cabeca": 1.0}
def cor_da_cabeca(i, k, m):
    sn = math.sin(math.tau * (k + .5) / 12 + math.pi / 2); c = lerp(LADO, COURO, macio((sn + .5) / .8)); c = lerp(c, COSTAS, macio((sn - .3) / .7) * .8)
    return lerp(c, NEVE, .8) if sn > .8 and i < 3 else c
rede(H, [wc] * len(H), cor_da_cabeca); tampa(H[-1], wc, cab(0, 0, 1.53), wc, COSTAS)
tampa(H[0], wc, cab(0, 0, -.3), wc, COURO, vira=True)
def placa(pts, w, c, uv=(0, 0)):  # leque fino, dos dois lados
    m = np.mean(pts, axis=0)
    for a in range(len(pts)): b = (a + 1) % len(pts); tri([pts[a], pts[b], m], [w] * 3, c, uv, .02); tri([pts[b], pts[a], m], [w] * 3, c, uv, .02)
placa([cab(x, -.155 + .02 * abs(x), z) for x, z in ((-.26, .15), (-.24, .6), (-.17, 1.0), (-.14, 1.36), (.14, 1.36), (.17, 1.0), (.24, .6), (.26, .15))], wc, lerp(BRASA, PRETO, .35), (.75, 1))
for l, k in LADOS:
    m = lambda x, y, z: cab(x * k, y, z); vi = k < 0
    # sobrancelha grossa, narina, bochecha
    tubo([m(.20, .33, .10), m(.31, .335, .28), m(.37, .30, .46), m(.33, .225, .64), m(.25, .17, .78)], [.05, (.085, .07), (.09, .075), (.07, .055), .025], [wc] * 5, lambda i, q, c: COSTAS, 6)
    tubo([m(.12, .12, 1.16), m(.155, .165, 1.28), m(.13, .13, 1.41)], [.03, (.06, .05), .03], [wc] * 3, lambda i, q, c: lerp(COURO, COSTAS, .6), 5)
    # chifre grande, com anéis
    P = curva([m(.22, .28, -.02), m(.36, .52, -.34), m(.47, .74, -.76), m(.47, 1.02, -1.16), m(.36, 1.34, -1.38)], 3); r = np.linspace(.135, .03, len(P)) * [1.0 if i % 2 else 1.13 for i in range(len(P))]
    tubo(P, r, [wc] * len(P), lambda i, q, c: lerp(OSSO_E, OSSO, macio(i / 8)) * (1 if i % 2 else .9), 7, bico=P[-1] + (P[-1] - P[-2]) * .8)
    for a, b, c, g in (((.33, -.02, .0), (.52, -.03, -.22), (.62, .04, -.46), .06), ((.34, -.13, .14), (.49, -.19, -.02), (.57, -.18, -.2), .045)): tubo([m(*a), m(*b), m(*c)], [g, g * .7, g * .3], [wc] * 3, lambda i, q, c: OSSO, 5, bico=m(*c) + (m(*c) - m(*b)) * .4)
    # orelha de pele, em leque
    wo = {"orelha" + l: 1.0}; raiz = [m(.33, .10, .04), m(.34, .02, .03), m(.33, -.07, .06)]; pon = [m(.62, .34, -.42), m(.78, .12, -.40), m(.68, -.12, -.30)]
    for i in range(3): tubo([raiz[i], lerp(raiz[i], pon[i], .55) + V(0, .02, 0), pon[i]], [.03, .02, .006], [wc, wo, wo], lambda i, q, c: COSTAS, 4)
    for i in range(2):
        a, b, c, d = raiz[i], pon[i], lerp(pon[i], pon[i + 1], .5) * .78 + lerp(raiz[i], raiz[i + 1], .5) * .22, pon[i + 1]
        for t, w in (((raiz[i], b, c), (wc, wo, wo)), ((raiz[i], c, raiz[i + 1]), (wc, wo, wc)), ((raiz[i + 1], c, d), (wc, wo, wo))): tri(t, w, PELE, varia=.06); tri(t[::-1], w[::-1], PELE, varia=.06)
    # olho: bola, fenda e pálpebra
    o = OSSOS["olho" + l][1]; we, wp = {"olho" + l: 1.0}, {"palpebra" + l: 1.0}; fora = V(k * .86, .12, .5); fora /= np.linalg.norm(fora); el, ef = quadro(fora)
    def calota(r, a0, a1, w, c, n=9, m2=4, uv=(0, 0), eixo=fora, centro=o):
        ex, ey = quadro(eixo); A = [np.array([centro + r * (eixo * math.cos(a) + (ex * math.cos(t) + ey * math.sin(t)) * math.sin(a)) for t in np.arange(n) / n * math.tau]) for a in np.linspace(a0, a1, m2)]
        rede(A, [w] * m2, lambda i, q, z: c, uv=lambda i, q: uv, varia=.02, vira=True)
    calota(.135, .03, 1.75, we, OLHO, uv=(.55, 0)); fr = o + fora * .133
    placa([fr + ef * .085 + fora * -.012, fr + el * .024 + fora * .008, fr - ef * .085 + fora * -.012, fr - el * .024 + fora * .008], we, PRETO)
    calota(.152, .02, 1.45, wp, COSTAS, 8, 4, eixo=V(0, 1, -.15) / np.linalg.norm(V(0, 1, -.15)))
    for z, x, t in ((.62, .235, .10), (.78, .205, .16), (.93, .175, .10), (1.08, .165, .12), (1.22, .16, .19), (1.36, .10, .11)):
        p = m(x, -.115, z); tubo([p, p + V(.01 * k, -t * .6, .015)], [.036, .022], [wc] * 2, lambda i, q, c: OSSO, 4, bico=p + V(0, -t, .035), vira=False)
# queixo
wj = {"mandibula": 1.0}
J = [(.02, .27, .02, .17), (.25, .30, .02, .20), (.5, .255, .015, .165), (.78, .195, .015, .13), (1.05, .165, .015, .11), (1.24, .13, .015, .09), (1.36, .06, .01, .05)]
Q = [np.array([CAB + V(x * w, (-.175 + (u if y > 0 else -d) * abs(y)) - .06 * z, z) for x, y in ((1, .3), (.62, 1), (0, 1), (-.62, 1), (-1, .3), (-.82, -.6), (-.35, -1), (.35, -1), (.82, -.6))]) for z, w, u, d in J]
rede(Q, [mistura("cabeca", "mandibula", .35 + i) for i in range(len(Q))], lambda i, k, m: COURO if k in (4, 8, 0, 3) else (VENTRE if i % 2 else lerp(VENTRE, VENTRE_E, .5)) if k in (5, 6, 7) else lerp(BRASA, PRETO, .35), uv=lambda i, k: (.75, 1) if k in (1, 2) else (0, .97) if k in (5, 6, 7) else (0, 0), vira=False)
tampa(Q[-1], wj, CAB + V(0, -.27, 1.4), wj, COURO)
tubo([CAB + V(0, -.165, .2), CAB + V(0, -.165, .6), CAB + V(0, -.19, 1.0), CAB + V(0, -.20, 1.2)], [(.10, .03), (.11, .035), (.08, .025), (.02, .01)], [wj] * 4, lambda i, k, m: cor("#d8503a"), 6, uv=lambda i, k: (.35, 1))
for l, k in LADOS:
    for z, x, t in ((.70, .20, .09), (.88, .17, .13), (1.05, .15, .09), (1.2, .115, .15)):
        p = CAB + V(x * k, -.165 - .06 * z, z); tubo([p, p + V(0, t * .6, .01)], [.032, .02], [wj] * 2, lambda i, q, c: OSSO, 4, bico=p + V(0, t, .02))
    tubo([CAB + V(.16 * k, -.33, .42), CAB + V(.21 * k, -.46, .28), CAB + V(.20 * k, -.55, .08)], [.05, .035, .015], [wj] * 3, lambda i, q, c: OSSO, 4, bico=CAB + V(.18 * k, -.58, -.02))

# ---------- pernas
def membro(pontos, raios, juntas, nomes, k, pinta, n=9, larga=.17):  # juntas = em que ponto da linha (0 a 1) cada osso começa
    P = curva([V(p[0] * k, p[1], p[2]) for p in pontos], 3); R = curva(raios, 3); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); W = []
    J = [d[np.argmin(np.linalg.norm(P - OSSOS[o][1], axis=1))] for o in nomes[1:]] if juntas is None else juntas
    for i in range(len(P)):
        w = {nomes[0]: 1.0}
        for o, j in zip(nomes[1:], J):
            t = macio((d[i] - j + larga) / (2 * larga)); w = {q: v * (1 - t) for q, v in w.items()}; w[o] = w.get(o, 0) + t
        W.append({q: v for q, v in w.items() if v > .001})
    tubo(P, R, W, pinta, n, V(0, 0, 1))
    return P
def pata(p, wm, wd, k, tam, atras):
    dedos = [(-.62, .92), (0, 1.06), (.62, .92)]
    A = [np.array([p + V(x * tam * .5, y, z * tam) for x, y, z in ((1, .01, a), (.92, h * .75, a), (0, h, a), (-.92, h * .75, a), (-1, .01, a))]) * 1.0 for a, h in ((-.34, .17), (-.05, .245), (.28, .19))]
    rede(A, [wm, wm, wd], lambda i, q, m: lerp(COSTAS, GARRA, .35)); tampa(A[0], wm, p + V(0, .05, -.42 * tam), wm, lerp(COSTAS, GARRA, .4), vira=True); tampa(A[2], wd, p + V(0, .08, .36 * tam), wd, lerp(COSTAS, GARRA, .4))
    for x, c in dedos:
        b = p + V(x * tam * .42 * 1.0, .10, .22 * tam); f = V(x * .30, 0, c); f /= np.linalg.norm(f); L = tam * .62
        P = [b, b + f * L * .38 + V(0, .075, 0), b + f * L * .74 + V(0, .015, 0)]
        tubo(P, [.085 * tam / .6, .078 * tam / .6, .055 * tam / .6], [mistura(list(wm)[0], list(wd)[0], .6), wd, wd], lambda i, q, m: lerp(COSTAS, GARRA, .25 + .2 * i), 6)
        g = P[-1]; tubo([g, g + f * L * .22 + V(0, -.015, 0)], [.052, .034], [wd] * 2, lambda i, q, m: GARRA, 5, bico=(g + f * L * .46) * V(1, 0, 1) + V(0, .012, 0), varia=.02)
    e = p + V(0, .1, -.3 * tam); tubo([e, e + V(0, .02, -.12)], [.05, .035], [wm] * 2, lambda i, q, m: GARRA, 5, bico=e + V(0, -.08, -.25), varia=.02)
def cor_da_perna(n):
    def f(i, k, m): t = i / n; c = lerp(COURO, LADO, .35 if k in (0, 1, 8) else 0); return lerp(c, lerp(COSTAS, GARRA, .3), macio((t - .35) / .6))
    return f
for l, k in LADOS:
    a, b, c = (V(*PATA_F[q]) for q in ("ombro", "cotovelo", "pulso"))
    membro([a + V(-.10, .22, .06), a + V(.02, -.06, .0), lerp(a, b, .55) + V(.05, 0, -.02), b, lerp(b, c, .3) + V(.02, 0, .03), lerp(b, c, .72), c, c * V(1, .45, 1) + V(0, 0, .06)],
           [(.20, .27), (.30, .40), (.245, .30), (.185, .21), (.19, .225), (.135, .15), (.125, .135), (.15, .17)], None, ["braco" + l, "ante" + l, "mao" + l], k, cor_da_perna(20))
    pata(V(PATA_F["pulso"][0] * k, 0, PATA_F["pulso"][2] + .12), {"mao" + l: 1.0}, {"dedos" + l: 1.0}, k, .62, False)
    a, b, c, d = (V(*PATA_T[q]) for q in ("anca", "joelho", "jarrete", "dedo"))
    membro([a + V(-.06, .24, -.02), a + V(.08, .0, .02), lerp(a, b, .55) + V(.05, 0, .05), b + V(0, .02, .03), lerp(b, c, .35) + V(.01, 0, -.03), lerp(b, c, .75), c, lerp(c, d, .5), d * V(1, 1, 1) + V(0, .05, -.02)],
           [(.18, .30), (.33, .50), (.30, .42), (.205, .25), (.195, .23), (.125, .14), (.115, .125), (.115, .12), (.15, .17)], None, ["coxa" + l, "canela" + l, "pe" + l], k, cor_da_perna(23), larga=.19)
    pata(V(PATA_T["dedo"][0] * k, 0, PATA_T["dedo"][2] - .02), {"pe" + l: 1.0}, {"dedos_pe" + l: 1.0}, k, .68, True)
    tubo([V(PATA_F["cotovelo"][0] * k, 1.30, .46), V(.84 * k, 1.36, .24), V(.85 * k, 1.36, .06)], [.07, .045, .02], [{"ante" + l: 1.0}] * 3, lambda i, q, m: OSSO, 5, bico=V(.85 * k, 1.34, -.06))

# ---------- asas: braço, antebraço, três dedos, e a pele esticada entre eles
def veia(c, t): return lerp(c, PELE_E, t)
for l, k in LADOS:
    m = lambda p: V(p[0] * k, p[1], p[2]); a, b, c = (V(*ASA[q]) for q in ("raiz", "cotovelo", "pulso")); na, nb = "asa" + l, "asa_ante" + l
    membro([a + V(-.16, -.10, -.05), a + V(.06, .02, 0), lerp(a, b, .5) + V(0, .05, .03), b, lerp(b, c, .4) + V(0, .04, -.03), c, c + V(.10, .02, .06)], [(.17, .22), (.17, .20), (.115, .13), (.105, .11), (.09, .10), (.085, .085), (.03, .03)], None, [na, nb], k, lambda i, q, z: lerp(COURO, COSTAS, .3 + .4 * (i / 18)), 7)
    tubo([m(c + V(.02, .05, .06)), m(c + V(.06, .18, .22)), m(c + V(.0, .22, .40))], [.05, .04, .02], [{nb: 1.0}] * 3, lambda i, q, z: OSSO, 5, bico=m(c + V(-.05, .20, .52)))
    D = []
    for i, d in enumerate(DEDOS):
        nome = "asa_dedo%d%s" % (i + 1, l); arco = V(.10, .16, .10) if i == 0 else V(.05, .13, 0); P = curva([c, c + d * .35 + arco * .8, c + d * .72 + arco * .7, c + d], 3); D.append(P)
        tubo([m(p) for p in P], np.linspace(.07, .012, len(P)), [mistura(nb, nome, .25 + j) for j in range(len(P))], lambda j, q, z: COSTAS, 5)
    U = np.linspace(0, 1, 6)
    def ponto(P, u): x = u * (len(P) - 1); i = min(int(x), len(P) - 2); return lerp(P[i], P[i + 1], x - i)
    def pano(borda_a, borda_b, wa, wb, colunas=4, funda=.16, recorte=.20, brilho=0.):
        G, W = [], []
        for u in U:
            g, w = [], []
            for v in np.linspace(0, 1, colunas + 1):
                uu = u * (1 - recorte * math.sin(math.pi * v) * u); p = lerp(ponto(borda_a, uu), ponto(borda_b, uu), v); p = p - V(0, funda * math.sin(math.pi * v) * u, 0)
                qa, qb = wa(uu), wb(uu); r = {}
                for q, x in ((qa, 1 - v), (qb, v)):
                    for o, y in q.items(): r[o] = r.get(o, 0) + x * y
                g.append(m(p)); w.append({o: y for o, y in r.items() if y > .001})
            G.append(np.array(g)); W.append(w)
        tinta = lambda i, q, z: veia(PELE, .15 + .5 * (i / 5) ** 2 + (.18 if q in (0, colunas - 1) else 0))
        rede(G, W, tinta, False, vira=k < 0); rede(G, W, lambda i, q, z: tinta(i, q, z) * .82, False, vira=k > 0)
    dedo = lambda i: (lambda u: mistura(nb, "asa_dedo%d%s" % (i + 1, l), .25 + u * 9))
    pano(D[0], D[1], dedo(0), dedo(1)); pano(D[1], D[2], dedo(1), dedo(2))
    # do terceiro dedo ao flanco: em cima, o antebraço e o braço
    flanco = [a + V(-.05, -.05, -.05), V(.60, 2.42, .1), V(.60, 2.30, -.45), V(.50, 2.22, -1.0)]
    G, W = [], []
    topo = curva([c, lerp(c, b, .5), b, lerp(b, a, .5), a + V(-.04, -.02, -.03)], 2); nt = len(topo)
    for u in U:
        g, w = [], []
        for j in range(nt):
            v = j / (nt - 1); baixo = lerp(ponto(D[2], 1.0), V(*flanco[-1]), v); baixo = lerp(baixo, topo[j], .16 * math.sin(math.pi * v)); p = lerp(topo[j], baixo, u)
            if j == 0: p = ponto(D[2], u)
            if j == nt - 1: p = ponto(np.array(flanco), u)
            p = p - V(0, .05 * math.sin(math.pi * v) * math.sin(math.pi * u * .6), 0)
            wt = mistura(nb, na, macio((v - .38) / .24)); f3 = "asa_dedo3" + l; corpo = mistura("peito", "costela", macio((u - .2) / .5)) if u < .7 else mistura("costela", "lombo", macio((u - .6) / .4)); r = {}
            pd, pc = (1 - v) ** 1.1 * macio(u * 1.6), v ** 3.0 * macio(u * 1.3 + (.9 if j == nt - 1 else 0)); pt = max(0., 1 - pd - pc)
            for q, x in (({f3: 1.0}, pd), (corpo, pc), (wt, pt)):
                for o, y in q.items(): r[o] = r.get(o, 0) + x * y
            g.append(m(p)); s = sum(r.values()); w.append({o: y / s for o, y in r.items() if y / s > .01})
        G.append(np.array(g)); W.append(w)
    tinta = lambda i, q, z: veia(PELE, .12 + .5 * (i / 5) ** 2)
    rede(G, W, tinta, False, vira=k < 0); rede(G, W, lambda i, q, z: tinta(i, q, z) * .82, False, vira=k > 0)

# ---------- escamas soltas no ombro, na anca e nos lados do pescoço
for l, k in LADOS:
    for _ in range(46):
        i = int(acaso.integers(12, len(S) - 3)); q = int(acaso.integers(1, 4)); q = q if k < 0 else N_VOLTA - q - 1; t1, t2 = acaso.uniform(.2, .8, 2)
        a, b = aneis[i][q], aneis[i + 1][q]; c, d = aneis[i][(q + 1) % N_VOLTA], aneis[i + 1][(q + 1) % N_VOLTA]; p = lerp(lerp(a, b, t1), lerp(c, d, t1), t2); nrm = np.cross(b - a, c - a); nrm /= np.linalg.norm(nrm)
        if np.dot(nrm, p - V(0, C[int(S[i] * 24)][0], p[2])) < 0: nrm = -nrm
        tr = b - a; tr /= np.linalg.norm(tr); ld = np.cross(nrm, tr); e = .10 + .05 * acaso.random(); w = pesos_da_espinha(S[i] + t1 * .5); top = p + nrm * .035 - tr * e * .2
        cantos = [p + tr * e, p + ld * e * .6, p - tr * e * 1.1 + nrm * .02, p - ld * e * .6]
        for z in range(4):
            t = [cantos[z], cantos[(z + 1) % 4], top]; t = t if np.dot(np.cross(t[1] - t[0], t[2] - t[0]), nrm) > 0 else t[::-1]; tri(t, [w] * 3, lerp(COSTAS, COURO, acaso.uniform(.1, .7)))

# ---------- o .glb
def grava(destino):
    P = np.array(tri_p, np.float32); n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True)
    pos = P.reshape(-1, 3); nor = np.repeat(n, 3, axis=0).astype(np.float32); c = np.repeat(np.array(tri_c), 3, axis=0); rgba = np.concatenate([c, np.ones((len(c), 1))], axis=1); rgba = (rgba * 255 + .5).astype(np.uint8)
    uv = np.repeat(np.array(tri_u, np.float32), 3, axis=0); jo = np.zeros((len(pos), 4), np.uint8); we = np.zeros((len(pos), 4), np.float32)
    for t, W in enumerate(tri_w):
        for v, w in enumerate(W):
            for j, (o, x) in enumerate(sorted(w.items(), key=lambda q: -q[1])[:4]): jo[t * 3 + v, j] = NUM[o]; we[t * 3 + v, j] = x
    we /= we.sum(axis=1, keepdims=True); we8 = np.floor(we * 255 + .5).astype(int); we8[:, 0] += 255 - we8.sum(axis=1); we8 = we8.astype(np.uint8)  # a soma tem que dar 255
    inv = np.array([np.array([[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [*(-OSSOS[o][1]), 1]], np.float32) for o in OSSOS])
    buf, vistas, acc = b"", [], []
    def poe(a, tipo, comp, alvo=None, lim=False, norma=False):
        nonlocal buf
        b = a.tobytes(); buf += b"\0" * (-len(buf) % 4); vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), **({"target": alvo} if alvo else {})}); buf += b
        acc.append({"bufferView": len(vistas) - 1, "componentType": comp, "count": len(a), "type": tipo, **({"normalized": True} if norma else {}), **({"min": a.min(axis=0).tolist(), "max": a.max(axis=0).tolist()} if lim else {})}); return len(acc) - 1
    at = {"POSITION": poe(pos, "VEC3", 5126, 34962, True), "NORMAL": poe(nor, "VEC3", 5126, 34962), "COLOR_0": poe(rgba, "VEC4", 5121, 34962, norma=True), "TEXCOORD_0": poe(uv, "VEC2", 5126, 34962), "JOINTS_0": poe(jo, "VEC4", 5121, 34962), "WEIGHTS_0": poe(we8, "VEC4", 5121, 34962, norma=True)}
    ibm = poe(inv.reshape(-1, 16), "MAT4", 5126); nos = [{"name": "dragao", "children": [1, 2 + list(OSSOS).index("quadril")]}, {"name": "pele", "mesh": 0, "skin": 0}]
    for o, (pai, p) in OSSOS.items():
        f = [2 + NUM[q] for q, (d, _) in OSSOS.items() if d == o]; nos.append({"name": o, "translation": [float(x) for x in (p - (OSSOS[pai][1] if pai else 0))], **({"children": f} if f else {})})
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": [{"name": "dragao", "primitives": [{"attributes": at, "material": 0}]}], "materials": [{"name": "pele", "pbrMetallicRoughness": {"roughnessFactor": 1, "metallicFactor": 0}}],
         "skins": [{"joints": [2 + i for i in range(len(OSSOS))], "inverseBindMatrices": ibm}], "buffers": [{"byteLength": len(buf)}], "bufferViews": vistas, "accessors": acc}
    j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); buf += b"\0" * (-len(buf) % 4)
    destino.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + buf)
    print(destino.name, len(tri_p), "triângulos,", len(OSSOS), "ossos,", destino.stat().st_size // 1024, "KB; mais baixo", round(float(pos[:, 1].min()), 3))
if __name__ == "__main__":
    meio = np.array([np.mean(t, axis=0) for t in tri_p[:len(S) * 20]]); nn = np.array([np.cross(t[1] - t[0], t[2] - t[0]) for t in tri_p[:len(S) * 20]]); fora = np.sum(nn * (meio - np.stack([np.zeros(len(meio)), np.interp(meio[:, 2], C[:, 1], C[:, 0]), meio[:, 2]], axis=1)), axis=1) > 0
    assert fora.mean() > .8, 'pele do avesso'
    grava(Path(__file__).resolve().parents[2] / "assets" / "modelos" / "dragao.glb")
