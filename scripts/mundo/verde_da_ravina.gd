extends Node3D
class_name VerdeDaRavina
# O que cresce na parede da ravina: cipó pendurado na borda, raiz saindo da terra, musgo na pedra e escorrendo da beira das saliências, samambaia. Só enfeite: não ocupa célula nem colide.
# Uma malha por pedaço de 16 x 16, com tudo junto: cada pedaço são dois desenhos, as peças e o musgo pintado. O que perdeu o apoio, ou ficou dentro de um bloco, não aparece.

enum { CIPO, RAIZ, MUSGO, FRANJA, SAMAMBAIA }
const JEITOS := {CIPO: 3, RAIZ: 3, SAMAMBAIA: 2}   # variantes de cada peça; o musgo e a franja são pintados
const VE_ATE := 60.0
const VERDES := [Color("#4f7f35"), Color("#6a9a42"), Color("#3f6b34")]
const NA_PEDRA := 0.012   # m entre o musgo e a pedra
const MADEIRA := Color("#6b4a30")

var _mundo: Mundo
var _tudo: Dictionary = {}   # Vector2i do pedaço -> [[o que, célula, apoio, Transform3D]]
var _nos: Dictionary = {}
var _sujos: Dictionary = {}
static var _musgo: ShaderMaterial

static func material_do_musgo() -> ShaderMaterial:
	if _musgo == null:
		_musgo = ShaderMaterial.new()
	_musgo.shader = load("res://scripts/mundo/musgo%s.gdshader" % ("_leve" if Qualidade.agora()["pintura_leve"] else ""))
	_musgo.set_shader_parameter("tintas", Relva.material().get_shader_parameter("tintas"))
	return _musgo

func montar(mundo: Mundo, lista: Array) -> void:
	_mundo = mundo
	for e: Array in lista:
		_tudo.get_or_add(Mundo.pedaco(e[1].x, e[1].z), []).append(e)
	for c: Vector2i in _tudo:
		_sujos[c] = true
	Eventos.bloco_mudou.connect(func(p: Vector3i) -> void:
		for q: Vector3i in [p, p + Vector3i.LEFT, p + Vector3i.RIGHT, p + Vector3i.BACK, p + Vector3i.FORWARD]:
			if _tudo.has(Mundo.pedaco(q.x, q.z)):
				_sujos[Mundo.pedaco(q.x, q.z)] = true)
	Eventos.qualidade_mudou.connect(func() -> void: material_do_musgo())
	mundo.recarregado.connect(func() -> void:
		for c: Vector2i in _tudo:
			_sujos[c] = true)

# Um pedaço por quadro.
func _process(_dt: float) -> void:
	if not _sujos.is_empty():
		var c: Vector2i = _sujos.keys()[0]
		_sujos.erase(c)
		_refazer(c)

func _refazer(c: Vector2i) -> void:
	var m := Malha.new()
	var musgo := Malha.new()
	var pe := Vector3(_tudo[c][0][1]) + Vector3.ONE * 0.5   # na pintura do celular cada objeto tem um claro só, medido no pé dele: tem que ser aqui dentro, e não na origem do mundo
	for e: Array in _tudo[c]:
		if _mundo.solido(e[2]) and not _mundo.solido(e[1]):
			por(e, pe, m, musgo, _mundo.solido)
	if not _nos.has(c):
		var no := MeshInstance3D.new()
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.visibility_range_end = VE_ATE
		no.position = pe
		add_child(no)
		_nos[c] = no
	_nos[c].mesh = musgo.fechar(m.fechar(), material_do_musgo())

# Um deles, contado a partir de pe: as peças vão pra m, e o que é pintado (ver musgo.gdshaderinc), pra musgo. solido: Vector3i -> bool.
static func por(e: Array, pe: Vector3, m: Malha, musgo: Malha, solido: Callable) -> void:
	if e[0] == MUSGO:
		_na_parede(musgo, e[1], e[2], pe, solido)
	elif e[0] == FRANJA:
		_na_beira(musgo, e[1], Vector3((e[3] as Transform3D).basis.z.round()), pe)
	else:
		m.somar(molde(e[0], posmod(hash(e[1]), JEITOS[e[0]])), (e[3] as Transform3D).translated(-pe))

