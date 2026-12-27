extends RefCounted
class_name Moradores
# Quem mora em cada sala de uma dungeon: quantos, onde nascem, e a sala de onde não saem.

const PENDURA := 6   # m

# Espécie -> quantos. O chefe só acorda com a porta grande aberta.
static func de(vivas: SalasVivas, k: int) -> Dictionary:
	var planta := vivas.masmorra.planta
	if k != Planta.CHEFE:
		return planta.salas[k].inimigos
	var grande := planta.portas_de(k)[0] as int
	return {"chefe_" + planta.id: 1} if vivas.estado.aberta(grande) else {}

# Já se passaram os dias, e ninguém fez casa nesta sala? Só depois que o selo caiu é que dá pra fazer.
static func voltaram(vivas: SalasVivas, k: int) -> bool:
	var espera := float(vivas.masmorra.dados().get("voltam_em", INF)) * float(Dados.const_("dia_segundos"))
	return k != Planta.CHEFE and vivas.estado.limpas.has(k) and Jogo.tempo >= float(vivas.estado.limpas[k]) + espera and not _tem_dono(vivas, k)

static func _tem_dono(vivas: SalasVivas, k: int) -> bool:
	if vivas.estado.selada():
		return false
	for i: int in vivas._mundo.diferencas:
		if Formas.de_obra(vivas._mundo.diferencas[i]) and vivas.masmorra.na_sala(Vector3(Mundo.lugar(i)) + Vector3.ONE * 0.5, 0.0, k):
			return true
	return Jogo.construcao != null and Jogo.construcao.todas().any(func(e: Estrutura) -> bool: return vivas.masmorra.na_sala(e.position + Vector3.UP * 0.1, 0.0, k))

static func povoar(vivas: SalasVivas, k: int) -> void:
	var v := vivas.salas[k]
	var m := vivas.masmorra.miolo(k)
	var vagas := vivas.letra("X" if k == Planta.CHEFE else "i", k)
	var bando := de(vivas, k)
	Jogo.fauna._bandos += 1
	v.nasceram = true
	for especie: String in bando:
		for n in bando[especie]:
			var a := Jogo.fauna.criar(especie, Trilha.meio(vagas[v.bichos.size() % vagas.size()]))
			a.bando = Jogo.fauna._bandos
			a.lider = v.bichos.is_empty()
			a.casa = vivas.masmorra.meio_da_sala(k)
			a.quintal = minf(m.size.x, m.size.z) / 2.0 - 1.0
			a.cerca = m
			if vivas.masmorra.planta.livre:
				a.curral = vivas.masmorra.na_sala.bind(k)
			if a is Aranha and especie in vivas.masmorra.dados().get("do_teto", []) and n % 2 == 1:   # uma sim, outra não, espera em cima
				_pendurar(a, vivas._mundo)
			a.morreu.connect(func(quem: Animal) -> void: v.bichos.erase(quem))
			v.bichos.append(a)

# No teto da sala, até PENDURA m do chão. Quem passa embaixo dela a vê, e ela desce.
static func _pendurar(a: Aranha, mundo: Mundo) -> void:
	var pe := a.corpo.position
	var alto := 0
	while alto < PENDURA and not mundo.barra(Vector3i(pe.floor()) + Vector3i.UP * (alto + 1)):
		alto += 1
	if alto >= 3:
		a.morar(pe, alto - 0.4)

static func esvaziar(v: SalasVivas.Viva) -> void:
	for a in v.bichos:
		Jogo.fauna.sumir(a)
	v.bichos.clear()
	v.nasceram = false
