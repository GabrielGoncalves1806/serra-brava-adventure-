extends RefCounted
# Em mundo novo, mini chefe mora longe da ravina da ilha de casa (tarefa T6): a luta pede chão, e não um buraco de 30 m do lado.

const LONGE := 12.0   # m da beira

func _da_beira(r: Ravina, p: Vector3) -> float:
	var l := r.daqui(floori(p.x), floori(p.z))
	return Vector2(maxf(0.0, absf(l.x) - r.metade()), maxf(0.0, absf(l.y) - Ravina.LARGO)).length()

# semente em que o canto que ele escolheria sem saber da ravina fica na beira dela
func _mora_longe(quem: String, semente: int) -> bool:
	Jogo.semente = semente
	Berco.ligado = true
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	var como: Dictionary = Redutos.QUEM[quem]
	var r: Ravina = Jogo.ravinas.lista[0]
	var com: Vector3 = Jogo.redutos._escolher(quem, como)
	var todas := Jogo.ravinas.lista
	Jogo.ravinas.lista = [] as Array[Ravina]   # partida antiga não tem ravina em casa: o canto dele é o de sempre
	var sem: Vector3 = Jogo.redutos._escolher(quem, como)
	Jogo.ravinas.lista = todas
	var certo := [Mundo.em_casa(r.meio.x, r.meio.y), com != Vector3.INF, _da_beira(r, com) >= LONGE, _da_beira(r, sem) < LONGE]
	p.free()
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0
	if certo.has(false):
		push_error("%s %s com %s sem %s" % [quem, certo, com, sem])
	return not certo.has(false)

func test_o_slime_rei_mora_longe_da_ravina() -> bool:
	return _mora_longe("slime_rei", 2949)

func test_o_cavaleiro_mora_longe_da_ravina() -> bool:
	return _mora_longe("cavaleiro", 47515)
