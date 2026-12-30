extends RefCounted
# Enquanto os pedidos não viajam, quem visita só passeia: nada que ele aperte muda a ilha, nem a mochila dele.

const Resumo := preload("res://tests/resumo_da_ilha.gd")
const TIPOS := [&"quebrar", &"colocar", &"golpear", &"interagir", &"arar", &"semear", &"largar", &"ligar", &"guardar", &"retirar", &"bau", &"marcador", &"peca", &"melhorar", &"escolher", &"desligar",
	&"barco", &"atirar", &"pescar", &"portal", &"fabricar", &"abrir", &"levar", &"organizar", &"guardar_perto"]

func _abrir() -> Principal:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

# Visitando de verdade: a ilha veio de um retrato.
func _visitar() -> Principal:
	Junto.sair()
	Junto.recado = ""
	Jogo.semente = 777
	var p := _abrir()
	Jogo.construcao.achado(&"bau", Vector3i(131, Jogo.mundo.altura(131, 126), 126), 0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Visita.retrato()))
	p.free()
	Salvar.receber(d)
	return _abrir()

func _fechar(p: Principal) -> void:
	for acao: String in ["quebrar", "colocar", "largar", "interagir"]:
		Input.action_release(acao)
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

# As dicas que ele já leu ficam anotadas só no aparelho dele: não é a ilha.
func _mudou(antes: Dictionary, p: Principal) -> Array:
	return Resumo.difere(antes, Resumo.tirar(p)).filter(func(k: String) -> bool: return k != "s_progressao")

func test_nenhum_pedido_vale() -> bool:
	var p := _visitar()
	var j := Jogo.jogador
	var fez := [0]
	var ruins := []
	for tipo: StringName in TIPOS:
		var deu := Pedidos.aplicar({"tipo": tipo, "quem": j, "item": j.mao(), "celula": Vector3i(128, 40, 128), "face": Vector3i.UP}, func(_p: Dictionary) -> String:
			fez[0] += 1
			return "")
		if deu != Pedidos.SO_PASSEIO:
			ruins.append(tipo)
	_fechar(p)
	return fez[0] == 0 and ruins.is_empty()

func test_apertando_tudo_nada_muda() -> bool:
	var p := _visitar()
	var j := Jogo.jogador
	var antes := Resumo.tirar(p)
	var mochila := JSON.stringify(j.inventario.salvar())
	var chao := Vector3i(j.corpo.position.floor()) + Vector3i(1, -1, 0)
	var alvo := {"bloco": chao, "normal": Vector3i.UP, "objeto": null}
	var bau := Jogo.construcao.em(Vector3i(131, Jogo.mundo.altura(131, 126), 126))
	var respostas := [j.acoes.golpear(alvo, j), j.acoes.colocar(alvo.merged({"objeto": bau}, true), j), j.acoes.golpear({"bloco": bau.celula, "normal": Vector3i.UP, "objeto": bau}, j),
		j.interacao.guardar_perto(), j.interacao.mexer_no_bau(bau, 0, &"clique")]
	for acao: String in ["quebrar", "colocar", "largar", "interagir"]:
		Input.action_press(acao)
		for i in 40:
			await Engine.get_main_loop().physics_frame
		Input.action_release(acao)
	var certo := [respostas.count(Pedidos.SO_PASSEIO) >= 4, _mudou(antes, p).is_empty(), JSON.stringify(j.inventario.salvar()) == mochila]
	# desmaiar também não deixa corpo na ilha do outro
	j.status.vida = 0.0
	for i in 4:
		await Engine.get_main_loop().process_frame
	certo.append(Jogo.caidos.lista.is_empty() and j.status.vida > 50.0 and JSON.stringify(j.inventario.salvar()) == mochila)
	if certo.has(false):
		print("passeio: ", certo, respostas, _mudou(antes, p), " vida ", j.status.vida)
	_fechar(p)
	return not certo.has(false)

# Peladinho, como quem começa a partida (D323).
func test_quem_visita_chega_sem_item_nenhum() -> bool:
	var p := _visitar()
	var j := Jogo.jogador
	var certo := j.inventario.slots.all(func(s: Variant) -> bool: return s == null) and j.inventario.preso == null and j.mao() == &"" and not j.vestido() and not Jogo.mando
	_fechar(p)
	return certo and Jogo.mando
