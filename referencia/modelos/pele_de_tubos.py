"""Pra escrever bicho de pele inteira que não é de quatro patas (pra esses, pele.py), com esqueleto, ponto a ponto: a malha de faces retas, o peso dos ossos em cada ponto, e o .glb que o Esqueleto lê (docs/CONTRATOS.md §Esqueleto). Precisa de numpy.
Frente em +Z, em metros, o chão em y = 0; "_e" é a esquerda dele, +X. Em repouso nenhum osso tem giro, só lugar.
UV.x = quanto a face brilha sozinha; UV.y = de 0,01 a 1, o lugar dela no caminho do que acende com `fogo` e `brasa` (0 = não acende)."""
import json, math, struct
import numpy as np

V = lambda *p: np.array(p, float)
def cor(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
def macio(x): x = np.clip(x, 0, 1); return x * x * (3 - 2 * x)
def lerp(a, b, t): return a + (b - a) * t
def reto(v): return v / np.linalg.norm(v)
def mistura(a, b, t): t = float(np.clip(t, 0, 1)); return {a: 1 - t, b: t} if a != b else {a: 1.0}
def curva(P, n):  # Catmull-Rom pelos pontos, n por trecho
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); s = []
    for i in range(1, len(Q) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = Q[i - 1:i + 3]; s.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    s.append(Q[-2]); return np.array(s)
def lados(t, cima=V(0, 1, 0)):  # dois eixos em volta de uma direção
    t = reto(t); l = np.cross(cima, t)
    if np.linalg.norm(l) < 1e-4: l = np.cross(V(0, 0, 1), t)
    l = reto(l); return l, np.cross(t, l)

class Pele:
    def __init__(self, nome, semente=7):
        self.nome = nome; self.acaso = np.random.default_rng(semente)
        self.ossos = {}   # nome -> (pai, lugar); o pai vem antes
        self.p, self.c, self.u, self.w = [], [], [], []
    def osso(self, nome, pai, p): self.ossos[nome] = (pai, V(*p)); return nome
    def casa(self, nome): return self.ossos[nome][1]

    # Uma face: três pontos, o peso de cada um ({osso: quanto}), e pra que lado fica o de dentro.
    def tri(self, P, W, c, dentro=None, uv=(0, 0), varia=.05):
        P = np.array(P, float); n = np.cross(P[1] - P[0], P[2] - P[0])
        if np.linalg.norm(n) < 1e-9: return
        if dentro is not None and np.dot(n, P.mean(axis=0) - dentro) < 0: P = P[::-1]; W = W[::-1]
        q = self.acaso.uniform(-varia, varia); self.p.append(P); self.c.append(np.clip(np.asarray(c) * (1 + q), 0, 1)); self.u.append(uv); self.w.append(W)

    # Anéis de pontos emendados. W = um peso por anel, ou um por ponto; meio = o centro de cada anel; pinta(i, k, centro da face) -> cor; uv(i, k)
    def rede(self, P, W, meio, pinta, uv=lambda i, k: (0, 0), varia=.05):
        n = len(P[0]); peso = lambda i, k: W[i][k] if isinstance(W[i], list) else W[i]
        for i in range(len(P) - 1):
            for k in range(n):
                j = (k + 1) % n; q = [(i, k), (i, j), (i + 1, j), (i + 1, k)]; c = pinta(i, k, np.mean([P[a][b] for a, b in q], axis=0))
                curta = np.linalg.norm(P[i][k] - P[i + 1][j]) <= np.linalg.norm(P[i][j] - P[i + 1][k])
                for t in ((0, 1, 2), (0, 2, 3)) if curta else ((0, 1, 3), (1, 2, 3)):
                    self.tri([P[q[a][0]][q[a][1]] for a in t], [peso(*q[a]) for a in t], c, (meio[i] + meio[i + 1]) / 2, uv(i, k), varia)
    def tampa(self, anel, W, ponta, wp, c, dentro, uv=(0, 0), varia=.05):
        n = len(anel); peso = lambda k: W[k] if isinstance(W, list) else W
        for k in range(n): self.tri([anel[k], anel[(k + 1) % n], ponta], [peso(k), peso((k + 1) % n), wp], c, dentro, uv, varia)

    # Um tubo pelos pontos, com raio (ou [pros lados, pra cima]) em cada; fecha nas duas pontas, em bico se `bico`.
    def tubo(self, P, R, W, pinta, n=7, cima=V(0, 1, 0), bico=None, uv=lambda i, k: (0, 0), varia=.05, fecha=True):
        P = np.asarray(P, float); A = []; W = W if isinstance(W, list) else [W] * len(P)
        pinta = pinta if callable(pinta) else (lambda c: lambda i, k, m: c)(pinta)
        for i, p in enumerate(P):
            l, f = lados(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)], cima); r = R[i] if np.ndim(R[i]) else (R[i], R[i])
            A.append(np.array([p + l * math.cos(t) * r[0] + f * math.sin(t) * r[1] for t in np.arange(n) / n * math.tau + (math.pi / n) * (i % 2)]))
        self.rede(A, W, P, pinta, uv, varia); z = len(P) - 1
        self.tampa(A[z], W[z], V(*bico) if bico is not None else P[z], W[z], pinta(z - 1, 0, P[z]), P[z - 1], uv(z - 1, 0), varia)
        if fecha: self.tampa(A[0], W[0], P[0], W[0], pinta(0, 0, P[0]), P[1], uv(0, 0), varia)
        return A

    # Um pedaço de bola em volta de `eixo`, do ângulo a0 ao a1.
    def calota(self, centro, eixo, r, a0, a1, w, c, n=9, partes=3, uv=(0, 0), cima=V(0, 1, 0), achata=1., varia=.02):
        l, f = lados(eixo, cima); e = reto(eixo)
        A = [np.array([centro + r * (e * math.cos(a) + (l * math.cos(t) + f * achata * math.sin(t)) * math.sin(a)) for t in np.arange(n) / n * math.tau]) for a in np.linspace(a0, a1, partes + 1)]
        self.rede(A, [w] * len(A), [centro] * len(A), lambda i, k, m: c, lambda i, k: uv, varia); self.tampa(A[0], w, centro + e * r * math.cos(a0 * .3), w, c, centro, uv, varia)

    # Um tufo de pelo: três faces que saem de p e acabam em ponta, com uma curva no meio.
    def tufo(self, p, pra, comprido, grosso, w, c, cai=V(0, 0, 0), ponta=None, n=4):
        pra = reto(pra); self.tubo([p - pra * grosso * .4, p + pra * comprido * .5 + cai * comprido * .3], [grosso, grosso * .62], w, c, n, V(0, .3, 1), p + pra * comprido + cai * comprido, varia=.06, fecha=False)
        if ponta is not None: pass

    # Um membro pelos pontos, em que cada osso manda no trecho que sai dele e se mistura com o seguinte em `larga` m.
    def pesos_do_membro(self, P, nomes, larga):
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); W = []
        J = [d[np.argmin(np.linalg.norm(P - self.casa(o), axis=1))] for o in nomes[1:]]
        for x in d:
            w = {nomes[0]: 1.0}
            for o, j in zip(nomes[1:], J):
                t = float(macio((x - j + larga) / (2 * larga))); w = {q: v * (1 - t) for q, v in w.items()}; w[o] = w.get(o, 0) + t
            W.append({q: v for q, v in w.items() if v > .001})
        return W, d, J

    def grava(self, destino):
        NUM = {n: i for i, n in enumerate(self.ossos)}; assert len(NUM) <= 64, "não cabem no shader"
        P = np.array(self.p, np.float32); n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True)
        pos = P.reshape(-1, 3); nor = np.repeat(n, 3, axis=0).astype(np.float32); c = np.repeat(np.array(self.c), 3, axis=0); rgba = (np.concatenate([c, np.ones((len(c), 1))], axis=1) * 255 + .5).astype(np.uint8)
        uv = np.repeat(np.array(self.u, np.float32), 3, axis=0); jo = np.zeros((len(pos), 4), np.uint8); we = np.zeros((len(pos), 4), np.float32)
        for t, W in enumerate(self.w):
            for v, w in enumerate(W):
                for j, (o, x) in enumerate(sorted(w.items(), key=lambda q: -q[1])[:4]): jo[t * 3 + v, j] = NUM[o]; we[t * 3 + v, j] = x
        we /= we.sum(axis=1, keepdims=True); we8 = np.floor(we * 255 + .5).astype(int); we8[:, 0] += 255 - we8.sum(axis=1); we8 = we8.astype(np.uint8)  # a soma tem que dar 255
        inv = np.array([np.array([[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [*(-q[1]), 1]], np.float32) for q in self.ossos.values()])
        buf, vistas, acc = b"", [], []
        def poe(a, tipo, comp, alvo=None, lim=False, norma=False):
            nonlocal buf
            b = a.tobytes(); buf += b"\0" * (-len(buf) % 4); vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), **({"target": alvo} if alvo else {})}); buf += b
            acc.append({"bufferView": len(vistas) - 1, "componentType": comp, "count": len(a), "type": tipo, **({"normalized": True} if norma else {}), **({"min": a.min(axis=0).tolist(), "max": a.max(axis=0).tolist()} if lim else {})}); return len(acc) - 1
        at = {"POSITION": poe(pos, "VEC3", 5126, 34962, True), "NORMAL": poe(nor, "VEC3", 5126, 34962), "COLOR_0": poe(rgba, "VEC4", 5121, 34962, norma=True), "TEXCOORD_0": poe(uv, "VEC2", 5126, 34962), "JOINTS_0": poe(jo, "VEC4", 5121, 34962), "WEIGHTS_0": poe(we8, "VEC4", 5121, 34962, norma=True)}
        ibm = poe(inv.reshape(-1, 16), "MAT4", 5126); raizes = [2 + NUM[o] for o, q in self.ossos.items() if q[0] is None]; nos = [{"name": self.nome, "children": [1, *raizes]}, {"name": "pele", "mesh": 0, "skin": 0}]
        for o, (pai, p) in self.ossos.items():
            f = [2 + NUM[q] for q, (d, _) in self.ossos.items() if d == o]; nos.append({"name": o, "translation": [float(x) for x in (p - (self.casa(pai) if pai else 0))], **({"children": f} if f else {})})
        g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": [{"name": self.nome, "primitives": [{"attributes": at, "material": 0}]}], "materials": [{"name": "pele", "pbrMetallicRoughness": {"roughnessFactor": 1, "metallicFactor": 0}}],
             "skins": [{"joints": [2 + i for i in range(len(NUM))], "inverseBindMatrices": ibm}], "buffers": [{"byteLength": len(buf)}], "bufferViews": vistas, "accessors": acc}
        j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); buf += b"\0" * (-len(buf) % 4)
        destino.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + buf)
        print(destino.name, len(self.p), "triângulos,", len(NUM), "ossos,", destino.stat().st_size // 1024, "KB; mais baixo", round(float(pos[:, 1].min()), 3))
