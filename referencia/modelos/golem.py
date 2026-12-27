#!/usr/bin/env python3
# O golem (M19), numa pele só, com as cores do de antes. Pedra não dobra: cada uma é inteira de um osso, e encosta na vizinha. Escreve assets/modelos/golem.glb: python3 referencia/modelos/golem.py
import random
from math import cos, sin, tau
from pele import ponto, face, liga, tampa, caixinha, grava, OSSOS, CORES, ACESOS

CORES.update(rocha="#8d8b86", clara="#a5a29b", escura="#66645f", musgo="#6f8a3a", fresta="#ffa63f", olho="#ffd257", preto="#221d1c")
ACESOS.update(fresta=6, olho=6)   # passa do branco: é o que faz o halo
O = OSSOS
O.update({"quadril": (None, (0, .50, 0)), "cintura": ("quadril", (0, .72, 0)), "peito": ("cintura", (0, .98, -.04)), "pescoco": ("peito", (0, 1.22, .14)), "cabeca": ("pescoco", (0, 1.32, .26)), "mandibula": ("cabeca", (0, 1.27, .20)),
    "olhos": ("cabeca", (0, 1.335, .50)), "fresta": ("peito", (0, .93, .46))})
for l, s in (("e", 1), ("d", -1)):
    O["braco_" + l] = ("peito", (s * .58, 1.22, -.02)); O["ante_" + l] = ("braco_" + l, (s * .66, .87, 0)); O["mao_" + l] = ("ante_" + l, (s * .67, .47, .02))
    O["coxa_" + l] = ("quadril", (s * .24, .47, 0)); O["canela_" + l] = ("coxa_" + l, (s * .25, .28, .05)); O["pe_" + l] = ("canela_" + l, (s * .25, .13, -.03)); O["dedos_" + l] = ("pe_" + l, (s * .25, .05, .12))
O["pedra"] = ("mao_d", (-.67, .30, .05))
# ---------- uma pedra: quatro andares de sete pontos, torta, mais quadrada que redonda. topo = a cor de cima
def pedra(c, r, osso, m, semente, topo=None, fino=.62, n=7, quina=.55):
    a = random.Random(semente); torto = a.random() * tau; rs = []
    for y, g in ((-.95, fino + .06), (-.38, 1.0), (.36, .97), (.95, fino)):
        volta = []
        for k in range(n):
            t = torto + tau * (k + a.uniform(-.22, .22)) / n; x, z = cos(t), sin(t); q = 1 / max(abs(x), abs(z)) ** quina; g2 = g * a.uniform(.92, 1.07)
            volta.append(ponto(c[0] + r[0] * x * q * g2 * .93, c[1] + r[1] * (y + a.uniform(-.09, .09)), c[2] + r[2] * z * q * g2 * .93, osso))
        rs.append(volta)
    for i, (p, q) in enumerate(zip(rs, rs[1:])): liga(p, q, topo if topo and i == 2 else m)
    tampa(rs[0], m, False); tampa(rs[-1], topo or m)
# ---------- tronco
pedra((0, .52, 0), (.44, .18, .34), "quadril", "escura", 3, quina=.8)
pedra((0, .77, .0), (.57, .22, .43), "cintura", "rocha", 8, fino=.80, quina=.9)
pedra((0, 1.12, -.07), (.63, .42, .48), "peito", "rocha", 21, fino=.84, n=8, quina=.95)
pedra((-.10, 1.38, -.22), (.40, .22, .29), "peito", "rocha", 5, topo="musgo", fino=.66)
pedra((.30, 1.33, -.18), (.22, .17, .22), "peito", "clara", 6)
pedra((0, .93, .32), (.31, .22, .15), "peito", "clara", 12, fino=.70)
def risco(ps, z0):  # a rachadura acesa: um fio que acompanha a curva da placa
    fundo = lambda y: z0 - .050 * ((y - .93) / .16) ** 2
    for (x0, y0), (x1, y1), w0, w1 in ps:
        dx, dy = x1 - x0, y1 - y0; t = (dx * dx + dy * dy) ** .5; ux, uy = -dy / t, dx / t
        a, b = [[ponto(x + ux * w, y + uy * w, fundo(y) - .05, "fresta"), ponto(x - ux * w, y - uy * w, fundo(y) - .05, "fresta"), ponto(x, y, fundo(y) + .030, "fresta")] for x, y, w in ((x0, y0, w0), (x1, y1, w1))]
        for k in range(3): face("fresta", a[k], b[k], b[(k + 1) % 3], a[(k + 1) % 3])
        face("fresta", *a[::-1]); face("fresta", *b)
