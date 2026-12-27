extends MovelDeMasmorra
class_name TeiaDoVao
# A teia que fecha um vão da árvore oca. Lâmina corta em três golpes; fogo na mão queima de uma vez, e o fogo corre pra teia do lado. Com o que for, rasga: ninguém fica preso.

const CORTES := 3.0
const RASGA := 0.5           # do corte de uma lâmina, com qualquer outra coisa
const CORRE_A := 4.5         # m de uma teia até a outra
const CORRE_EM := 0.3        # s
const SOME_S := 0.55
const SENTE_A := 1.6         # m: treme quando alguém encosta
const FOGO := [&"tocha"]

var porta := -1
var inteira := CORTES
var _sai := -1.0             # s desde que começou a sumir; -1 = está de pé
var _queima := false
var _sacode := 0.0
var _t := 0.0
var _no_x := false
var _tam := Vector2i.ZERO

static func chave(qual: int) -> String:
	return "teia %d" % qual

func por(da: Masmorra, qual: int) -> void:
	masmorra = da
	porta = qual
	var v := da.planta.portas[qual]
	_tam = Alvenaria.VAO.get(v.liga, Alvenaria.VAO_COMUM)
	_no_x = Lote.girar(Vector3i(v.lado.x, 0, v.lado.y), da.giro).z != 0
	sala = v.ate
	configurar("teia", da.no_mundo(v.onde))

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Mata.teia(_tam.x * 2 + 1.5, _tam.y + 0.3)
	_corpo.rotation.y = 0.0 if _no_x else PI / 2.0
	_corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_corpo)
	_movel.mesh = _corpo.mesh  # outra, torta, logo atrás: a teia tem fundo
	_movel.position = Vector3(0, 0.05, 0.3)
	_movel.rotation.z = 0.24
	_movel.scale = Vector3.ONE * 0.92
	_movel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.add_child(_movel)

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for k in range(-_tam.x, _tam.x + 1):
		for y in _tam.y:
			lista.append(celula + (Vector3i(k, y, 0) if _no_x else Vector3i(0, y, k)))
	return lista

func caixa() -> AABB:
	var t := Vector3(_tam.x * 2 + 1, _tam.y, 0.4) if _no_x else Vector3(0.4, _tam.y, _tam.x * 2 + 1)
	return AABB(position - Vector3(t.x / 2.0, 0, t.z / 2.0), t)

func tapa(_c: Vector3i) -> bool:
	return _sai < 0

func usado() -> bool:
	return _sai >= 0

func texto_acao() -> String:
	return ""

static func corta(item: StringName) -> float:
	return 1.0 if Acoes.so_luta(item) or Dados.item(item).get("tool", "") == "axe" else RASGA

func golpear(item: StringName, _quem: Jogador = null) -> String:
	if _sai >= 0:
		return ""
	if item in FOGO:
		queimar()
		return ""
	inteira -= corta(item)
	_sacode = 1.0
	Sons.tocar("quebra_folha" if inteira <= 0 else "golpe_folha", position + Vector3.UP)
	if inteira <= 0:
		_sumir(false)
	return "" if corta(item) == 1.0 or inteira <= 0 else "A teia gruda. Lâmina corta, e fogo queima"

func flechado(_id: StringName) -> bool:
	_sacode = 0.6
	return false

func queimar() -> void:
	if _sai >= 0:
		return
	Sons.tocar("acende_lanterna", position + Vector3.UP)
	_sumir(true)

func _sumir(com_fogo: bool) -> void:
	_queima = com_fogo
	_sai = 0.0
	masmorra.estado.ligadas[chave(porta)] = true
	if com_fogo:
		for no: MeshInstance3D in [_corpo, _movel]:
			no.material_override = Mata.brasa()
	if _mundo == null:
		return
	var grade: PortaDeMasmorra = masmorra.vivas.portas.get(porta)
	if grade != null:  # o vão agora é só dela: sem isto a sala não trancava mais
		grade.fincar(_mundo)
	else:
		for c in celulas():
			_mundo.desocupou.emit(c)

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	_t += dt
	if _sai < 0:
		if _sacode < 0.35 and Jogo.pessoas.any(func(p: Pessoa) -> bool: return is_instance_valid(p) and p.corpo != null and p.corpo.position.distance_to(position) < SENTE_A):
			_sacode = 0.35
		_sacode = maxf(0.0, _sacode - dt * 1.4)
		_corpo.scale = Vector3(1.0 + sin(_t * 31.0) * 0.025 * _sacode, 1.0 + sin(_t * 27.0 + 1.0) * 0.03 * _sacode, 1.0 + sin(_t * 23.0) * 2.2 * _sacode)
		return
	var antes := _sai
	_sai += dt
	var t := clampf(_sai / SOME_S, 0.0, 1.0)
	_corpo.scale = Vector3(1.0 - 0.55 * t * t, 1.0 - 0.94 * t * t, 1.0 + t * 2.0)
	_corpo.position.y = _tam.y * t * t
	if _queima and antes < CORRE_EM and _sai >= CORRE_EM:
		for m in masmorra.vivas.moveis:
			if m is TeiaDoVao and m != self and m.position.distance_to(position) < CORRE_A:
				(m as TeiaDoVao).queimar()
	if t >= 1.0:
		masmorra.vivas.moveis.erase(self)
		arrancar()
