extends RefCounted
class_name Visita
# A ilha pra quem chega de fora: o que se manda dela, e o que fica desligado no aparelho dele. Quem decide o mundo é quem hospeda.

const PASSEIO := [&"espada_cobre", &"tocha"]  # na barra, enquanto a visita é só passeio
const CASACO := &"casaco"

# O retrato de agora, sem o que é de quem hospeda: a mochila, a vida e a cama dele não viajam.
# mochila: a dele, se ele já tem uma nesta ilha.
static func retrato(mochila: Inventario = null) -> Dictionary:
	var d := Salvar.retrato()
	var sistemas: Dictionary = d["sistemas"]
	sistemas["jogador"] = _quem_chega(mochila if mochila != null else emprestada())
	for dele: String in ["status", "sono"]:
		sistemas.erase(dele)
	if sistemas.has("barcos"):
		sistemas["barcos"]["a_bordo"] = -1
	return d

# A de quem chega pela primeira vez.
static func emprestada() -> Inventario:
	var mochila := Inventario.do_jogador()
	mochila.calada = true
	for i in PASSEIO.size():
		mochila.slots[i] = {"id": PASSEIO[i], "n": 1}
	mochila.slots[Inventario.CASACO] = {"id": CASACO, "n": 1}
	return mochila

# No formato do save.
static func _quem_chega(mochila: Inventario) -> Dictionary:
	var p := chegada()
	return {"pos": [p.x, p.y, p.z], "olhar": [0.0, 0.0], "camera": CameraRig.Modo.TERCEIRA, "inventario": mochila.salvar(), "corpo": mochila.salvar_corpo(),
		"barra": mochila.salvar_barra(), "lugares": mochila.salvar_lugares(), "bolso": mochila.salvar_bolso(), "selecionado": 0, "estamina": Jogador.FOLEGO}

# Em pé, pertinho de quem hospeda. Sem lugar livre, ou com ele no barco ou sem ninguém jogando aqui, no centro da ilha.
static func chegada() -> Vector3:
	var j := Jogo.jogador
	if j != null and j.barco == null:
		var aqui := Vector3i(j.corpo.position.floor())
		for longe: int in [2, 3, 1]:
			for y: int in [0, 1, -1]:
				for lado: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 1), Vector3i(-1, 0, -1), Vector3i(1, 0, -1), Vector3i(-1, 0, 1)]:
					var c := aqui + lado * longe + Vector3i(0, y, 0)
					if Sono._cabe(c):
						return Sono._no_meio(c)
	return Jogo.mundo.comeco()

# No aparelho de quem visita: os que fazem o mundo andar param. Os que também desenham olham Jogo.mando por dentro.
static func so_mostrar(p: Principal) -> void:
	for no: Node in [Jogo.fauna, Jogo.covil, Jogo.tocas, Jogo.redutos, Jogo.ravinas, Jogo.fabrica, Jogo.sono, Jogo.pomar]:
		no.set_physics_process(false)
		no.set_process(false)
	for no in p.get_children():
		if no is Agua or no is Lago or no is Pegadas:
			no.set_physics_process(false)
			no.set_process(false)