risco([((-.02, .79), (.02, .90), .018, .042), ((.02, .90), (-.03, 1.00), .042, .036), ((-.03, 1.00), (.01, 1.09), .036, .012), ((.02, .92), (.14, 1.00), .032, .011), ((-.02, .98), (-.12, .92), .028, .010)], .458)
# ---------- cabeça: testa pesada, olho lá no fundo, queixo solto
pedra((0, 1.41, .24), (.25, .16, .22), "cabeca", "clara", 31, fino=.68)
pedra((0, 1.455, .40), (.29, .075, .15), "cabeca", "escura", 14, fino=.80)
caixinha("preto", "cabeca", [(-.21, 1.24, .30), (.21, 1.24, .30), (.21, 1.42, .30), (-.21, 1.42, .30), (-.19, 1.26, .455), (.19, 1.26, .455), (.19, 1.41, .455), (-.19, 1.41, .455)])
pedra((0, 1.205, .33), (.235, .085, .185), "mandibula", "rocha", 17, fino=.74)
for x, y in ((-.07, 1.275), (.09, 1.27)): pedra((x, y, .455), (.032, .040, .028), "mandibula", "clara", 40 + int(x * 100), n=5)
for s in (1, -1):
    a = [ponto(s * x, y, .452, "olhos") for x, y in ((.038, 1.292), (.160, 1.298), (.166, 1.382), (.044, 1.368))]; b = [ponto(s * x, y, .492, "olhos") for x, y in ((.050, 1.303), (.148, 1.309), (.153, 1.371), (.055, 1.358))]
    liga(a, b, "olho"); tampa(b, "olho"); tampa(a, "olho", False)
# ---------- braços: ombro, um pescocinho de pedra, e o antebraço enorme com o punho
for l, s in (("e", 1), ("d", -1)):
    br, an, ma = "braco_" + l, "ante_" + l, "mao_" + l; k = 50 if s > 0 else 80
    pedra((s * .62, 1.29, -.02), (.25, .20, .24), br, "clara", k + 1); pedra((s * .66, 1.02, 0), (.135, .19, .135), br, "escura", k + 2)
    pedra((s * .67, .70, .01), (.205, .20, .215), an, "rocha", k + 3, fino=.74); pedra((s * .845, .70, .01), (.070, .165, .155), an, "clara", k + 4)
    pedra((s * .67, .36, .03), (.225, .175, .225), ma, "rocha", k + 5, fino=.76)
    for j, z in enumerate((-.12, .03, .18)): pedra((s * .60, .22, z), (.085, .070, .070), ma, "clara", k + 6 + j, n=5)
    # ---------- pernas curtas
    pedra((s * .245, .39, .02), (.185, .135, .200), "coxa_" + l, "escura", k + 10); pedra((s * .25, .215, .01), (.205, .115, .215), "canela_" + l, "rocha", k + 11, fino=.74)
    pedra((s * .25, .075, .0), (.225, .085, .225), "pe_" + l, "escura", k + 12, fino=.72); pedra((s * .25, .060, .19), (.200, .066, .100), "dedos_" + l, "clara", k + 13, n=6)
# a pedra que ele arranca do chão: só aparece na pedrada
pedra((-.67, .17, .09), (.20, .17, .20), "pedra", "escura", 99)

if __name__ == "__main__":
    grava("golem")