# Uma mancha de 1,5 m no meio da face, que para onde a pedra para: do lado em que a parede não continua no mesmo plano, ela acaba no fim do bloco.
static func _na_parede(musgo: Malha, celula: Vector3i, pedra: Vector3i, pe: Vector3, solido: Callable) -> void:
	var pra := Vector3(celula - pedra)
	var eixo := Vector3i(0, 0, 1) if pra.x != 0.0 else Vector3i(1, 0, 0)
	var segue := func(d: Vector3i) -> bool: return solido.call(pedra + d) and not solido.call(celula + d)
	var de := Vector2(-0.75 if segue.call(-eixo) else -0.5, -0.75 if segue.call(Vector3i.DOWN) else -0.5)
	var ate := Vector2(0.75 if segue.call(eixo) else 0.5, 0.75 if segue.call(Vector3i.UP) else 0.5)
	for canto: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if not segue.call(eixo * canto.x + Vector3i.UP * canto.y):   # o do canto falta: na altura, não passa
			if canto.y < 0:
				de.y = -0.5
			else:
				ate.y = 0.5
	var meio := Vector3(pedra) + Vector3.ONE * 0.5 + pra * (0.5 + NA_PEDRA) - pe
	var cantos := [Vector2(de.x, de.y), Vector2(ate.x, de.y), Vector2(ate.x, ate.y), Vector2(de.x, ate.y)]
	_quadro(musgo, cantos.map(func(k: Vector2) -> Vector3: return meio + Vector3(eixo) * k.x + Vector3.UP * k.y), pra, cantos.map(func(k: Vector2) -> Vector2: return (k + Vector2.ONE * 0.75) / 1.5), 0, posmod(hash(celula), 256))

# O tapete na beira de uma saliência, 75 cm pra trás dela, e o que escorre pela frente. pra = pra que lado o chão cai.
static func _na_beira(musgo: Malha, celula: Vector3i, pra: Vector3, pe: Vector3) -> void:
	var beira := Vector3(celula) + Vector3(0.5, NA_PEDRA, 0.5) + pra * 0.5 - pe
	var eixo := Vector3(0, 0, 0.5) if pra.x != 0.0 else Vector3(0.5, 0, 0)
	var rumo := (0 if pra.x > 0.0 else 1) if pra.x != 0.0 else (2 if pra.z > 0.0 else 3)
	var tras := 0.0 if rumo % 2 == 0 else 1.0   # o canto de trás, na conta do quadro, que cresce com x e com z
	var semente := posmod(hash(celula), 256)
	var fundo := beira - pra * 0.75
	var onde := [Vector2(tras, 0), Vector2(tras, 1), Vector2(1.0 - tras, 1), Vector2(1.0 - tras, 0)]
	var frente := beira + pra * NA_PEDRA   # o tapete vai até ela, senão a quina abre uma fresta
	_quadro(musgo, [fundo - eixo, fundo + eixo, frente + eixo, frente - eixo], Vector3.UP, onde if rumo < 2 else onde.map(func(k: Vector2) -> Vector2: return Vector2(k.y, k.x)), 4 + rumo, semente)
	var cai := Vector3.DOWN * 0.625
	_quadro(musgo, [frente + cai - eixo, frente + cai + eixo, frente + eixo, frente - eixo], pra, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], 8, semente)

# marca = o tipo * 4 + o rumo, como o musgo.gdshaderinc lê
static func _quadro(musgo: Malha, pontos: Array, normal: Vector3, onde: Array, marca: int, semente: int) -> void:
	var cores := onde.map(func(k: Vector2) -> Color: return Color(k.x, k.y, marca / 255.0, semente / 255.0))
	if (pontos[1] - pontos[0]).cross(pontos[2] - pontos[0]).dot(normal) > 0.0:   # a frente é a que gira como o relógio
		pontos.reverse()
		cores.reverse()
	musgo.quadro(pontos, normal, cores)

