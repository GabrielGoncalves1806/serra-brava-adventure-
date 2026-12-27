#!/usr/bin/env python3
# O ogro da serra (M19), numa pele só, com as cores do de antes: barriga, pinheirinho com neve no ombro, coque com osso, caveira no cinto, uma presa quebrada, porrete de tora. Escreve assets/modelos/ogro.glb: python3 referencia/modelos/ogro.py
import math
from math import cos, sin, tau
from pele import ponto, face, mix, liga, tampa, caixinha, tubo, galho, orelha, grava, V, OSSOS, CORES, ACESOS

CORES.update(pele="#9d5b43", clara="#c8926b", escura="#6f3a2e", nariz="#b85a48", cabelo="#2b2530", osso="#eadfc4", couro="#6a4c34", couro_escuro="#4b3626", pelo="#8f7857", corda="#c2a266", musgo="#6f8a3a", pinho="#2f6a52", neve="#f2f7fb", tora="#6b4a30", miolo="#d8ae78", rocha="#8b929b", olho="#ffc23a", preto="#1c1416", rosa="#a4503f")
ACESOS["olho"] = 5   # passa do branco: é o que faz o halo
P_, C_, E_, N_ = "pele", "clara", "escura", "preto"
O = OSSOS
O.update({"quadril": (None, (0, 1.02, 0)), "cintura": ("quadril", (0, 1.25, 0)), "peito": ("cintura", (0, 1.65, -.05)), "barriga": ("cintura", (0, 1.36, .20)), "pescoco": ("peito", (0, 2.10, .12)), "cabeca": ("pescoco", (0, 2.23, .40)),
    "mandibula": ("cabeca", (0, 2.20, .46)), "olhos": ("cabeca", (0, 2.315, .72)), "testa": ("cabeca", (0, 2.42, .70)), "coque": ("cabeca", (0, 2.56, .41)), "pinheiro": ("peito", (.44, 2.40, -.34))})
for l, s in (("e", 1), ("d", -1)):
    O["orelha_" + l] = ("cabeca", (s * .28, 2.30, .45))
    O["braco_" + l] = ("peito", (s * .80, 2.02, -.08)); O["ante_" + l] = ("braco_" + l, (s * .945, 1.36, -.11)); O["mao_" + l] = ("ante_" + l, (s * .95, .82, -.05))
    O["coxa_" + l] = ("quadril", (s * .38, 1.0, 0)); O["canela_" + l] = ("coxa_" + l, (s * .42, .56, .05)); O["pe_" + l] = ("canela_" + l, (s * .42, .20, -.05)); O["dedos_" + l] = ("pe_" + l, (s * .44, .06, .25))
O["porrete"] = ("mao_d", (-.955, .67, -.02))
# ---------- uma volta deitada, com frente e costas diferentes. k = 0 atrás, n/4 = +X, n/2 = na frente
def volta(y, z, w, tras, frente, peso, n=10, cai=None, x=0):
    r = []
    for k in range(n):
        a = tau * k / n; s, c = sin(a), -cos(a)
        r.append(ponto(x + w * s, y + (cai[k % len(cai)] if cai else 0), z + c * (frente if c > 0 else tras), peso[k] if isinstance(peso, list) else peso))
    return r
def anelao(rs, mats):
    for a, b, m in zip(rs, rs[1:] + rs[:1], mats): liga(a, b, m)
def altura(y):  # de quem é a pele do tronco nesta altura
    for a, b, de, ate in (("quadril", "cintura", 1.0, 1.35), ("cintura", "peito", 1.35, 1.80)):
        if y < ate: return mix(a, b, min(max((y - de) / (ate - de), 0), 1))
    return "peito"
