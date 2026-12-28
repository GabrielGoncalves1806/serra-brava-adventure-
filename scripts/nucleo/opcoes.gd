extends RefCounted
class_name Opcoes
# Gostos da pessoa, não da partida: ficam num arquivo próprio, fora do save.

const PADRAO := {"geral": 0.8, "efeitos": 1.0, "musica": 0.6, "sensibilidade": 1.0, "inverter_y": false, "campo_visao": 60.0,
	"qualidade": -1, "mostrar_fps": false, "modo_toque": 0, "inclina_camera": true, "botoes": {}, "minimapa": true, "numero_do_golpe": true, "dicas": true,
	"teclas": {}, "botoes_do_controle": {}, "fogo_reduzido": false, "nome_junto": "", "numero_junto": "", "endereco_junto": "",
	"resolucao": -1.0, "sombra_do_sol": -1, "sombra_das_tochas": -1, "distancia": -1}  # qualidade -1 = pelo aparelho; toque 0 = split, 1 = touch
const CANAIS := {"geral": &"Master", "efeitos": &"Efeitos", "musica": &"Musica"}

# sem janela (testes) nunca lê nem grava o arquivo de verdade
static var arquivo := "user://opcoes.cfg" if DisplayServer.get_name() != "headless" else "user://opcoes_teste_%d.cfg" % OS.get_process_id()
static var _valores: Dictionary = {}

static func pegar(chave: String) -> Variant:
	if _valores.is_empty():
		carregar()
	return _valores[chave]

static func mudar(chave: String, valor: Variant) -> void:
	pegar(chave)
	_valores[chave] = valor
	if CANAIS.has(chave):
		_ajustar_volume(chave)
	elif chave == Particulas.CHAVE:
		Particulas.aplicar()

static func guardar() -> void:
	var c := ConfigFile.new()
	for chave: String in PADRAO:
		c.set_value("opcoes", chave, pegar(chave))
	c.save(arquivo)

# Lê o arquivo e põe os volumes no lugar. Valor estranho no arquivo vira o padrão.
static func carregar() -> void:
	var c := ConfigFile.new()
	c.load(arquivo)
	for chave: String in PADRAO:
		var v: Variant = c.get_value("opcoes", chave, PADRAO[chave])
		_valores[chave] = v if typeof(v) == typeof(PADRAO[chave]) else PADRAO[chave]
	for chave: String in CANAIS:
		_ajustar_volume(chave)
	Teclas.aplicar()

static func _ajustar_volume(chave: String) -> void:
	var canal := AudioServer.get_bus_index(CANAIS[chave])
	var v: float = clampf(_valores[chave], 0.0, 1.0)
	AudioServer.set_bus_mute(canal, v <= 0.0)
	AudioServer.set_bus_volume_db(canal, linear_to_db(maxf(v * v, 0.0001)))  # ao quadrado: a metade da barra soa como metade
