# sem_miolo.py <modelo> ...: tira do GLB as faces que ficam inteiras dentro dos tufos da copa, e as tampas das marcas do tronco. Ninguém vê, e o celular desenha.
# Rodar na raiz, depois de trazer o modelo da Bigorna: python3 -I referencia/modelos/sem_miolo.py arvore_outono bordo
import json, struct, sys

TIPOS = {5121: ('B', 1), 5123: ('H', 2), 5125: ('I', 4), 5126: ('f', 4)}

def ler(j, b, i, n):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t, tam = TIPOS[a['componentType']]
    de = v.get('byteOffset', 0) + a.get('byteOffset', 0); passo = v.get('byteStride', tam * n)
    return [struct.unpack_from('<%d%s' % (n, t), b, de + k * passo) for k in range(a['count'])], de, t, tam

def sub(a, b): return [a[k] - b[k] for k in range(3)]
def vet(a, b): return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
def pt(a, b): return sum(a[k] * b[k] for k in range(3))

for nome in sys.argv[1:]:
    p = 'assets/modelos/%s.glb' % nome
    tudo = open(p, 'rb').read(); t = struct.unpack('<I', tudo[12:16])[0]
    j = json.loads(tudo[20:20 + t]); b = bytearray(tudo[28 + t:])
    pecas = []
    def anda(i, onde):
        no = j['nodes'][i]; tr = no.get('translation', [0, 0, 0])
        assert 'rotation' not in no and 'scale' not in no and 'matrix' not in no, 'peça girada: este script só sabe das paradas'
        onde = [onde[k] + tr[k] for k in range(3)]
        if 'mesh' in no:
            for prim in j['meshes'][no['mesh']]['primitives']:
                v = [[q[k] + onde[k] for k in range(3)] for q in ler(j, b, prim['attributes']['POSITION'], 3)[0]]
                pecas.append((no.get('name', ''), v, prim))
        for f in no.get('children', []): anda(f, onde)
    for i in j['scenes'][j.get('scene', 0)]['nodes']: anda(i, [0, 0, 0])
    planos = {}
    for n, (quem, v, prim) in enumerate(pecas):
        if not quem.startswith('tufo'): continue
        assert 'indices' not in prim, 'a Bigorna manda cada face com os pontos dela, sem índice'
        meio = [sum(q[k] for q in v) / len(v) for k in range(3)]; lista = []
        for k in range(0, len(v), 3):
            a, c, d = v[k:k + 3]; normal = vet(sub(c, a), sub(d, a)); tam = pt(normal, normal) ** 0.5
            if tam < 1e-9: continue
            normal = [x / tam for x in normal]
            if pt(normal, sub(a, meio)) < 0: normal = [-x for x in normal]
            lista.append((normal, pt(normal, a)))
        planos[n] = lista
    def deitada(tri):
        normal = vet(sub(tri[1], tri[0]), sub(tri[2], tri[0])); return abs(normal[1]) > 0.9 * max(pt(normal, normal) ** 0.5, 1e-9)
    def pontos(tri):  # os cantos, o meio de cada lado e o miolo
        return tri + [[(tri[q][k] + tri[(q + 1) % 3][k]) / 2 for k in range(3)] for q in range(3)] + [[sum(q[k] for q in tri) / 3 for k in range(3)]]
    antes = depois = 0
    for n, (quem, v, prim) in enumerate(pecas):
        fica = [k for k in range(0, len(v), 3) if not all(any(all(pt(normal, q) < longe - 0.01 for normal, longe in lista) for m, lista in planos.items() if m != n) for q in pontos(v[k:k + 3]))]
        if quem.startswith('marca'): fica = [k for k in fica if not deitada(v[k:k + 3])]
        antes += len(v) // 3; depois += len(fica); fica = fica or [0]
        for atributo, qual in prim['attributes'].items():  # os pontos que ficam vão pra frente, e a conta encolhe
            quantos = {'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[j['accessors'][qual]['type']]
            lidos, de, tipo, tam = ler(j, b, qual, quantos); novos = [lidos[k + q] for k in fica for q in range(3)]
            assert j['bufferViews'][j['accessors'][qual]['bufferView']].get('byteStride', tam * quantos) == tam * quantos
            for k, q in enumerate(novos): struct.pack_into('<%d%s' % (quantos, tipo), b, de + k * tam * quantos, *q)
            j['accessors'][qual]['count'] = len(novos)
            if atributo == 'POSITION':
                j['accessors'][qual]['min'] = [min(q[k] for q in novos) for k in range(3)]; j['accessors'][qual]['max'] = [max(q[k] for q in novos) for k in range(3)]
    c = json.dumps(j, separators=(',', ':')).encode(); c += b' ' * (-len(c) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(c) + len(b)) + struct.pack('<I', len(c)) + b'JSON' + c + struct.pack('<I', len(b)) + b'BIN\0' + bytes(b))
    print(nome, antes, '->', depois, 'faces')
