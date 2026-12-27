extends RefCounted
class_name SalasDaRavina
# O que a ravina tem dentro da rocha: o acampamento que alguém largou, na outra ponta da ponte do meio; o geodo, atrás de uma rachadura no fundo; o lago, no fim de um túnel; e a sala que não se vê, atrás de uma parede que sopra.
# Só conta. Onde cada uma cabe se decide uma vez, quando a ravina nasce, e vai pro save com ela: [qual, u, lado].

const LUGARES := {
	"acampamento": [[-1, [0.0]]],                       # u contado da ponte do meio
	"geodo": [[-1, [0.46, 0.34, 0.58, 0.22]]],           # daqui em diante, em partes da metade dela
	"lago": [[1, [0.10, 0.0, 0.2, -0.12, 0.3]], [-1, [-0.2, 0.05]]],
	"sopro": [[1, [-0.45, -0.36, -0.55, -0.27, -0.63]]],  # na trilha
}
const GEODO := Vector3(5.4, 4.6, 5.4)    # raios
const LAGO := Vector2(9.0, 7.6)          # raios: ao longo e pra dentro
const AGUA_ATE := 0.76                   # do raio: daí pra fora é a beira
const FUNDURA := 2                       # blocos de água
const VERDES := [Color("#5fe8d0"), Color("#7de6ff")]
const ROXOS := [Color("#a98bff"), Color("#7fd4ff")]
const NATURAL := [Mundo.Bloco.PEDRA, Mundo.Bloco.CARVAO, Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO]
const CASCA := 2         # blocos de rocha inteira em volta

# As que cabem nesta ravina. livre(coluna) -> bool: ninguém é dono do que tem ali.
static func escolher(r: Ravina, terra: Object, livre: Callable) -> Array:
	var tudo: Array = []
	var rasgo := r.rasgo(terra)
	for qual: String in LUGARES:
		for l: Array in LUGARES[qual]:
			for parte: float in l[1]:
				var s := [qual, _onde(r, qual, parte), l[0]]
				if not tudo.any(func(t: Array) -> bool: return t[0] == qual) and _cabe(r, s, terra, livre) and (qual != "sopro" or not _fresta(r, s, rasgo, vazio(r, s)).is_empty()):
					tudo.append(s)
	return tudo

static func _onde(r: Ravina, qual: String, parte: float) -> int:
	return roundi(r.ponte_do_meio() if qual == "acampamento" else r.metade() * parte)

static func _cabe(r: Ravina, s: Array, terra: Object, livre: Callable) -> bool:
	var ar := vazio(r, s)
	if s[0] == "lago":
		ar.merge(agua(r, s))
	var visto := {}
	for p: Vector3i in ar:
		if not livre.call(Vector2i(p.x, p.z)) or p.y > int(terra.nasceu(p.x, p.z)) - Cavernas.TETO:
			return false
		if absf(r.daqui(p.x, p.z).y) < Ravina.LARGO + 1.5:  # perto do rasgo a parede é dela mesma
			continue
		for d: Vector3i in Ravina.PRA_TODO_LADO:
			var q := p + d * CASCA
			if not visto.has(q):
				visto[q] = true
				if not terra.linha(q.x, q.y, q.z, 1)[0] in NATURAL:
					return false
	return true

# O ar da sala, em células do mundo: célula -> true. Conta também o caminho até ela.
static func vazio(r: Ravina, s: Array) -> Dictionary:
	var u0 := float(s[1])
	var lado := float(s[2])
	var ar := {}
	var perto := r.coluna(u0, lado * (r.largo(u0) + 7.0))
	for x in range(perto.x - 16, perto.x + 17):
		for z in range(perto.y - 16, perto.y + 17):
			var l := r.daqui(x, z)
			var u := l.x - u0
			var v := l.y * lado - r.largo(u0)     # m pra dentro da rocha, contando da parede
			match s[0]:
				"acampamento":
					_do_acampamento(ar, r, x, z, u, v)
				"geodo":
					_do_geodo(ar, r, x, z, u, v)
				"lago":
					_do_lago(ar, r, x, z, u, v)
				"sopro":
					_do_sopro(ar, r, x, z, u, v, float(s[1]))
	return ar

