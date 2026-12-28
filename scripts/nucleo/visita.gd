extends RefCounted
class_name Visita
# A ilha pra quem chega de fora: o que se manda dela, e o que fica desligado no aparelho dele. Quem decide o mundo é quem hospeda.

const PASSEIO := [&"espada_cobre", &"tocha"]  # na barra, enquanto a visita é só passeio
const CASACO := &"casaco"

# O retrato de agora, sem o que é de quem hospeda: a mochila, a vida e a cama dele não viajam.
# O que é dele, se ele já esteve aqui, vai no lugar.
static func retrato(numero := "") -> Dictionary:
	var d := Salvar.retrato()
	var sistemas: Dictionary = d["sistemas"]
	for de_alguem: String in ["status", "sono", "visitantes", "caidos"]:  # o número dos outros não sai daqui: com ele se pega a mochila
		sistemas.erase(de_alguem)
	sistemas.merge(_quem_chega(numero), true)
	if sistemas.has("progressao"):
		sistemas["progressao"] = Progressao.pra_quem_chega(sistemas["progressao"], Jogo.visitantes.de(numero)["jornada"])
	if Jogo.objetos != null and sistemas.has("objetos"):
		sistemas["objetos"]["feridos"] = Jogo.objetos.feridos()
	if Jogo.drops != null and sistemas.has("drops"):
		sistemas["drops"]["numeros"] = Jogo.drops.lista().map(func(solto: Drop) -> int: return solto.numero)
		sistemas["drops"]["fincados"] = Jogo.drops.lista().filter(func(solto: Drop) -> bool: return solto.fincado).map(func(f: Drop) -> Array:
			return [f.numero, f._dir.x, f._dir.y, f._dir.z, f._em.x, f._em.y, f._em.z])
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

# No formato do save. Quem volta aparece onde estava, se ainda dá pra ficar em pé lá.
static func _quem_chega(numero: String) -> Dictionary:
	var dele := Jogo.visitantes.sistemas_de(numero)
	var estava: Variant = Jogo.visitantes.de(numero)["pos"]
	if estava == null or not Sono._cabe(Vector3i((estava as Vector3 + Vector3.UP * 0.05).floor())):
		var p := chegada()
		dele["jogador"]["pos"] = [p.x, p.y, p.z]
	return dele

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
		if no is Agua or no is Lago:
			no.set_physics_process(false)
			no.set_process(false)
