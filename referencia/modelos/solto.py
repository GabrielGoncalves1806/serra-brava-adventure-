#!/usr/bin/env python3
# Modelo parado (item, enfeite), escrito à mão: junta faces por material e grava o GLB que o Modelos (scripts/mundo/modelos.gd) lê. Metros, chão em y=0, frente em +Z.
# Uso: MAT.update(nome=("#rrggbb", rugosidade, aceso)); face("nome", p, q, r...); grava("nome_do_glb"). Rugosidade abaixo de .6 = polido; aceso = brilha sozinho.
import json, math, struct
from math import cos, sin, tau
from pathlib import Path

MAT, F = {}, {}
def limpa(): F.clear()
def face(m, *ps, dois=False):
    for k in range(1, len(ps) - 1):
        F.setdefault(m, []).append((ps[0], ps[k], ps[k + 1]))
        if dois: F[m].append((ps[0], ps[k + 1], ps[k]))
def volta(y, r, n, cx=0, cz=0, giro=0, rz=None): return [(cx + r * cos(giro + tau * k / n), y, cz + (rz or r) * sin(giro + tau * k / n)) for k in range(n)]
def torno(m, perfil, n, cx=0, cz=0, giro=0, fecha=True):  # perfil = [(y, raio)...] de baixo pra cima
    aneis = [volta(y, r, n, cx, cz, giro) for y, r in perfil]
    for a, b in zip(aneis, aneis[1:]):
        for k in range(n): face(m, a[k], b[k], b[(k + 1) % n], a[(k + 1) % n])
    if fecha: face(m, *aneis[0]); face(m, *aneis[-1][::-1])
def vara(m, a, b, r, n=4):  # um bastão de a até b
    d = [q - p for p, q in zip(a, b)]; t = math.hypot(*d); d = [q / t for q in d]; vez = lambda p, q: [p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]]
    e = vez([0, 0, 1] if abs(d[1]) > .8 else [0, 1, 0], d); te = math.hypot(*e); e = [q / te for q in e]; g = vez(d, e)
    x, y = ([tuple(p[k] + r * (e[k] * cos(tau * j / n) + g[k] * sin(tau * j / n)) for k in range(3)) for j in range(n)] for p in (a, b))
    for k in range(n): face(m, x[k], x[(k + 1) % n], y[(k + 1) % n], y[k])
    face(m, *x[::-1]); face(m, *y)

def _lin(c): return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4
def grava(nome):
    buf, vistas, acc, prims, mats = b"", [], [], [], []
    for m, tris in F.items():
        cor, rug, aceso = MAT[m]; rgb = [_lin(int(cor[k:k + 2], 16) / 255) for k in (1, 3, 5)]
        mats.append({"name": m, "pbrMetallicRoughness": {"baseColorFactor": rgb + [1], "roughnessFactor": rug, "metallicFactor": 0}, **({"emissiveFactor": rgb} if aceso else {})})
        # o Godot lê a frente no sentido anti-horário de quem olha; as faces daqui são escritas no horário
        v = [q for t in tris for p in (t[0], t[2], t[1]) for q in p]; d = struct.pack("<%df" % len(v), *v); vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(d), "target": 34962}); buf += d
        acc.append({"bufferView": len(vistas) - 1, "componentType": 5126, "count": len(v) // 3, "type": "VEC3", "min": [min(v[k::3]) for k in range(3)], "max": [max(v[k::3]) for k in range(3)]})
        i = list(range(len(v) // 3)); d = struct.pack("<%dH" % len(i), *i); d += b"\0" * (-len(d) % 4); vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(i) * 2, "target": 34963}); buf += d
        acc.append({"bufferView": len(vistas) - 1, "componentType": 5123, "count": len(i), "type": "SCALAR"}); prims.append({"attributes": {"POSITION": len(acc) - 2}, "indices": len(acc) - 1, "material": len(mats) - 1})
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": nome, "mesh": 0}], "meshes": [{"name": nome, "primitives": prims}], "materials": mats, "buffers": [{"byteLength": len(buf)}], "bufferViews": vistas, "accessors": acc}
    j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    destino = Path(__file__).resolve().parents[2] / "assets" / "modelos" / (nome + ".glb")
    destino.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + buf)
    print(destino.name, sum(len(t) for t in F.values()), "triângulos,", len(F), "materiais"); limpa()
