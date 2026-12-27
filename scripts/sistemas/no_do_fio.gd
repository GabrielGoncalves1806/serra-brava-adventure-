extends MovelDeMasmorra
class_name NoDoFio
# O nó que prende o casulo do lado de cá. Fogo queima, e sobe pelo fio; lâmina corta em quatro golpes; com o resto, demora o dobro.

const CORTES := 4.0

var ponte: PonteDeCasulo
var inteiro := CORTES
var _sacode := 0.0
var _t := 0.0

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Mata.no_do_fio()
	add_child(_corpo)

func texto_acao() -> String:
	return ""

func golpear(item: StringName, _quem: Jogador = null) -> String:
	if ponte == null or inteiro <= 0 or ponte.usado():
		return ""
	_sacode = 1.0
	ponte._balanca = 1.0
	if item in TeiaDoVao.FOGO:
		inteiro = 0.0
		Sons.tocar("acende_lanterna", position + Vector3.UP)
		ponte.soltar(true)
		return ""
	inteiro -= TeiaDoVao.corta(item)
	Sons.tocar("quebra_folha" if inteiro <= 0 else "estica", position + Vector3.UP)
	if inteiro <= 0:
		ponte.soltar(false)
	return "" if TeiaDoVao.corta(item) == 1.0 or inteiro <= 0 else "O fio é grosso. Lâmina corta, e fogo queima"

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	_t += dt
	_sacode = maxf(0.0, _sacode - dt * 2.0)
	_corpo.rotation = Vector3(sin(_t * 30.0) * 0.12 * _sacode, 0, cos(_t * 26.0) * 0.1 * _sacode)