# ---------- tronco: um barril que pende pra frente, todo de pele escura
T = [volta(.80, 0, .30, .26, .28, "quadril"), volta(.95, .02, .64, .50, .58, "quadril"), volta(1.12, .04, .82, .58, .74, mix("quadril", "cintura", .4)), volta(1.33, .05, .90, .63, .74, "cintura"),
    volta(1.56, .03, .91, .66, .70, mix("cintura", "peito", .5)), volta(1.80, -.02, .93, .70, .64, "peito"), volta(2.03, -.08, .95, .72, .60, "peito"), volta(2.24, -.14, .80, .63, .56, "peito"), volta(2.40, -.13, .52, .46, .44, mix("peito", "pescoco", .15)), volta(2.48, -.08, .26, .26, .26, mix("peito", "pescoco", .25))]
for a, b, m in zip(T, T[1:], [E_] + [P_] * 8): liga(a, b, m)
tampa(T[0], E_, False); tampa(T[-1], P_)
# ---------- a pança: uma bola que pula pra frente e cai por cima do cinto. A beira é da pele escura, e a mancha clara é redonda. Vai no osso que balança atrasado
PANCA = [(1.44, .40, .80, .52, .46), (1.40, .66, .775, .52, .50), (1.345, .88, .66, .455, .455), (1.295, 1.03, .47, .335, .335), (1.265, 1.115, .23, .165, .165)]  # y do meio, z, meia largura, pra cima, pra baixo
def fatia(y, z, w, up, dn, peso, n=12): return [ponto(w * sin(tau * k / n), y + cos(tau * k / n) * (up if cos(tau * k / n) > 0 else dn), z, peso) for k in range(n)]
rs = [fatia(*q, mix("cintura", "barriga", .45) if i == 0 else mix("cintura", "barriga", .85) if i == 1 else "barriga") for i, q in enumerate(PANCA)]
for a, b, m in zip(rs, rs[1:], [P_, C_, C_, C_]): liga(a, b, m)
tampa(rs[-1], C_); tampa(rs[0], P_, False)
i = [ponto(x, y, 1.128, "barriga") for x, y in ((-.055, 1.262), (0, 1.300), (.055, 1.262), (0, 1.205))]; face(E_, *i[::-1])
def z_pele(x, y):  # onde a pele da frente está nesta altura e neste lado: (z, é da pança?)
    z = -9; pan = False
    for (y0, z0, w0, u0, d0), (y1, z1, w1, u1, d1) in zip(PANCA, PANCA[1:]):
        for k in range(21):
            q = k / 20; yc, zz, w, u, d = [m0 + (m1 - m0) * q for m0, m1 in ((y0, y1), (z0, z1), (w0, w1), (u0, u1), (d0, d1))]
            if (x / w) ** 2 + ((y - yc) / (u if y > yc else d)) ** 2 <= 1 and zz > z: z = zz; pan = True
    for (y0, zc, w, f), (y1, zd, v, g) in zip(BARRIL, BARRIL[1:]):
        if y0 <= y <= y1:
            q = (y - y0) / (y1 - y0); w = w + (v - w) * q; zt = zc + (zd - zc) * q + (f + (g - f) * q) * max(1 - (x / w) ** 2, 0) ** .5 * .97
            if zt > z: z = zt; pan = False
    return z, pan
BARRIL = [(.95, .02, .64, .58), (1.12, .04, .82, .74), (1.33, .05, .90, .74), (1.56, .03, .91, .70), (1.80, -.02, .93, .64), (2.03, -.08, .95, .60), (2.24, -.14, .80, .56)]
# ---------- tanga de couro: a barra vai com as coxas, menos atrás
def coxas(q0):
    r = []
    for k in range(10):
        s = sin(tau * k / 10); q = q0 * (.4 if k in (0, 1, 9) else 1); lado = "coxa_e" if s > .05 else "coxa_d" if s < -.05 else None
        r.append({"quadril": round(1 - q, 3), lado: q} if lado else {"quadril": round(1 - q, 3), "coxa_e": q / 2, "coxa_d": q / 2})
    return r
