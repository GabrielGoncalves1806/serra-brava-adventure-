extends Control
class_name PlantaNaTela
# A dungeon vista de cima, no lugar do mapa: só as salas em que já se pisou, com as portas, as chaves e o que ficou por pegar. Norte pra cima.

const METROS := 62.0       # quantos cabem de lado a lado
const FUNDO := Color("#120f14")
const CHAO := Color("#5d564b")
const AQUI := Color("#8f8069")
const BEIRA := Color("#c9b891")
const COR := {Planta.Liga.ABERTA: CHAO, Planta.Liga.CHAVE: Color("#e0a93a"), Planta.Liga.MESTRA: Color("#d8452f"), Planta.Liga.ATALHO: Color("#9aa3ab")}
const GRADE := Color("#e8edf2")
const OUTRO_ANDAR := 3.0   # m: sala com o chão mais longe que isto do meu aparece apagada, por baixo

var masmorra: Masmorra     # null = lá fora
var _aqui := Vector2.ZERO
var _sala := -1
var _alto := 0.0
var _antes := []
var _beiras: Dictionary = {}  # sala de forma livre -> os pedaços do contorno dela, dois pontos cada, em blocos do mundo
var _de_quem: Masmorra

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

# A dungeon em que a pessoa está, ou null: as salas, os vãos e a escada, embaixo do chão.
static func de(quem: Jogador) -> Masmorra:
	if Jogo.masmorras == null:
		return null
	var p := quem.corpo.position + Vector3.UP * 0.5
	for m in Jogo.masmorras.lista:
		if m.vivas != null and not m.em_volta(p).is_empty() and Jogo.mundo.fundo(p) > 0.0:
			return m
	return null

func olhar(m: Masmorra, quem: Jogador) -> void:
	masmorra = m
	visible = m != null
	if m == null:
		return
	_aqui = Vector2(quem.corpo.position.x, quem.corpo.position.z)
	_sala = m.sala_em(quem.corpo.position + Vector3.UP * 0.5)
	_alto = quem.corpo.position.y
	if _de_quem != m:
		_de_quem = m
		_beiras.clear()
	var fechadas := m.vivas.portas.values().filter(func(p: PortaDeMasmorra) -> bool: return p.fechada()).size()
	var agora := [_aqui.snapped(Vector2.ONE * 0.1), _sala, roundi(_alto), size, fechadas, m.estado.vistas.size(), m.estado.pegos.size(), m.estado.feitas.size(), m.estado.vitorias, m.vivas.altar != null and m.vivas.altar.pronto()]
	if agora != _antes:
		_antes = agora
		queue_redraw()

func na_tela(lugar: Vector3) -> Vector2:
	return size / 2.0 + (Vector2(lugar.x, lugar.z) - _aqui) * size.x / METROS

func _caixa(c: AABB) -> Rect2:
	var a := na_tela(c.position)
	return Rect2(a, na_tela(c.end) - a)

func _draw() -> void:
	if masmorra == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), FUNDO)
	var e := masmorra.estado
	var p := masmorra.planta
	for k in p.portas.size():
		var vao := p.portas[k]
		if e.vistas.has(vao.de) or e.vistas.has(vao.ate):
			draw_rect(_caixa(Lote.no_mundo(Alvenaria.vao(vao), masmorra.canto, masmorra.giro)), CHAO.darkened(0.25))
	if p.livre:
		_livres(e.vistas.keys())
	for k: int in e.vistas if not p.livre else {}:
		var r := _caixa(masmorra.miolo(k))
		draw_rect(r, AQUI if k == _sala else CHAO)
		draw_rect(r, BEIRA, false, 2.0)
	for k in p.portas.size():
		if e.vistas.has(p.portas[k].de) or e.vistas.has(p.portas[k].ate):
			_porta(k)
	for k: int in e.vistas:
		_dentro(k)
	if e.vistas.has(Planta.ENTRADA):
		var pe := na_tela(Vector3(masmorra.no_mundo(Alvenaria.pe_da_escada(p))) + Vector3(0.5, 0, 0.5))
		for d: float in [-3.0, 1.0, 5.0]:  # a escada: três riscos
			draw_line(pe + Vector2(-6, d), pe + Vector2(6, d), BEIRA, 2.0)

