#!/usr/bin/env python3
# O que os bichos de pele inteira têm em comum: juntar pontos com peso, fazer anel e tubo, e gravar o GLB com esqueleto que o Esqueleto (scripts/mundo/esqueleto.gd) lê.
# Quem usa: lobo.py, javali.py, cervo.py, coelho.py. Metros, chão em y=0, frente em +Z; "_e" fica em +X, a esquerda do bicho. Cada face é um triângulo chapado, num tom sorteado, mais escuro virada pra baixo.
import json, math, random, struct
from math import cos, sin, radians as rad
from pathlib import Path

CORES = {}      # material -> "#rrggbb"
ACESOS = {}     # material -> quanto brilha sozinho (vai no UV.x)
OSSOS = {}      # nome -> (pai, pivô); o pai vem antes
V, W, F = [], [], []   # pontos, o peso de cada um {osso: quanto}, e faces (índices, material)
VARIA = .45

def ponto(x, y, z, w):
    V.append((x, y, z)); W.append(w if isinstance(w, dict) else {w: 1}); return len(V) - 1
def face(m, *i): F.append((list(i), m))
def mix(a, b, t): return {a: round(1 - t, 3), b: round(t, 3)}

# 8 pontos em volta de (x, y, z): w = meia largura, up e dn = pra cima e pra baixo, g = pra onde o tubo sobe (graus); sh e lo = largura do ombro e da barriga dele
def anel(y, z, g, w, up, dn, peso, sh=.6, lo=.6, vy=0, x=0, su=.74, sd=.74, gordo=1.):
    c, s = cos(rad(g)), sin(rad(g)); w, up, dn = w * gordo, up * (1 + (gordo - 1) * .5), dn * gordo
    ps = [(0, up), (sh * w, up * su), (w, vy), (lo * w, -dn * sd), (0, -dn), (-lo * w, -dn * sd), (-w, vy), (-sh * w, up * su)]
    return [ponto(x + u, y + v * c, z - v * s, peso[k] if isinstance(peso, list) else peso) for k, (u, v) in enumerate(ps)]

def liga(a, b, mats):  # a atrás, b na frente
    for k in range(len(a)):
        m = mats[k] if isinstance(mats, (list, tuple)) else mats; q = (k + 1) % len(a)
        face(m, a[k], b[k], b[q]); face(m, a[k], b[q], a[q])

def tampa(r, m, frente=True): face(m, *(r[::-1] if frente else r))

def caixinha(m, peso, ps):  # 4 pontos de trás e 4 da frente
    i = [ponto(*q, peso) for q in ps]; a, b = i[:4], i[4:]
    for k in range(4): face(m, a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4])
    face(m, *b[::-1]); face(m, *a)

def tubo(cs, rs, pesos, mats, n=6, giro=0, ponta=None, bico=None):  # por uma linha de centros, com raio de lado e de frente em cada um
    rr = []
    for i, ((x, y, z), (rx, rz)) in enumerate(zip(cs, rs)):
        a = cs[max(i - 1, 0)]; b = cs[min(i + 1, len(cs) - 1)]; ty, tz = b[1] - a[1], b[2] - a[2]; t = math.hypot(ty, tz); ty /= t; tz /= t
        rr.append([ponto(x + rx * cos(rad(giro) + k * math.tau / n), y - tz * -rz * sin(rad(giro) + k * math.tau / n), z - ty * rz * sin(rad(giro) + k * math.tau / n), pesos[i]) for k in range(n)])
    for a, b, m in zip(rr, rr[1:], mats):
        for k in range(n):
            q = (k + 1) % n; mm = m[k] if isinstance(m, (list, tuple)) else m
            face(mm, a[k], b[q], b[k]); face(mm, a[k], a[q], b[q])
    if ponta:
        t = ponto(*ponta, pesos[-1])
        for k in range(n): face(bico or mats[-1], rr[-1][k], rr[-1][(k + 1) % n], t)
    return rr

def galho(cs, rs, peso, m, n=4, bico=True):  # chifre, presa: por uma linha qualquer no espaço, afinando
    un = lambda v: [q / (math.hypot(*v) or 1) for q in v]; vez = lambda a, b: [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]; rr = []; L = len(cs)
    for i, (c, r) in enumerate(zip(cs[:-1] if bico else cs, rs)):
        d = un([cs[min(i + 1, L - 1)][k] - cs[max(i - 1, 0)][k] for k in range(3)]); e = un(vez([0, 0, 1] if abs(d[1]) > .8 else [0, 1, 0], d)); g = vez(d, e)
        rr.append([ponto(*[c[k] + r * (e[k] * cos(j * math.tau / n) + g[k] * sin(j * math.tau / n)) for k in range(3)], peso) for j in range(n)])
    for a, b in zip(rr, rr[1:]):
        for k in range(n): face(m, a[k], a[(k + 1) % n], b[(k + 1) % n], b[k])
    face(m, *rr[0][::-1])
    if bico:
        t = ponto(*cs[-1], peso)
        for k in range(n): face(m, rr[-1][k], rr[-1][(k + 1) % n], t)
    else: face(m, *rr[-1])

