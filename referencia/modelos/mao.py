#!/usr/bin/env python3
"""A mão direita da 1ª pessoa (MaoViva), numa pele só: mão, antebraço, e as mangas, cada uma no seu osso (a que não se usa encolhe até sumir).
Escreve assets/modelos/mao.glb, mao_luva.glb (a luva de arqueiro calçada) e mao_garra.glb: python3 referencia/modelos/mao.py
Aberta e reta: os dedos pra -Z, o antebraço pra +Z, a palma virada pra -X, o indicador em cima. O cabo do que ela segura passa pela origem. A esquerda é a mesma, espelhada."""
import math
from pathlib import Path
import numpy as np
from pele_de_tubos import Pele, V, cor, macio, mistura

PELE, UNHA, CAMISA, PUNHO, PELO, PELO_E, GOLA = map(cor, ("#d9a57c", "#e4b791", "#4f6f96", "#3b5573", "#8a5a38", "#6f4529", "#e8d3ae"))
COURO, COURO_E, FIVELA, ACO, PONTA, TAN = map(cor, ("#7d5433", "#4a3221", "#d9b45a", "#8d98a3", "#dfe7ec", "#b98a55"))
# nome: onde o dedo nasce, o comprimento de cada osso, a grossura (meia, na raiz)
DEDOS = {"ind": ((.047, .054, -.022), (.058, .042, .034), .0215), "med": ((.051, .018, -.030), (.062, .046, .035), .0220),
         "ane": ((.049, -.018, -.025), (.058, .043, .034), .0210), "min": ((.043, -.052, -.009), (.047, .034, .030), .0190)}
POLEGAR = [(.030, .034, .082), (.002, .066, .046), (-.016, .082, .004), (-.026, .088, -.036)]  # as juntas e a ponta, em repouso

def anel(z, x, y, rx, ry, n=10, quina=.8, gira=0.):  # volta em torno do braço; quina < 1 = mais quadrada
    t = np.arange(n) / n * math.tau + math.pi / n + gira; c, s = np.cos(t), np.sin(t); p = lambda q: np.sign(q) * np.abs(q) ** quina
    return np.stack([x + rx * p(c), y + ry * p(s), np.full(n, z)], axis=1)

def avesso(b, boca, fundo, osso, c):  # o lado de dentro da manga, que se vê pela boca
    n = len(boca)
    for k in range(n):
        j = (k + 1) % n
        for q in ([boca[k], boca[j], fundo[j]], [boca[k], fundo[j], fundo[k]]): b.tri(q, [{osso: 1.}] * 3, c, np.mean(q, axis=0) * V(3, 3, 1), varia=0)