# A sala está no meu andar?
func perto_de_mim(k: int) -> bool:
	return masmorra.faixas(k).any(func(f: AABB) -> bool: return absf(f.position.y - _alto) <= OUTRO_ANDAR)

# As de forma livre, com o contorno que têm: primeiro as de outro andar, apagadas, e por cima as do meu. Desenha em blocos do mundo, com a escala no pincel: são centenas de pedacinhos.
func _livres(quais: Array) -> void:
	var escala := size.x / METROS
	draw_set_transform(size / 2.0 - _aqui * escala, 0.0, Vector2.ONE * escala)
	for minhas: bool in [false, true]:
		for k: int in quais:
			if perto_de_mim(k) != minhas:
				continue
			for f: AABB in masmorra.faixas(k):
				draw_rect(Rect2(f.position.x, f.position.z, f.size.x, f.size.z), (AQUI if k == _sala else CHAO) if minhas else CHAO.darkened(0.55))
			draw_multiline(beira(k), BEIRA if minhas else BEIRA.darkened(0.55), 2.0 / escala)
	draw_set_transform(Vector2.ZERO)

# O contorno: cada lado de célula que dá na pedra.
func beira(k: int) -> PackedVector2Array:
	if not _beiras.has(k):
		var celulas := {}
		for f: AABB in masmorra.faixas(k):
			for x in range(int(f.position.x), int(f.end.x)):
				for z in range(int(f.position.z), int(f.end.z)):
					celulas[Vector2i(x, z)] = true
		var pontos := PackedVector2Array()
		for c: Vector2i in celulas:
			for lado: Array in [[Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)], [Vector2i(0, 1), Vector2(0, 1), Vector2(1, 1)], [Vector2i(-1, 0), Vector2(0, 0), Vector2(0, 1)]]:
				if not celulas.has(c + lado[0]):
					pontos.append_array([Vector2(c) + lado[1], Vector2(c) + lado[2]])
		_beiras[k] = pontos
	return _beiras[k]

func _porta(k: int) -> void:
	var v: PortaDeMasmorra = masmorra.vivas.portas.get(k)
	if v == null or not v.fechada():
		return
	var c := Lote.no_mundo(Alvenaria.vao(masmorra.planta.portas[k]), masmorra.canto, masmorra.giro)
	var r := _caixa(c).grow(1.0)
	if v.aberta():  # só a grade
		for i in 3:
			var x := r.position + Vector2(r.size.x * (i + 0.5) / 3.0, 0) if r.size.x > r.size.y else r.position + Vector2(0, r.size.y * (i + 0.5) / 3.0)
			draw_line(x, x + (Vector2(0, r.size.y) if r.size.x > r.size.y else Vector2(r.size.x, 0)), GRADE, 2.0)
		return
	draw_rect(r, COR[v.vao.liga])
	draw_rect(r, FUNDO, false, 1.0)
	if v.vao.liga != Planta.Liga.ATALHO:
		draw_circle(r.get_center(), 2.4, FUNDO)

func _dentro(k: int) -> void:
	var meio := _caixa(masmorra.miolo(k)).get_center()
	var viva: SalasVivas.Viva = masmorra.vivas.salas[k]
	if viva.chave != null:
		ChavesNaTela.chave(self, na_tela(viva.chave.position), 0.62, viva.chave.tipo == "mestra")
	for m in masmorra.vivas.moveis:
		if m.sala == k and m.tipo == "arca" and not m.usado():
			var onde := na_tela(m.position)
			draw_rect(Rect2(onde - Vector2(5, 4), Vector2(10, 8)), Color("#b9793f"))
			draw_rect(Rect2(onde - Vector2(5, 1), Vector2(10, 2)), Color("#ffd166"))
	if k == Planta.CHEFE:
		var cor := Color("#ffb84d") if masmorra.vivas.altar.pronto() else COR[Planta.Liga.MESTRA] if not masmorra.estado.feitas.has(k) else BEIRA.darkened(0.3)
		draw_colored_polygon(PackedVector2Array([meio + Vector2(-9, 0), meio + Vector2(0, -6), meio + Vector2(9, 0), meio + Vector2(0, 6)]), cor)
		draw_circle(meio, 2.6, FUNDO)