static func _do_acampamento(ar: Dictionary, r: Ravina, x: int, z: int, u: float, v: float) -> void:
	var pisa := r.trilha_em(r.ponte_do_meio())
	var longe := Vector2(u / 4.6, (v - 3.2) / 4.8).length() + (Gerador._noise(r.semente + 41, x / 3.0, z / 3.0) - 0.5) * 0.28
	if longe < 1.0 and v > -3.0:
		for y in range(pisa, pisa + 2 + int(3.4 * sqrt(1.0 - longe * longe))):
			ar[Vector3i(x, y, z)] = true

static func meio_do_geodo(r: Ravina, s: Array) -> Vector3:
	var c := r.coluna(float(s[1]), float(s[2]) * (r.largo(float(s[1])) + GEODO.x + 1.4))
	return Vector3(c.x + 0.5, Ravina.FUNDO + 3.2, c.y + 0.5)

static func _do_geodo(ar: Dictionary, r: Ravina, x: int, z: int, u: float, v: float) -> void:
	var de := Vector2(u, v - GEODO.x - 1.4)
	for y in range(Ravina.FUNDO, Ravina.FUNDO + 9):
		var q := Vector3(de.x / GEODO.x, (y + 0.5 - Ravina.FUNDO - 3.2) / GEODO.y, de.y / GEODO.z).length()
		if q < 1.0 or absf(u) < 0.95 and v > -3.5 and v < 3.0 and y < Ravina.FUNDO + 3:  # a bola, e a rachadura que entra nela
			ar[Vector3i(x, y, z)] = true

# Um túnel baixo que sai do fundo da ravina, e um salão redondo com a água no meio.
static func _do_lago(ar: Dictionary, r: Ravina, x: int, z: int, u: float, v: float) -> void:
	var longe := _no_lago(r, x, z, u, v)
	if longe < 1.0:
		for y in range(Ravina.FUNDO, Ravina.FUNDO + 3 + int(4.4 * sqrt(1.0 - longe * longe))):
			ar[Vector3i(x, y, z)] = true
	elif absf(u + sin(v * 0.9) * 0.5) < 1.25 and v > -3.5 and v < 5.0:
		for y in range(Ravina.FUNDO, Ravina.FUNDO + 3):
			ar[Vector3i(x, y, z)] = true

# 0 no meio dele, 1 na parede.
static func _no_lago(r: Ravina, x: int, z: int, u: float, v: float) -> float:
	return Vector2(u / LAGO.x, (v - LAGO.y - 3.2) / LAGO.y).length() + (Gerador._noise(r.semente + 61, x / 4.0, z / 4.0) - 0.5) * 0.22

# As células de água do lago, embaixo de onde se pisa.
static func agua(r: Ravina, s: Array) -> Dictionary:
	var tudo := {}
	for p: Vector3i in vazio(r, s):
		var l := r.daqui(p.x, p.z)
		if p.y == Ravina.FUNDO and _no_lago(r, p.x, p.z, l.x - float(s[1]), l.y * s[2] - r.largo(float(s[1]))) < AGUA_ATE:
			for k in FUNDURA:
				tudo[p + Vector3i.DOWN * (k + 1)] = true
	return tudo

# Uma salinha do lado da trilha, com um bloco de rocha tapando.
static func _do_sopro(ar: Dictionary, r: Ravina, x: int, z: int, u: float, v: float, u0: float) -> void:
	var pisa := r.trilha_em(u0)
	var longe := Vector2(u / 3.1, (v - 5.6) / 3.3).length()
	if longe < 1.0 and v > 2.4:
		for y in range(pisa, pisa + 2 + int(2.4 * sqrt(1.0 - longe * longe))):
			ar[Vector3i(x, y, z)] = true

# Junta esta sala ao que a ravina já muda: o = {blocos, objetos, enfeites, luzes, baus}.
static func abrir(r: Ravina, s: Array, o: Dictionary) -> void:
	var ar := vazio(r, s)
	var blocos: Dictionary = o["blocos"]
	for p: Vector3i in ar:
		blocos[p] = Mundo.Bloco.AR
	for p: Vector3i in ar:  # o chão é inteiro, mesmo que passe uma caverna rente por baixo
		if not blocos.has(p + Vector3i.DOWN):
			blocos[p + Vector3i.DOWN] = Mundo.Bloco.PEDRA
	match s[0]:
		"lago":
			_encher(r, s, o, ar)
		"sopro":
			_tapar(r, s, o, ar)
		"acampamento":
			_largaram(r, s, o, ar)
		"geodo":
			_cristais(r, s, o, ar)