def mao(nome, calca=None):
    b = Pele(nome, 11); VAR = .018
    b.osso("ante", None, (.030, 0, .125)); b.osso("palma", None, (0, 0, 0))
    for n in ("manga", "casaco", "gola"): b.osso(n, "ante", (.02, 0, .30))
    for d, (p, l, r) in DEDOS.items():
        p = V(*p)
        for k in range(3): b.osso(d + str(k), "palma" if k == 0 else d + str(k - 1), p - V(0, 0, sum(l[:k])))
    for k in range(3): b.osso("pol" + str(k), "palma" if k == 0 else "pol" + str(k - 1), POLEGAR[k])
    pinta_mao = COURO if calca else PELE
    # ---------- o antebraço, o pulso (três quartos da palma) e a palma
    A = [(.52, .020, 0, .056, .060), (.36, .020, 0, .056, .061), (.25, .023, 0, .050, .055), (.175, .028, 0, .041, .047), (.130, .031, 0, .035, .043),
         (.100, .033, -.001, .037, .050), (.062, .037, -.002, .038, .064), (.022, .044, -.001, .032, .072), (-.012, .048, .001, .026, .072), (-.032, .048, .003, .017, .061)]
    R = [anel(*q, quina=.82 if q[0] < .11 else .92) for q in A]
    for q, r in zip(A, R):
        if q[0] < .03: r[:, 2] -= .010 * (1 - (r[:, 1] / .07) ** 2) - .012 * (r[:, 1] < -.03)  # os nós dos dedos em arco
    peso = [mistura("palma", "ante", float(macio((q[0] - .085) / .085))) for q in A]
    ate = .165 if calca else -1  # a luva vai até aqui; dali pra trás é o braço
    b.rede(R, peso, [V(q[1], q[2], q[0]) for q in A], lambda i, k, m: pinta_mao if m[2] < ate else PELE, varia=VAR)
    b.tampa(R[-1], peso[-1], V(.046, .003, -.040), peso[-1], pinta_mao, V(.046, 0, .03), varia=VAR)
    # a almofada do polegar e a da borda, no lado da palma
    b.tubo([(.034, .024, .090), (.016, .034, .064), (.014, .046, .036)], [.012, .029, .023], {"palma": 1.}, pinta_mao, 6, varia=VAR)
    b.tubo([(.036, -.030, .086), (.018, -.042, .056), (.022, -.046, .022)], [.010, .025, .019], {"palma": 1.}, pinta_mao, 6, varia=VAR)
    # ---------- os dedos: a junta é um pouco mais gorda, que é o que sobra quando dobra
    for d, (p, l, r) in DEDOS.items():
        p = V(*p); z = np.cumsum([0, *l]); nu = calca == "luva" and d in ("ind", "med", "ane")
        onde = [-.016, 0, z[1], z[2], z[3] - .012, z[3]]
        grosso = [.95, 1.10, 1.08, 1.0, .86, .50]
        dono = [mistura("palma", d + "0", .3), mistura("palma", d + "0", .72), mistura(d + "0", d + "1", .5), mistura(d + "1", d + "2", .5), {d + "2": 1.}, {d + "2": 1.}]
        b.tubo([p - V(0, 0, q) for q in onde], [(r * g, r * g * .97) for g in grosso], dono, lambda i, k, m, c=(PELE if nu else pinta_mao): PELE if nu and i > 2 else c, 6, V(1, 0, 0), varia=VAR)
        if not calca or nu:  # a unha, do lado de fora
            q = p - V(-r * .95, 0, z[3] - .017); h = r * .42
            U = [q + V(0, h, .010), q + V(0, -h, .010), q + V(-r * .27, -h * .8, -.011), q + V(-r * .27, h * .8, -.011)]
            for t in ((0, 1, 2), (0, 2, 3)): b.tri([U[i] for i in t], [{d + "2": 1.}] * 3, UNHA, p - V(0, 0, z[3] - .015), varia=0)
    P = [V(*q) for q in POLEGAR]; m = lambda i, t: P[i] + (P[i + 1] - P[i]) * t
    w = [{"palma": 1.}, mistura("palma", "pol0", .6), mistura("pol0", "pol1", .5), mistura("pol1", "pol2", .5), {"pol2": 1.}, {"pol2": 1.}]
    b.tubo([m(0, -.25), P[0], P[1], P[2], m(2, .70), P[3]], [.024, .029, .0285, .0265, .0225, .013], w, pinta_mao, 6, V(1, 0, 0), varia=VAR)
    if not calca:
        e = (P[3] - P[2]) / np.linalg.norm(P[3] - P[2]); f = V(.15, 1, 0); f -= e * f.dot(e); f /= np.linalg.norm(f); s = np.cross(e, f); q = m(2, .62) + f * .0215
        U = [q - e * .013 + s * .011, q - e * .013 - s * .011, q + e * .012 - s * .009 - f * .004, q + e * .012 + s * .009 - f * .004]
        for t in ((0, 1, 2), (0, 2, 3)): b.tri([U[i] for i in t], [{"pol2": 1.}] * 3, UNHA, m(2, .5), varia=0)
    # ---------- as mangas: a da camisa, dobrada no punho; a do casaco, com a barra de pelo
    def manga(osso, voltas, pinta, n=10):
        R = [anel(z, x, 0, rx, ry, n, .9, g) for z, x, rx, ry, g in voltas]
        b.rede(R, [{osso: 1.}] * len(R), [V(v[1], 0, v[0] + 1e-4) for v in voltas], pinta, varia=.03)
        avesso(b, R[1], R[1] * V(.62, .62, 1) + V(voltas[0][1] * .38, 0, .06), osso, pinta(0, 1, None) * .62)
    manga("manga", [(.190, .022, .064, .069, 0), (.186, .022, .068, .073, 0), (.192, .021, .076, .081, 0), (.262, .020, .080, .085, 0), (.272, .020, .072, .077, 0), (.42, .020, .074, .079, .1), (.52, .020, .082, .087, .2), (.62, .02, .078, .083, .1), (.98, .020, .094, .100, 0)],
          lambda i, k, m: PUNHO if i < 4 else CAMISA)
    manga("casaco", [(.19, .022, .060, .064, 0), (.20, .021, .082, .088, 0), (.34, .020, .088, .094, .15), (.50, .02, .094, .100, 0), (.98, .020, .104, .110, 0)], lambda i, k, m: PELO_E if k % 5 == 2 else PELO)
    n = 14; G = [anel(z, .022, 0, rx, ry, n, .9) for z, rx, ry in ((.215, .050, .054), (.166, .066, .071), (.160, .080, .086), (.205, .093, .099), (.246, .082, .088))]
    for i, r in enumerate(G): r[:, 2] += np.where(np.arange(n) % 2, .008, -.006) * (0, 1, 1, .9, 0)[i]
    b.rede(G[1:], [{"gola": 1.}] * 4, [V(.022, 0, z) for z in (.20, .19, .205, .22)], lambda i, k, m: GOLA, varia=.05)
    avesso(b, G[1], G[0], "gola", GOLA * .66)
    # ---------- a borda da luva, e as garras de aço por cima dos dedos
    if calca:
        b.tubo([(.028, 0, z) for z in (.146, .150, .180, .184)], [(.040, .046), (.054, .060), (.058, .064), (.044, .050)], mistura("palma", "ante", .9), COURO_E, 10, varia=.02)
    if calca == "luva":  # o escudo do antebraço, com a ponta dourada
        for z0, z1, c, h, x in ((.185, .345, COURO_E, .044, .082), (.205, .30, FIVELA, .018, .088)):
            U = [V(x, 0, z0), V(x, h, (z0 + z1) / 2 - .02), V(x, h * .8, z1), V(x, -h * .8, z1), V(x, -h, (z0 + z1) / 2 - .02)]
            for t in ((0, 1, 2), (0, 2, 3), (0, 3, 4)): b.tri([U[i] for i in t], [{"ante": 1.}] * 3, c, V(0, 0, .26))
            for i in range(5): j = (i + 1) % 5; b.tri([U[i], U[j], U[j] * V(.7, 1, 1)], [{"ante": 1.}] * 3, c, V(0, 0, .26)); b.tri([U[i], U[j] * V(.7, 1, 1), U[i] * V(.7, 1, 1)], [{"ante": 1.}] * 3, c, V(0, 0, .26))
    if calca == "garra":  # a chapa nas costas da mão, e três unhas que saem dela por cima dos nós
        b.tubo([(.070, 0, .060), (.080, 0, .030), (.078, 0, -.012)], [(.008, .048), (.012, .056), (.010, .052)], {"palma": 1.}, ACO, 8, V(0, 1, 0), varia=.03)
        for y in (.034, 0., -.034):
            b.tubo([(.080, y, .010), (.090, y, -.045), (.084, y * 1.06, -.100)], [(.012, .010), (.011, .009), (.007, .006)], {"palma": 1.}, ACO, 4, V(0, 1, 0), bico=(.052, y * 1.12, -.165), varia=.04)
    b.grava(Path(__file__).resolve().parents[2] / "assets/modelos" / (nome + ".glb"))

for nome, calca in (("mao", None), ("mao_luva", "luva"), ("mao_garra", "garra")): mao(nome, calca)

if __name__ == "__main__":  # quanto cada dedo dobra pra fechar num cabo de raio `cabo`, deitado `deita` graus na palma: os números de MaoViva.FECHADA
    cabo, deita = .027, 25
    for d, (p, l, r) in DEDOS.items():
        c = np.array([0, -math.tan(math.radians(deita)) * p[1]]); k = np.array([p[0], p[2]]); a, s = 0., []
        for comp in l:
            melhor = min((abs(min(np.linalg.norm(k + np.array([-math.sin(a + q), -math.cos(a + q)]) * comp * t - c) for t in (.3, .5, .7, .9)) - cabo - r * .9), q) for q in np.radians(np.arange(5, 106, 1)))[1]
            a += melhor; s.append(round(math.degrees(melhor))); k = k + np.array([-math.sin(a), -math.cos(a)]) * comp
        print(d, s)
