extends MovelDeMasmorra
class_name FioQueSobe
# O atalho da árvore oca: um fio do poço da chave mestra até o salão. Só aparece em cima depois que alguém subiu por ele: aí vale pros dois lados.

const CHAVE := "fio"

var outro: FioQueSobe
var de_baixo := false
var _t := 0.0

func _visual() -> void:
	_corpo = MeshInstance3D.new()
	_corpo.mesh = Mata.fio_que_sobe()
	add_child(_corpo)

func ligado() -> bool:
	return masmorra.estado.ligadas.has(CHAVE) or masmorra.estado.vitorias > 0

func vale() -> bool:
	return masmorra.estado.feitas.has(sala) if de_baixo else ligado()

func tapa(_c: Vector3i) -> bool:
	return false

func texto_acao() -> String:
	return "" if not vale() else "Subir pelo fio" if de_baixo else "Descer pelo fio"

func interagir(quem: Node = null) -> void:
	var j: Jogador = quem as Jogador if quem != null else Jogo.jogador
	if not vale() or outro == null or j == null:
		return
	masmorra.estado.ligadas[CHAVE] = true
	Sons.tocar("estica", position + Vector3.UP)
	j._pular_pra(Trilha.meio(outro.chega()))
	Sons.tocar("quebra_folha", outro.position + Vector3.UP)

# Onde se cai do lado deste: do lado do fio, na célula livre mais perto do meio da sala.
func chega() -> Vector3i:
	var meio := masmorra.meio_da_sala(sala)
	var lados := Trilha.LADOS.duplicate()
	lados.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return Vector3(celula + a).distance_to(meio) < Vector3(celula + b).distance_to(meio))
	for l: Vector3i in lados:
		if not _mundo.barra(celula + l) and _mundo.solido(celula + l + Vector3i.DOWN):
			return celula + l
	return celula

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	_t += dt
	_corpo.visible = vale()
	_corpo.rotation = Vector3(sin(_t * 1.3) * 0.02, 0, cos(_t * 1.1) * 0.02)