# Cada um nasce no plano da parede (z = 0, olhando pra +z) ou em cima do chão, com o apoio atrás ou embaixo.
static func molde(qual: int, jeito: int) -> Molde:
	return Molde.pronto(["verde da ravina", qual, jeito], func() -> Molde:
		var m := Molde.new()
		var sorte := RandomNumberGenerator.new()
		sorte.seed = 311 + qual * 17 + jeito
		match qual:
			CIPO:
				_cipo(m, sorte)
			RAIZ:
				_raiz(m, sorte)
			SAMAMBAIA:
				_samambaia(m, sorte)
		return m)

static func _folha(m: Molde, pe: Vector3, pra: Vector3, larga: float, cor: Color) -> void:
	var lado := pra.cross(Vector3(0.2, 1, 0.3)).normalized() * larga
	var meio := pe + pra * 0.55
	m.triangulo(pe, meio + lado, pe + pra, cor)
	m.triangulo(pe, pe + pra, meio - lado, cor.darkened(0.12))

# Três fios que passam por cima da borda e descem, com folha dos dois lados. Um metro de altura vira o que o tamanho mandar.
static func _cipo(m: Molde, sorte: RandomNumberGenerator) -> void:
	for f in 3:
		var x := (f - 1) * 0.27 + sorte.randf_range(-0.07, 0.07)
		var fim := -sorte.randf_range(1.0, 2.6)
		var pontos := PackedVector3Array([Vector3(x * 0.9, 0.02, -0.10), Vector3(x, 0.05, 0.04)])
		var n := 3
		for k in n:
			var t := (k + 1.0) / n
			pontos.append(Vector3(x + sin(t * 5.0 + f) * 0.07, fim * t, 0.07 + sorte.randf_range(-0.02, 0.05)))
		Torno.tubo(m, pontos, [0.02, 0.036, 0.032, 0.025, 0.0], 3, [VERDES[2]])
		for k in range(1, 8):
			var t := k / 8.0
			var pe := Vector3(x + sin(t * 5.0 + f) * 0.07, fim * t, 0.07)
			var de_lado := 1.0 if k % 2 == 0 else -1.0
			_folha(m, pe, Vector3(de_lado * 0.19, -0.08, 0.08) * sorte.randf_range(0.8, 1.35), 0.075, VERDES[k % 2])

# Raiz grossa que sai da terra, desce torta e abre em duas.
static func _raiz(m: Molde, sorte: RandomNumberGenerator) -> void:
	for f in 2:
		var x := sorte.randf_range(-0.22, 0.22)
		var fim := sorte.randf_range(0.7, 1.3)
		var vai := sorte.randf_range(-0.3, 0.3)
		var no := Vector3(x + vai * 0.5, -fim * 0.5, 0.16)
		Torno.tubo(m, PackedVector3Array([Vector3(x, 0.10, -0.12), Vector3(x + vai * 0.15, -0.04, 0.13), no, Vector3(x + vai, -fim, 0.10)]), [0.07, 0.062, 0.042, 0.0], 4, [MADEIRA, MADEIRA.lightened(0.08), MADEIRA.darkened(0.1)])
		Torno.tubo(m, PackedVector3Array([no, no + Vector3(-vai * 0.7, -fim * 0.24, 0.07), no + Vector3(-vai * 1.1 + 0.08, -fim * 0.44, 0.02)]), [0.036, 0.024, 0.0], 3, [MADEIRA])

static func _samambaia(m: Molde, sorte: RandomNumberGenerator) -> void:
	for k in 6:
		var a := TAU * k / 6.0 + sorte.randf_range(-0.3, 0.3)
		var pra := Vector3(cos(a), 0, sin(a))
		var longe := sorte.randf_range(0.34, 0.55)
		var lado := Vector3(-pra.z, 0, pra.x) * 0.075
		var meio := pra * longe * 0.5 + Vector3(0, longe * 0.75, 0)
		var ponta := pra * longe + Vector3(0, longe * 0.45, 0)
		var tom: Color = VERDES[k % 3]
		for vira: float in [1.0, -1.0]:
			m.triangulo(Vector3.ZERO, meio + lado * vira, meio - lado * vira, tom)
			m.triangulo(meio - lado * vira, meio + lado * vira, ponta, tom.lightened(0.07))