def casco(x, z, w, alto, osso, m):  # duas unhas, com a fenda no meio; w = meia largura, z = onde a bola do pé pisa
    for s in (1, -1):
        a = [ponto(x + s * u * w, y, z + d, osso) for u, y, d in ((.06, alto, -.55 * w), (.80, alto, -.60 * w), (1.05, 0, -.75 * w), (.10, 0, -.70 * w))]
        b = [ponto(x + s * u * w, y, z + d, osso) for u, y, d in ((.06, alto * .82, .55 * w), (.62, alto * .82, .50 * w), (.72, 0, 1.15 * w), (.14, 0, 1.30 * w))]
        for k in range(4): face(m, *((a[k], b[k], b[(k + 1) % 4], a[(k + 1) % 4]) if s < 0 else (a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k])))
        face(m, *(b[::-1] if s < 0 else b)); face(m, *(a if s < 0 else a[::-1]))

def olho(x, y, z, r, s, iris, m, brilho, osso="olhos", cova=None, vira=.35, sobe=1.):  # um losango pra fora, com a luz dentro; s = lado
    def em(u, v, f): return (s * (x + f * r + abs(u) * 0 - u * vira * r * .6), y + v * r * sobe, z + u * r)
    def quadro(m, w, ps, f): i = [ponto(*em(u, v, f), w) for u, v in ps]; face(m, *(i[::-1] if s > 0 else i))
    if cova: quadro(cova, "cabeca", ((-1.7, .1), (0, -1.25), (1.7, -.2), (.1, 1.35)), .02)
    quadro(m, osso, ((-1.05, .05), (0, -.85), (1.05, -.1), (.05, .95)), .10)
    if iris: quadro(iris, osso, ((-.45, .05), (0, -.45), (.45, 0), (0, .5)), .16)
    quadro(brilho, osso, ((-.05, .52), (-.02, .16), (.32, .14), (.28, .5)), .22)

def orelha(s, osso, fora, dentro, base, ponta, w, grossa):  # base e ponta em (x, y, z) do lado +X; w = meia largura
    bx, by, bz = base; px, py, pz = ponta; d = [px - bx, py - by, pz - bz]; t = math.hypot(*d); d = [q / t for q in d]; l = [d[1], -d[0], 0]; tl = math.hypot(*l) or 1; l = [q / tl for q in l]
    em = lambda u, h, f: ponto(s * (bx + d[0] * t * h + l[0] * w * u), by + d[1] * t * h + l[1] * w * u, bz + d[2] * t * h + f, osso)
    a, b, c, e, m = em(1, 0, 0), em(-1, 0, 0), em(1.15, .42, 0), em(-1.15, .42, 0), em(0, .35, -grossa * .1); q = em(0, 1, 0); tr = em(0, .2, -grossa); fr = em(0, .02, grossa * .5)
    volta = [fr, a, c, q, e, b]; miolo = [em(0, .10, grossa * .28), em(.52, .12, 0), em(.68, .42, 0), em(0, .84, 0), em(-.68, .42, 0), em(-.52, .12, 0)]  # a borda de pelo, e o de dentro
    for k in range(6):
        for f, cor in (((volta[k], miolo[k], miolo[(k + 1) % 6]), fora), ((volta[k], miolo[(k + 1) % 6], volta[(k + 1) % 6]), fora), ((miolo[k], m, miolo[(k + 1) % 6]), dentro)): face(cor, *(f if s < 0 else f[::-1]))
    for f in ((a, c, tr), (c, q, tr), (q, e, tr), (e, b, tr)): face(fora, *(f if s < 0 else f[::-1]))

# ---------- triângulos virados pra fora
def _cruz(t):
    a, b, c = (V[q] for q in t); e = [b[k] - a[k] for k in range(3)]; h = [c[k] - a[k] for k in range(3)]
    return [e[1] * h[2] - e[2] * h[1], e[2] * h[0] - e[0] * h[2], e[0] * h[1] - e[1] * h[0]]