cq = mix("quadril", "cintura", .25)
anelao([volta(1.10, .05, .74, .52, .72, cq), volta(1.13, .06, .86, .63, .85, cq), volta(1.02, .06, .85, .62, .84, "quadril"), volta(.80, .04, .86, .66, .84, coxas(.5)), volta(.54, .03, .88, .70, .84, coxas(.85), cai=[0, .13, -.03, .15, .02]), volta(.64, .03, .74, .58, .70, coxas(.85))],
    ["corda", "corda", ["couro", "couro", "couro_escuro", "couro", "couro", "couro", "couro", "couro_escuro", "couro", "couro"], ["couro", "couro_escuro", "couro", "couro", "couro", "couro", "couro", "couro", "couro_escuro", "couro"], "couro_escuro", "couro_escuro"])
# caveira no cinto
cv = "quadril"; a = [ponto(x, .79 + y, .87 + z, cv) for x, y, z in ((-.17, .08, 0), (-.12, .21, 0), (.12, .21, 0), (.17, .08, 0), (.08, -.17, 0), (-.08, -.17, 0))]; b = [ponto(x, .79 + y, .87 + z, cv) for x, y, z in ((-.13, .06, .13), (-.08, .17, .12), (.08, .17, .12), (.13, .06, .13), (.07, -.15, .10), (-.07, -.15, .10))]
liga(a, b, "osso"); tampa(b, "osso"); tampa(a, "osso", False)
for s in (1, -1): face(N_, *[ponto(s * x, .79 + y, z, cv) for x, y, z in ((.022, .045, 1.006), (.060, .015, 1.006), (.105, .055, 1.006), (.062, .105, 1.002))][::s])
face(N_, *[ponto(x, .79 + y, z, cv) for x, y, z in ((-.022, -.055, .993), (.022, -.055, .993), (0, -.005, 1.006))])
# alça de couro atravessada no peito
cs = [(-.74, 2.10, .20)]; sobre = [False]
for x, y in ((-.56, 2.00), (-.34, 1.87), (-.12, 1.73), (.10, 1.59), (.30, 1.46), (.50, 1.34), (.68, 1.24)): z, pan = z_pele(x, y); cs.append((x, y, z + .015)); sobre.append(pan)
cs.append((.90, 1.16, .15)); sobre.append(False); rr = []
for k, (x, y, z) in enumerate(cs):
    p0, p1 = cs[max(k - 1, 0)], cs[min(k + 1, len(cs) - 1)]; d = [p1[j] - p0[j] for j in range(3)]; t = math.hypot(*d); d = [q / t for q in d]; f = [x * .8, 0, z]; t = math.hypot(*f); f = [q / t for q in f]
    l = [d[1] * f[2] - d[2] * f[1], d[2] * f[0] - d[0] * f[2], d[0] * f[1] - d[1] * f[0]]; w = altura(y)
    if sobre[k]: w = "barriga" if abs(x) < .45 and y < 1.70 else mix("cintura", "barriga", .8)
    rr.append([ponto(*[(x, y, z)[j] + l[j] * u + f[j] * v for j in range(3)], w) for u, v in ((-.085, -.06), (.085, -.06), (.080, .035), (-.080, .035))])