# O que vai em cada face da parede: [[o que, célula, apoio, Transform3D]]. Só conta. abertas = as colunas do rasgo: dentro das salas não cresce nada disto.
static func plantar(r: Ravina, blocos: Dictionary, abertas: Dictionary, terra: Object) -> Array:
	var lista: Array = []
	for p: Vector3i in blocos:
		if blocos[p] != Mundo.Bloco.AR or not abertas.has(Vector2i(p.x, p.z)):
			continue
		var g: int = terra.nasceu(p.x, p.z)
		var embaixo := p + Vector3i.DOWN
		var tem_chao: bool = blocos.get(embaixo, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR
		var sorte := Gerador._hash(r.semente + p.y * 19, p.x + 2100, p.z + 2100)
		if tem_chao and p.y < g and blocos.get(embaixo, Mundo.Bloco.PEDRA) == Mundo.Bloco.PEDRA:
			if sorte < 0.09 and not r.na_trilha(p):
				lista.append([SAMAMBAIA, p, embaixo, Transform3D(Basis(Vector3.UP, sorte * 70.0).scaled(Vector3.ONE * (0.8 + sorte * 6.0)), Vector3(p) + Vector3(0.5, 0, 0.5))])
			for d in Ravina.LADOS:   # a beira da saliência: dali pra lá o chão cai
				if blocos.get(p + d) == Mundo.Bloco.AR and blocos.get(p + d + Vector3i.DOWN) == Mundo.Bloco.AR and _umida(r, p) > 0.42:
					lista.append([FRANJA, p, embaixo, Transform3D(_pra(d), Vector3(p) + Vector3(0.5, 0, 0.5) + Vector3(d) * 0.5)])
		for d in Ravina.LADOS:       # a parede do lado de lá olha pra cá: d aponta pra ela
			var pedra := p + d
			if blocos.get(pedra, Mundo.Bloco.PEDRA) == Mundo.Bloco.AR:
				continue
			var alto: int = terra.nasceu(pedra.x, pedra.z)
			if pedra.y > alto:
				continue
			var dado := Gerador._hash(r.semente + p.y * 23 + d.x * 5 + d.z * 9, p.x + 2500, p.z + 2500)
			var na_face := Vector3(p) + Vector3(0.5, 0.5, 0.5) + Vector3(d) * 0.5
			var falta := alto - pedra.y
			if falta == 0 and dado < 0.24 and blocos.get(p + Vector3i.DOWN * 2, Mundo.Bloco.PEDRA) == Mundo.Bloco.AR:
				lista.append([CIPO, p, pedra, Transform3D(_pra(-d).scaled_local(Vector3(1.0, 0.75 + dado * 5.5, 1.0)), na_face + Vector3(0, 0.5, 0))])
			elif falta in [1, 2] and dado < 0.13:
				lista.append([RAIZ, p, pedra, Transform3D(_pra(-d).scaled_local(Vector3.ONE * (0.9 + dado * 5.0)), na_face)])
			elif falta > 3 and not tem_chao and blocos.get(pedra, Mundo.Bloco.PEDRA) == Mundo.Bloco.PEDRA and dado < 0.45 * clampf((_umida(r, pedra) - 0.54) * 6.0, 0.0, 1.0):
				lista.append([MUSGO, p, pedra, Transform3D(_pra(-d), na_face)])
	return lista

# Manchas de umidade: o musgo vem em lugares, e não espalhado por igual.
static func _umida(r: Ravina, p: Vector3i) -> float:
	return Gerador._noise(r.semente + 71, (p.x + p.z) / 5.0 + 300.0, p.y / 4.0 + (p.x - p.z) / 9.0 + 300.0)

# Vira +z pra d.
static func _pra(d: Vector3i) -> Basis:
	return Basis(Vector3.UP, atan2(float(d.x), float(d.z)))