def triangulos():  # peça fechada se vira pelo volume; retalho aberto fica como foi escrito
    T = [([q[0], q[k], q[k + 1]], m) for q, m in F for k in range(1, len(q) - 1)]; dono = {}
    def raiz(i):
        while dono.setdefault(i, i) != i: i = dono[i]
        return i
    beiras = {}
    for i, (t, m) in enumerate(T):
        for k in range(3): beiras.setdefault((min(t[k], t[(k + 1) % 3]), max(t[k], t[(k + 1) % 3])), []).append(i)
    for l in beiras.values():
        for i in l[1:]: dono[raiz(l[0])] = raiz(i)
    solta = {raiz(l[0]) for l in beiras.values() if len(l) != 2}; volume = {}
    for i, (t, m) in enumerate(T):
        n = _cruz(t); volume[raiz(i)] = volume.get(raiz(i), 0) + sum(V[t[0]][k] * n[k] for k in range(3))
    abertas = {raiz(i) for i in solta}
    return [(t[::-1] if raiz(i) not in abertas and volume[raiz(i)] < 0 else t, m) for i, (t, m) in enumerate(T)]

# ---------- cor
def _lin(c): return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
def _srgb(c): c = min(max(c, 0), 1); return c * 12.92 if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055
def _tom(m, ny, acaso):
    t = min(max(1 - VARIA * (.62 * acaso.random() + .5 * max(0, -ny)), 0), 1); q = VARIA * (acaso.random() - .5) * .16
    return [round(255 * _srgb(_lin(int(CORES[m][k:k + 2], 16) / 255) * t * f)) for k, f in ((1, 1 + q), (3, 1), (5, 1 - q))] + [255]

# ---------- o .glb
def grava(nome, semente=1):
    acaso = random.Random(semente); T = triangulos(); num = {o: i for i, o in enumerate(OSSOS)}; assert len(num) <= 64
    pos, nor, cor, uv, juntas, pesos = [], [], [], [], [], []
    for t, m in T:
        n = _cruz(t); tam = math.hypot(*n) or 1; n = [q / tam for q in n]; c = _tom(m, n[1], acaso)
        for i in t:
            w = sorted(((q, num[o]) for o, q in W[i].items() if q > 0), reverse=True)[:4]; w += [(0, 0)] * (4 - len(w)); b = [int(q * 255 + .5) for q, _ in w]; b[0] += 255 - sum(b)
            pos += V[i]; nor += n; cor += c; uv += [ACESOS.get(m, 0), 0]; juntas += [o for _, o in w]; pesos += b
    buf, vistas, acc = b"", [], []
    def poe(v, letra, quantos, tipo, comp, alvo=34962, **mais):
        nonlocal buf
        buf += b"\0" * (-len(buf) % 4); d = struct.pack("<%d%s" % (len(v), letra), *v)
        vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(d), **({"target": alvo} if alvo else {})}); buf += d
        acc.append({"bufferView": len(vistas) - 1, "componentType": comp, "count": len(v) // quantos, "type": tipo, **mais}); return len(acc) - 1
    f32 = lambda v: list(struct.unpack("<%df" % len(v), struct.pack("<%df" % len(v), *v)))
    at = {"POSITION": poe(pos, "f", 3, "VEC3", 5126, min=f32([min(pos[k::3]) for k in range(3)]), max=f32([max(pos[k::3]) for k in range(3)])), "NORMAL": poe(nor, "f", 3, "VEC3", 5126),
          "COLOR_0": poe(cor, "B", 4, "VEC4", 5121, normalized=True), "TEXCOORD_0": poe(uv, "f", 2, "VEC2", 5126), "JOINTS_0": poe(juntas, "B", 4, "VEC4", 5121), "WEIGHTS_0": poe(pesos, "B", 4, "VEC4", 5121, normalized=True)}
    ibm = poe([q for _, p in OSSOS.values() for q in (1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1)], "f", 16, "MAT4", 5126, None)
    raizes = [2 + num[o] for o, (pai, _) in OSSOS.items() if pai is None]; nos = [{"name": nome, "children": [1] + raizes}, {"name": "pele", "mesh": 0, "skin": 0}]
    for o, (pai, p) in OSSOS.items():
        filhos = [2 + num[q] for q, (d, _) in OSSOS.items() if d == o]; de = OSSOS[pai][1] if pai else (0, 0, 0)
        nos.append({"name": o, "translation": [p[k] - de[k] for k in range(3)], **({"children": filhos} if filhos else {})})
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": [{"name": nome, "primitives": [{"attributes": at, "material": 0}]}],
         "materials": [{"name": "pele", "pbrMetallicRoughness": {"roughnessFactor": 1, "metallicFactor": 0}}], "skins": [{"joints": [2 + i for i in range(len(num))], "inverseBindMatrices": ibm}],
         "buffers": [{"byteLength": len(buf) + -len(buf) % 4}], "bufferViews": vistas, "accessors": acc}
    j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4); buf += b"\0" * (-len(buf) % 4)
    destino = Path(__file__).resolve().parents[2] / "assets" / "modelos" / (nome + ".glb")
    destino.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + buf)
    print(destino.name, len(T), "triângulos,", len(num), "ossos,", destino.stat().st_size // 1024, "KB; mais baixo", round(min(pos[1::3]), 3))
