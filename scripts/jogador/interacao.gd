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
	var no := alvo(quem)
	if no != null:
		no.interagir(quem if quem != null else jogador)

# Q: joga 1 do item na mão pra frente.
func largar() -> void:
	var id := jogador.mao()
	if id == &"" or not jogador.tirar_da_mao():
		return
	var frente := jogador.camera_rig.direcao(Vector2(0, -1))
	var onde := jogador.corpo.position + Vector3(0, 1.0, 0)
	if not jogador.corpo.mundo.solido(Vector3i((onde + frente).floor())):
		onde += frente
	Jogo.drops.soltar(id, 1, onde, ATRASO_LARGADO)

func arar() -> String:
	var chao: Vector3i = jogador.alvo["bloco"]
	if not jogador.corpo.mundo.bloco(chao) in [Mundo.Bloco.TERRA, Mundo.Bloco.GRAMA]:
		return "Só dá pra plantar na terra"
	var p := chao + Vector3i.UP
	var problema: String = Jogo.construcao.pode_colocar(&"canteiro", p)
	if problema == "":
		Jogo.construcao.colocar(&"canteiro", p, 0)
	return problema

func semear() -> String:
	var canteiro: Estrutura = jogador.alvo["objeto"]
	if canteiro.cultura != "":
		return "Já tem planta aqui"
	canteiro.plantar(Dados.item(jogador.mao())["seed"], Jogo.tempo)
	jogador.tirar_da_mao()
	Eventos.plantou.emit(canteiro.cultura)
	return ""