static func _chao(ar: Dictionary, c: Vector2i, y: int) -> Vector3i:
	for sobe: int in [0, 1, 2]:
		if ar.has(Vector3i(c.x, y + sobe, c.y)) and not ar.has(Vector3i(c.x, y + sobe - 1, c.y)):
			return Vector3i(c.x, y + sobe, c.y)
	return Vector3i.MIN

# Uma barraca, o fogo apagado, a mesa, e o baú de quem não voltou.
static func _largaram(r: Ravina, s: Array, o: Dictionary, ar: Dictionary) -> void:
	var u := float(s[1])
	var fora: float = r.largo(u)
	var pisa := r.trilha_em(r.ponte_do_meio())
	var pra_fora := atan2(-r._lado.x * s[2], -r._lado.y * s[2])
	for coisa: Array in [["tenda_rasgada", 1.9, 5.0, 0.5], ["fogueira_velha", -0.2, 2.6, 0.0], ["mesa_velha", -2.6, 4.6, 1.3]]:
		var p := _chao(ar, r.coluna(u + coisa[1], s[2] * (fora + coisa[2])), pisa)
		if p != Vector3i.MIN:
			o["objetos"].append({"tipo": coisa[0], "pos": p, "giro": pra_fora + coisa[3]})
	var bau := _chao(ar, r.coluna(u - 0.6, s[2] * (fora + 6.2)), pisa)
	if bau != Vector3i.MIN:
		o["baus"].append({"pos": bau, "giro": posmod(roundi(pra_fora / (PI / 2.0)), 4), "tem": {"escada_corda": 1, "tocha": 6, "assada": 3, "curativo": 2, "lingote_cobre": 3}})
	for lugar: Array in [[-3.2, 2.4], [3.4, 2.8], [0.8, 7.0]]:  # cogumelo dá a luz que se vê do outro lado da ponte
		var p := _chao(ar, r.coluna(u + lugar[0], s[2] * (fora + lugar[1])), pisa)
		if p != Vector3i.MIN:
			o["enfeites"].append([Grutas.COGUMELO, p, p + Vector3i.DOWN, Transform3D(Basis(Vector3.UP, lugar[0]).scaled(Vector3.ONE * 1.4), Vector3(p) + Vector3(0.5, 0, 0.5))])

# A parede de dentro toda de cristal, apontando pro meio, e uns grandes no chão, que se quebram.
static func _cristais(r: Ravina, s: Array, o: Dictionary, ar: Dictionary) -> void:
	var meio := meio_do_geodo(r, s)
	var grandes := 0
	for p: Vector3i in ar:
		var v: float = r.daqui(p.x, p.z).y * s[2] - r.largo(float(s[1]))
		if v < 2.0:  # na rachadura não
			continue
		var dado := Gerador._hash(r.semente + p.y * 7, p.x + 300, p.z + 300)
		var no_chao := not ar.has(p + Vector3i.DOWN)
		if no_chao and grandes < 3 and dado < 0.08 and Vector2(p.x + 0.5 - meio.x, p.z + 0.5 - meio.z).length() > 1.6:
			grandes += 1
			o["objetos"].append({"tipo": "cristal_luz", "pos": p})
			continue
		for d: Vector3i in Ravina.PRA_TODO_LADO:
			if ar.has(p + d) or o["blocos"].get(p + d, Mundo.Bloco.PEDRA) == Mundo.Bloco.AR:
				continue
			var sorte := Gerador._hash(r.semente + p.y * 11 + d.x * 3 + d.y * 5 + d.z * 7, p.x + 500, p.z + 500)
			if sorte > (0.80 if d != Vector3i.DOWN else 0.24):
				continue
			var onde := Vector3(p) + Vector3.ONE * 0.5 + Vector3(d) * 0.52
			var pra := (meio - onde).normalized().lerp(-Vector3(d), 0.55).normalized()  # nasce da face, e se vira um pouco pro meio
			var de_lado := pra.cross(Vector3(0.31, 0.77, 0.56)).normalized()
			var base := Basis(de_lado, pra, de_lado.cross(pra)).rotated(pra, sorte * 40.0).scaled(Vector3.ONE * (1.15 + dado * 0.95) * (0.75 if d == Vector3i.DOWN else 1.0))
			o["enfeites"].append([Grutas.GEODO + int(dado * 97.0) % 2, p, p + d, Transform3D(base, onde)])
	o["luzes"].append({"pos": meio + Vector3(0, -0.6, 0), "cor": ROXOS[0], "forca": 2.0, "alcance": 10.0})
	var boca := r.coluna(float(s[1]), s[2] * (r.largo(float(s[1])) + 0.6))
	o["luzes"].append({"pos": Vector3(boca.x + 0.5, Ravina.FUNDO + 1.4, boca.y + 0.5), "cor": ROXOS[1], "forca": 1.0, "alcance": 5.0})
	o["geodo"] = meio

