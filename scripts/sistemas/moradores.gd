extends RefCounted
class_name Moradores
# Quem mora em cada sala de uma dungeon: quantos, onde nascem, e a sala de onde não saem.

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
	var m := vivas.masmorra.miolo(k)
	for i: int in vivas._mundo.diferencas:
		if Formas.de_obra(vivas._mundo.diferencas[i]) and m.has_point(Vector3(Mundo.lugar(i)) + Vector3.ONE * 0.5):
			return true
	return Jogo.construcao != null and Jogo.construcao.todas().any(func(e: Estrutura) -> bool: return m.has_point(e.position + Vector3.UP * 0.1))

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
			a.casa = m.get_center() * Vector3(1, 0, 1) + Vector3(0, m.position.y, 0)
			a.quintal = m.size.x / 2.0 - 1.0
			a.cerca = m
			a.morreu.connect(func(quem: Animal) -> void: v.bichos.erase(quem))
			v.bichos.append(a)

static func esvaziar(v: SalasVivas.Viva) -> void:
	for a in v.bichos:
		Jogo.fauna.sumir(a)
	v.bichos.clear()
	v.nasceram = false
