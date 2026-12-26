extends RefCounted
class_name Grades
# A grade que fecha todos os vãos de uma sala: desce na briga (e na entrada, até o enigma), e nunca em cima de ninguém.

static func prender(vivas: SalasVivas, k: int, sim: bool) -> void:
	var v := vivas.salas[k]
	if v.presa == sim:
		return
	var dela := vivas.masmorra.planta.portas_de(k).filter(func(p: int) -> bool: return vivas.portas.has(p))
	for p: int in dela:
		if not vivas.portas[p].prender(sim):  # alguém embaixo: nenhuma desce, e tenta de novo já já
			for outra: int in dela:
				vivas.portas[outra].prender(false)
			return
	v.presa = sim
	for a in v.bichos:
		if a is Goblin:
			(a as Goblin).trancado = sim
	if sim:
		for a in v.bichos:
			if a.atencao != null:
				a.atencao.encarar()

# Com a grade descida, quem se enfia no recuo da porta continua dentro da sala: senão ela subia, e o chefe chamado ia embora. -1 = não está num.
static func no_recuo(vivas: SalasVivas, p: Vector3) -> int:
	for porta: PortaDeMasmorra in vivas.portas.values():
		if porta.presa and Lote.no_mundo(Alvenaria.vao(porta.vao), vivas.masmorra.canto, vivas.masmorra.giro).has_point(p):
			var de_que_lado := porta._do_lado(p)
			return de_que_lado if vivas.salas[de_que_lado].presa else -1
	return -1