# A água, a luz dela, cogumelo na beira e estalactite no teto. Quem desenha a água e os peixes é o LagoDaRavina.
static func _encher(r: Ravina, s: Array, o: Dictionary, ar: Dictionary) -> void:
	var blocos: Dictionary = o["blocos"]
	var molhadas := agua(r, s)
	for p: Vector3i in molhadas:
		blocos[p] = Mundo.Bloco.AGUA
		if not molhadas.has(p + Vector3i.DOWN):
			blocos[p + Vector3i.DOWN] = Mundo.Bloco.PEDRA
	var meio := Vector3.ZERO
	for p: Vector3i in molhadas:
		meio += Vector3(p) + Vector3.ONE * 0.5
	meio = Vector3(meio.x / molhadas.size(), Ravina.FUNDO - 0.2, meio.z / molhadas.size())
	for p: Vector3i in ar:
		if r.daqui(p.x, p.z).y * s[2] - r.largo(float(s[1])) < 4.0:  # no túnel não
			continue
		var dado := Gerador._hash(r.semente + p.y * 13, p.x + 1300, p.z + 1300)
		var giro := Basis(Vector3.UP, dado * 60.0)
		if p.y == Ravina.FUNDO and not molhadas.has(p + Vector3i.DOWN) and dado < 0.13:
			o["enfeites"].append([Grutas.COGUMELO if dado < 0.08 else Grutas.CHAO_BAIXO, p, p + Vector3i.DOWN, Transform3D(giro.scaled(Vector3.ONE * (1.0 + dado * 6.0)), Vector3(p) + Vector3(0.5, 0, 0.5))])
		elif not ar.has(p + Vector3i.UP) and p.y > Ravina.FUNDO + 3 and dado < 0.20:
			o["enfeites"].append([Grutas.TETO if p.y > Ravina.FUNDO + 4 else Grutas.TETO_BAIXO, p, p + Vector3i.UP, Transform3D(giro.scaled(Vector3.ONE * (0.8 + dado * 3.0)), Vector3(p) + Vector3(0.5, 1.0, 0.5))])
	o["luzes"].append({"pos": meio + Vector3(0, 0.9, 0), "cor": VERDES[0], "forca": 1.3, "alcance": 11.0})
	o["lago"] = {"celulas": molhadas.keys().filter(func(p: Vector3i) -> bool: return p.y == Ravina.FUNDO - 1), "meio": meio}