for a, b in zip(rr, rr[1:]):
    for k in range(4): face("couro", a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
face("couro", *rr[0][::-1]); face("couro", *rr[-1])
# ---------- o ombro que virou morro: musgo, pedra e um pinheirinho com neve
galho([(.40, 2.22, -.30), (.45, 2.37, -.34), (.47, 2.45, -.35), (.47, 2.475, -.35)], (.46, .36, .20), "peito", "musgo", 8)
galho([(-.10, 2.20, -.50), (-.12, 2.36, -.55), (-.10, 2.50, -.56), (-.06, 2.56, -.54)], (.27, .24, .13), "peito", "rocha", 6)
pw = "pinheiro"; px, py, pz = .47, 2.42, -.36
galho([(px, py, pz), (px + .03, py + .25, pz - .03)], (.05, .04), pw, "tora", 5, bico=False)
for y, h, r, m in ((.13, .30, .28, "pinho"), (.31, .26, .20, "pinho"), (.46, .22, .13, "neve")):
    x = px + y * .12; z = pz - y * .12; galho([(x, py + y - .03, z), (x + .005, py + y + .05, z), (x + h * .12, py + y + h, z - h * .1)], (r, r * .74), pw, m, 7)
# ---------- pescoço e cabeça: baixa e pra frente, de queixo maior que a testa
tubo([(0, 2.17, -.06), (0, 2.20, .14), (0, 2.23, .32), (0, 2.27, .46)], [(.46, .34), (.40, .32), (.32, .26), (.24, .20)], ["peito", mix("peito", "pescoco", .5), mix("pescoco", "cabeca", .5), "cabeca"], [P_, P_, P_], n=8)
H = [volta(2.205, .44, .27, .16, .28, "cabeca", cai=[-.06, -.06, -.05, -.01, 0, 0, 0, -.01, -.05, -.06]), volta(2.27, .44, .325, .21, .32, "cabeca"), volta(2.37, .44, .315, .22, .30, "cabeca"), volta(2.48, .43, .265, .21, .24, "cabeca"), volta(2.56, .41, .17, .15, .15, "cabeca")]
for a, b in zip(H, H[1:]): liga(a, b, P_)
tampa(H[-1], P_); tampa(H[0], N_, False)
J = [[ponto(x, y, z, "mandibula") for x, y, z in q] for q in (
    [(-.27, 2.185, .38), (.27, 2.185, .38), (.21, 2.02, .38), (-.21, 2.02, .38)], [(-.345, 2.19, .56), (.345, 2.19, .56), (.265, 1.94, .55), (-.265, 1.94, .55)],
    [(-.31, 2.185, .74), (.31, 2.185, .74), (.235, 1.92, .72), (-.235, 1.92, .72)], [(-.175, 2.17, .885), (.175, 2.17, .885), (.135, 1.96, .86), (-.135, 1.96, .86)])]
for a, b in zip(J, J[1:]):
    for k, m in enumerate((N_, C_, C_, C_)): face(m, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
face(C_, *J[-1][::-1]); face(P_, *J[0])
caixinha(N_, mix("cabeca", "mandibula", .5), [(-.20, 2.09, .40), (.20, 2.09, .40), (.22, 2.25, .40), (-.22, 2.25, .40), (-.20, 2.09, .58), (.20, 2.09, .58), (.22, 2.25, .58), (-.22, 2.25, .58)])  # o fundo da boca
caixinha("rosa", "mandibula", [(-.11, 2.18, .50), (.11, 2.18, .50), (.12, 2.215, .50), (-.12, 2.215, .50), (-.09, 2.175, .76), (.09, 2.175, .76), (.08, 2.215, .75), (-.08, 2.215, .75)])
galho([(.205, 2.13, .80), (.235, 2.27, .845), (.225, 2.39, .84), (.190, 2.47, .815)], (.062, .056, .036), "mandibula", "osso", 5)  # presa inteira
galho([(-.205, 2.13, .80), (-.230, 2.24, .845), (-.232, 2.285, .845)], (.062, .055, .046), "mandibula", "osso", 5, bico=False)  # e a quebrada
def dente(x, y, z, h, r, w):
    a = [ponto(x - r, y, z - r * .7, w), ponto(x + r, y, z - r * .7, w), ponto(x, y, z + r * .9, w)]; t = ponto(x, y + h, z, w)
    for i, j in ((0, 1), (1, 2), (2, 0)): face("osso", a[i], a[j], t)
    face("osso", *a[::-1])
for x, h in ((-.085, .05), (.02, .055), (.105, .045)): dente(x, 2.16, .85, h, .032, "mandibula")
for x, z in ((-.13, .72), (.12, .725)): dente(x, 2.215, z, -.055, .030, "cabeca")
# testa: um degrau só, que desce em cima do olho
a = [ponto(x, y, z, "testa") for x, y, z in ((-.315, 2.40, .56), (-.315, 2.49, .53), (.315, 2.49, .53), (.315, 2.40, .56))]
b = [ponto(x, y, z, "testa") for x, y, z in ((-.215, 2.365, .775), (-.195, 2.465, .73), (.195, 2.465, .73), (.215, 2.365, .775))]; c1, c2 = ponto(0, 2.335, .815, "testa"), ponto(0, 2.455, .785, "testa")
for q in ((a[0], a[1], b[1], b[0]), (a[1], a[2], b[2], c2, b[1]), (a[2], a[3], b[3], b[2]), (a[3], a[0], b[0], c1, b[3]), (b[0], b[1], c2, c1), (c1, c2, b[2], b[3]), (a[3], a[2], a[1], a[0])): face(E_, *q)
for s in (1, -1):  # olhinho aceso lá no fundo
    em = lambda u, v, f, w="olhos": ponto(s * (.125 + u * .058), 2.318 + v * .040 + u * .012, .730 - u * .030 + f * .05, w); q = lambda m, *i: face(m, *(i if s > 0 else i[::-1])); borda = ((-1, -.1), (-.2, -.9), (.8, -.4), (1, .3), (.1, .9), (-.7, .6))
    cova = [em(u * 1.45, v * 1.5, -.3, "cabeca") for u, v in borda]; globo = [em(u, v, .0) for u, v in borda]; meio = [em(u * .5, v * .5, .35) for u, v in borda]
    for k in range(6): j = (k + 1) % 6; q(E_, cova[k], cova[j], globo[j], globo[k]); q("olho", globo[k], globo[j], meio[j], meio[k])
    q("olho", *meio); q(N_, *[em(u, v, .55) for u, v in ((-.28, 0), (0, -.38), (.24, .02), (0, .38))])
galho([(0, 2.41, .70), (0, 2.35, .80), (0, 2.27, .865), (0, 2.225, .845)], (.060, .092, .105), "cabeca", "nariz", 7)
for s in (1, -1): galho([(s * .05, 2.27, .74), (s * .105, 2.265, .795), (s * .11, 2.255, .845)], (.05, .056), "cabeca", "nariz", 5)
for l, s in (("e", 1), ("d", -1)): orelha(s, "orelha_" + l, P_, "rosa", (.275, 2.30, .45), (.585, 2.43, .36), .095, .055)
aro = []
for k in range(6):
    a = tau * k / 6; aro.append([ponto(.455 + cos(a) * (.050 + f * .016), 2.235 + sin(a) * (.050 + f * .016), .415 + g * .018, "orelha_e") for f, g in ((1, 0), (-.6, .9), (-.6, -.9))])
for k in range(6):
    for j in range(3): face("osso", aro[k][j], aro[(k + 1) % 6][j], aro[(k + 1) % 6][(j + 1) % 3], aro[k][(j + 1) % 3])
# coque, com o osso atravessado
cw = "coque"; K = [volta(2.52, .41, .20, .17, .15, "cabeca", n=8), volta(2.60, .40, .15, .13, .12, cw, n=8), volta(2.665, .385, .075, .07, .07, cw, n=8), volta(2.75, .37, .145, .14, .13, cw, n=8), volta(2.86, .345, .115, .11, .10, cw, n=8)]
for a, b in zip(K, K[1:]): liga(a, b, "cabelo")
t = ponto(.03, 3.00, .27, cw)
for k in range(8): face("cabelo", K[-1][k], t, K[-1][(k + 1) % 8])
tampa(K[0], "cabelo", False)
galho([(-.25, 2.70, .42), (.25, 2.76, .34)], (.028, .028), cw, "osso", 5, bico=False)
for s in (1, -1):
    for d in (.035, -.035): galho([(s * .235, 2.73 + s * .03 + d, .38 - s * .04), (s * .30, 2.73 + s * .037 + d * 1.2, .38 - s * .05)], (.040, .034), cw, "osso", 4, bico=False)
# ---------- braços: ombro de pedra, antebraço mais grosso que o braço
def mao(l, s, fecha):
    w = "mao_" + l; x0, y0, z0 = s * .95, .69, -.01; g = 3.3
    a, b, c = [[ponto(x0 + s * x * g, y0 + y * g, z0 + z * g, w) for x, y, z in q] for q in (((-.034, .046, -.040), (.034, .046, -.040), (.036, .046, .042), (-.034, .046, .044)), ((-.043, .004, -.050), (.043, .004, -.050), (.046, .002, .054), (-.043, .002, .056)), ((-.036, -.038, -.042), (.036, -.038, -.042), (.038, -.040, .048), (-.036, -.040, .050)))]
    for p, q in ((a, b), (b, c)):
        for k in range(4): face(C_, p[k], p[(k + 1) % 4], q[(k + 1) % 4], q[k])
    face(C_, *a[::-1]); face(C_, *c)
    e = lambda x, y, z: (x0 + s * x * g, y0 + y * g, z0 + z * g)
    galho([e(-.028, .014, .034), e(-.052, -.006, .058), e(-.030 if fecha else -.055, -.034, .070)], (.019 * g, .018 * g), w, C_, 5)
    for zz in (-.034, -.001, .032):
        galho([e(.028, -.026, zz), e(.008, -.058, zz + .003), e(-.036, -.040, zz + .005)] if fecha else [e(.006, -.028, zz), e(.013, -.060, zz * 1.15), e(-.004, -.092, zz * 1.25 + .006)], (.0185 * g, .018 * g), w, C_, 5)
for l, s in (("e", 1), ("d", -1)):
    br, an, ma = "braco_" + l, "ante_" + l, "mao_" + l
    tubo([(s * .54, 2.20, -.10), (s * .74, 2.18, -.09), (s * .87, 2.00, -.08), (s * .925, 1.70, -.10), (s * .945, 1.46, -.11), (s * .950, 1.32, -.11), (s * .955, 1.10, -.09), (s * .953, .92, -.06), (s * .950, .78, -.04)],
        [(.24, .30), (.33, .36), (.345, .375), (.275, .30), (.225, .24), (.245, .26), (.295, .305), (.225, .235), (.165, .175)], [mix("peito", br, .15), mix("peito", br, .6), br, br, mix(br, an, .3), mix(br, an, .75), an, an, mix(an, ma, .5)], [P_] * 8, n=8)
    tubo([(s * .954, 1.02, -.075), (s * .954, 1.00, -.075), (s * .952, .85, -.05), (s * .952, .83, -.05)], [(.20, .20), (.285, .295), (.235, .245), (.16, .16)], [an, an, an, an], ["corda" if s < 0 else "couro"] * 3, n=8)
    mao(l, s, l == "d")
# pele de bicho no ombro da arma, com dois espinhos
F = [volta(1.80, -.08, .43, .42, .42, mix("peito", "braco_d", .55), n=8, cai=[0, .13], x=-.90), volta(2.04, -.08, .42, .43, .42, mix("peito", "braco_d", .42), n=8, x=-.86), volta(2.26, -.09, .34, .36, .35, mix("peito", "braco_d", .28), n=8, x=-.76), volta(2.40, -.10, .15, .17, .17, mix("peito", "braco_d", .15), n=8, x=-.66)]
for a, b in zip(F, F[1:]): liga(a, b, "pelo")
tampa(F[-1], "pelo"); tampa(F[0], "pelo", False)
for q, r in (([(-1.02, 2.20, -.02), (-1.17, 2.36, .02), (-1.24, 2.50, .04)], .085), ([(-.86, 2.30, -.26), (-.93, 2.45, -.36), (-.96, 2.56, -.42)], .070)): galho(q, (r, r * .62), mix("peito", "braco_d", .32), "osso", 5)
# ---------- pernas de tronco, pé chato
def pe(l, s):
    w, d = "pe_" + l, "dedos_" + l; x0 = s * .43
    A, B, C, D = [[ponto(x0 + s * x, y, z, q) for x, y, z in ps] for ps, q in ((((-.17, .24, -.24), (.17, .24, -.24), (.20, 0, -.27), (-.20, 0, -.27)), w), (((-.19, .27, .02), (.20, .27, .01), (.245, 0, .02), (-.225, 0, .03)), w), (((-.20, .17, .24), (.215, .17, .22), (.265, 0, .22), (-.235, 0, .25)), mix(w, d, .5)), (((-.185, .12, .35), (.205, .12, .32), (.25, 0, .33), (-.22, 0, .37)), d))]
    for a, b in ((A, B), (B, C), (C, D)):
        for k in range(4): face(C_ if a is not A else P_, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
    face(P_, *A); face(C_, *D[::-1])
    for x, z in ((-.135, .41), (.015, .425), (.165, .385)):
        galho([(x0 + s * x, .075, .30), (x0 + s * x * 1.05, .080, z), (x0 + s * x * 1.05, .055, z + .06)], (.088, .080), d, C_, 5)
        a = [ponto(x0 + s * (x * 1.05 + u), y, zz, d) for u, y, zz in ((-.055, .02, z + .01), (.055, .02, z + .01), (.045, .115, z), (-.045, .115, z))]; t = ponto(x0 + s * x * 1.08, .018, z + .15, d)
        for k in range(4): face("osso", a[k], a[(k + 1) % 4], t)
        face("osso", *a[::-1])
for l, s in (("e", 1), ("d", -1)):
    cx, ca, p = "coxa_" + l, "canela_" + l, "pe_" + l
    tubo([(s * .32, 1.12, 0), (s * .39, .94, .01), (s * .415, .72, .04), (s * .42, .57, .05), (s * .42, .42, .0), (s * .42, .28, -.04), (s * .42, .14, -.05)],
        [(.26, .30), (.335, .37), (.305, .33), (.25, .275), (.275, .29), (.215, .225), (.205, .215)], [mix("quadril", cx, .35), cx, cx, mix(cx, ca, .5), ca, mix(ca, p, .4), p], [P_] * 6, n=8)
    pe(l, s)
# ---------- o porrete: um tronco arrancado, com pedra amarrada. Nasce de pé na mão, e a pose é que vira
w = "porrete"; hx, hy, hz = O[w][1]; e = lambda x, y, z: (hx + x, hy + y, hz + z)
galho([e(0, -.44, 0), e(0, -.30, 0), e(0, .30, 0), e(.03, .86, .02), e(.01, 1.36, .03), e(-.02, 1.68, .02), e(-.02, 1.72, .02)], (.115, .082, .105, .215, .315, .305, .26), w, "tora", 8, bico=False)
galho([e(-.02, 1.70, .02), e(-.02, 1.735, .02)], (.245, .215), w, "miolo", 8, bico=False)
galho([e(.02, 1.00, .02), e(.02, 1.03, .02), e(.02, 1.17, .02), e(.02, 1.20, .02)], (.20, .285, .325, .22), w, "corda", 8, bico=False)
galho([e(0, 1.28, .22), e(0, 1.26, .40), e(.01, 1.24, .50)], (.24, .215, .10), w, "rocha", 6, bico=False); galho([e(-.05, 1.46, -.18), e(-.05, 1.45, -.36), e(-.04, 1.44, -.46)], (.21, .18, .08), w, "rocha", 5, bico=False)
galho([e(.12, .72, 0), e(.27, .83, .01), e(.36, .93, .02)], (.075, .06, .045), w, "tora", 5, bico=False)

if __name__ == "__main__":
    grava("ogro")
