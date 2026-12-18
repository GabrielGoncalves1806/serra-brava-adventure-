extends RefCounted
class_name Interacao

const ALCANCE := 3.0
const ATRASO_LARGADO := 2.0

var jogador: Jogador

func _init(dono: Jogador) -> void:
	jogador = dono

# O interagível sob a mira e perto, ou null.
func alvo() -> Node:
	var no: Node3D = jogador.alvo.get("objeto")
	if no == null or not no.is_in_group("interagivel") or no.texto_acao() == "":
		return null
	return no if no.position.distance_to(jogador.corpo.position) < ALCANCE else null

func interagir() -> void:
	var no := alvo()
	if no != null:
		no.interagir(jogador)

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