# Onde a rocha entre a trilha e a sala é mais fina, ali sopra: dois blocos em pé, com a rachadura do lado da trilha.
static func _tapar(r: Ravina, s: Array, o: Dictionary, ar: Dictionary) -> void:
	var pisa := r.trilha_em(float(s[1]))
	var blocos: Dictionary = o["blocos"]
	var menor := _fresta(r, s, blocos, ar)
	if menor.is_empty():
		return
	var tampa: Array[Vector3i] = []
	for k in range(0, int(menor["n"]) - 1):
		for alto in 2:
			var p: Vector3i = menor["face"] - (menor["pra"] as Vector3i) * k + Vector3i.UP * alto
			tampa.append(p)
			blocos[p] = Mundo.Bloco.PEDRA
	o["sopro"] = {"face": menor["face"], "pra": menor["pra"], "tampa": tampa}
	var fundo := _chao(ar, r.coluna(float(s[1]), s[2] * (r.largo(float(s[1])) + 7.2)), pisa)
	if fundo != Vector3i.MIN:
		var giro := posmod(roundi(atan2(-r._lado.x * s[2], -r._lado.y * s[2]) / (PI / 2.0)), 4)
		o["baus"].append({"pos": fundo, "giro": giro, "tem": {"cristal": 4, "lingote_ferro": 3, "bronze": 2, "remedio": 2, "flecha": 8}})
	for lugar: Array in [[-1.9, 5.6], [2.0, 6.4]]:
		var p := _chao(ar, r.coluna(float(s[1]) + lugar[0], s[2] * (r.largo(float(s[1])) + lugar[1])), pisa)
		if p != Vector3i.MIN and p != fundo:
			o["objetos"].append({"tipo": "cristal_luz" if lugar[0] < 0 else "veio_ferro_rico", "pos": p})

# {n: blocos de rocha até a trilha, mais um; face, pra: a célula do lado da trilha e pra onde ela olha}, ou {} se não tem por onde.
static func _fresta(r: Ravina, s: Array, blocos: Dictionary, ar: Dictionary) -> Dictionary:
	var pisa := r.trilha_em(float(s[1]))
	var menor := {}
	for p: Vector3i in ar:
		if absi(p.y - pisa) > 1 or ar.has(p + Vector3i.DOWN):
			continue
		for d: Vector3i in Ravina.LADOS:
			var n := 1
			while n < 6 and _rocha(blocos, ar, p + d * n) and _rocha(blocos, ar, p + d * n + Vector3i.UP):
				n += 1
			var fora := p + d * n
			var de_lado := Vector3i(d.z, 0, d.x)
			var tapada := 0   # do lado da trilha, quina em volta esconde a rachadura
			for q: Vector3i in [fora + de_lado, fora - de_lado, fora + d]:
				tapada += 0 if blocos.get(q) == Mundo.Bloco.AR else 1
			if n > 1 and n < 6 and n * 2 + tapada * 3 < menor.get("nota", 99) and not ar.has(fora) and blocos.get(fora) == Mundo.Bloco.AR and blocos.get(fora + Vector3i.UP) == Mundo.Bloco.AR and r.na_trilha(fora) \
					and blocos.get(fora + Vector3i.DOWN, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR:
				menor = {"n": n, "face": fora - d, "pra": d, "nota": n * 2 + tapada * 3}
	return menor

static func _rocha(blocos: Dictionary, ar: Dictionary, p: Vector3i) -> bool:
	return not ar.has(p) and blocos.get(p, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR

# Um punhado de cristais nascendo do mesmo lugar, pra cima. qual = 0 ou 1: dois jeitos e duas cores.
static func punhado(qual: int) -> ArrayMesh:
	return Molde.pronto(["geodo", qual], func() -> Molde:
		var m := Molde.new()
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 91 + qual * 7
		var claro: Color = [Color("#c9b4ff"), Color("#b5e6ff")][qual]
		var escuro: Color = [Color("#6a48c8"), Color("#3f7fc4")][qual]
		for k in 5:
			var alto := 0.62 if k == 0 else sorte.randf_range(0.24, 0.46)
			var grosso := alto * 0.24
			var pende := Vector3(sorte.randf_range(-0.55, 0.55), 1.0, sorte.randf_range(-0.55, 0.55)).normalized() if k > 0 else Vector3(0.08, 1, 0.05).normalized()
			var pe := Vector3(cos(k * 1.7), 0, sin(k * 1.7)) * (0.0 if k == 0 else 0.21) - pende * 0.14
			Torno.tubo(m, PackedVector3Array([pe, pe + pende * alto * 0.72, pe + pende * (alto + 0.14)]), [grosso * 0.86, grosso, 0.0], 5, [escuro.lerp(claro, 0.35 + 0.1 * k), claro])
		return m).malha()
