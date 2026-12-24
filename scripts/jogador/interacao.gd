extends RefCounted
class_name Interacao

const ALCANCE := 3.0
const ATRASO_LARGADO := 2.0

var jogador: Jogador

func _init(dono: Jogador) -> void:
	jogador = dono

# O interagível sob a mira e perto, ou null.
func alvo(quem: Jogador = null) -> Node:
	var autor := quem if quem != null else jogador
	var no: Node3D = autor.alvo.get("objeto")
	if no == null or not no.is_in_group("interagivel") or no.texto_acao() == "":
		return null
	return no if no.position.distance_to(autor.corpo.position) < ALCANCE else null

func interagir(quem: Jogador = null) -> void:
	_pedir(&"interagir", quem if quem != null else jogador)

func largar() -> void:
	_pedir(&"largar", jogador)

func arar() -> String:
	return _pedir(&"arar", jogador)

func semear() -> String:
	return _pedir(&"semear", jogador)

# Da mochila pra dentro da máquina, e de volta. "" ou o motivo.
func guardar(e: Estrutura, que: StringName, n: int) -> String:
	return Pedidos.aplicar({"tipo": &"guardar", "quem": jogador, "item": jogador.mao(), "celula": e.celula, "que": que, "n": n}, _passar)

func retirar(e: Estrutura, que: StringName, n: int) -> String:
	return Pedidos.aplicar({"tipo": &"retirar", "quem": jogador, "item": jogador.mao(), "celula": e.celula, "que": que, "n": n}, _passar)

func _passar(pedido: Dictionary) -> String:
	var mochila: Inventario = pedido["quem"].inventario
	var dentro: Variant = Jogo.fabrica.peca(Jogo.construcao.em(pedido["celula"]))
	var que: StringName = pedido["que"]
	var n := mini(pedido["n"], mochila.contar(que))
	if pedido["tipo"] == &"guardar":
		var foi: int = n - dentro.inserir(que, n)
		mochila.remover(que, foi)
		return "" if foi > 0 else "Isso não vai aí, ou já está cheio"
	n = mini(pedido["n"], dentro.conteudo().get(que, 0))
	while n > 0 and not mochila.cabe(que, n):
		n -= 1
	mochila.adicionar(que, dentro.tirar(que, n))
	return "" if n > 0 else "Mochila cheia"

func _pedir(tipo: StringName, autor: Jogador) -> String:
	return Pedidos.aplicar({
		"tipo": tipo, "celula": autor.alvo.get("bloco"), "face": autor.alvo.get("normal"),
		"alvo": autor.alvo, "item": autor.mao(), "quem": autor
	}, _aplicar_pedido)

func _aplicar_pedido(pedido: Dictionary) -> String:
	var autor: Jogador = pedido["quem"]
	match pedido["tipo"]:
		&"interagir":
			var no: Node3D = pedido["alvo"].get("objeto")
			if no.is_in_group("interagivel") and no.texto_acao() != "":
				no.interagir(autor)
		&"largar":
			var id := autor.mao()
			if id == &"" or not autor.tirar_da_mao():
				return ""
			var frente := autor.camera_rig.direcao(Vector2(0, -1))
			var onde := autor.corpo.position + Vector3(0, 1.0, 0)
			if not autor.corpo.mundo.solido(Vector3i((onde + frente).floor())):
				onde += frente
			Jogo.drops.soltar(id, 1, onde, ATRASO_LARGADO)
		&"arar":
			var chao: Vector3i = pedido["celula"]
			if autor.corpo.mundo.bloco(chao) not in [Mundo.Bloco.TERRA, Mundo.Bloco.GRAMA]:
				return "Só dá pra plantar na terra"
			var p := chao + Vector3i.UP
			var problema: String = Jogo.construcao.pode_colocar(&"canteiro", p)
			if problema == "":
				Jogo.construcao.colocar(&"canteiro", p, 0)
			return problema
		&"semear":
			var canteiro: Estrutura = pedido["alvo"].get("objeto") as Estrutura
			if canteiro == null or canteiro.tipo != "canteiro":
				return "Não dá pra plantar aqui"
			if canteiro.cultura != "":
				return "Já tem planta aqui"
			var semente: Variant = Dados.item(autor.mao()).get("seed")
			if semente == null:
				return "Precisa de semente"
			canteiro.plantar(semente, Jogo.tempo)
			autor.tirar_da_mao()
			Eventos.plantou.emit(canteiro.cultura)
	return ""
