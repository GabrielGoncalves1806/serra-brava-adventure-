extends RefCounted
class_name RecheioDaMata
# O que só a árvore oca tem: a raiz que forra cada sala e a moldura de cada vão. O resto dos móveis o Recheio põe, letra por letra, como em qualquer dungeon.

# As molduras já; o forro de cada sala, quando alguém chega perto dela: ver forrar.
static func por(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	for v in d.planta.portas:
		var tem: Vector2i = Alvenaria.VAO.get(v.liga, Alvenaria.VAO_COMUM)
		var de_lado := Lote.girar(Vector3i(v.lado.x, 0, v.lado.y), d.giro)
		for fora: int in [-1, 1]:
			var m := MeshInstance3D.new()
			m.mesh = Mata.arco(tem.x * 2 + 1, tem.y)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.rotation.y = atan2(de_lado.x * fora, de_lado.z * fora)
			m.position = Vector3(d.no_mundo(v.onde)) + Vector3(0.5, 0, 0.5) + Vector3(de_lado) * 1.35 * fora
			_soltar(vivas, m)

# Com todo móvel no lugar: a teia de cada vão que ainda tem, o fio do casulo até o nó dele, e as duas pontas do atalho.
static func ligar(vivas: SalasVivas) -> void:
	var d := vivas.masmorra
	if d.planta.caracol:
		EntradaDaArvore.fincar_em(vivas)
	for k in d.planta.portas.size():
		if d.planta.portas[k].tapa == "teia" and not d.estado.ligadas.has(TeiaDoVao.chave(k)) and d.estado.vitorias == 0:
			var t := TeiaDoVao.new()
			t.por(d, k)
			Recheio.fincar(vivas, t)
			vivas.moveis.append(t)
	var fios: Array[FioQueSobe] = []
	for m in vivas.moveis.duplicate():
		if m is FioQueSobe:
			m.de_baixo = m.sala != Planta.CENTRO
			fios.append(m)
		elif m is PonteDeCasulo:
			_amarrar(vivas, m)
	if fios.size() == 2:
		fios[0].outro = fios[1]
		fios[1].outro = fios[0]

static func _amarrar(vivas: SalasVivas, ponte: PonteDeCasulo) -> void:
	var d := vivas.masmorra
	for m in vivas.moveis:
		if m is NoDoFio and m.sala == ponte.sala:
			m.ponte = ponte
			ponte.beira = m.celula.y - ponte.celula.y
			var pra := Vector3(m.celula - ponte.celula) * Vector3(1, 0, 1)
			ponte.ao_longo = Vector3i(1, 0, 0) if absf(pra.x) > absf(pra.z) else Vector3i(0, 0, 1)
			ponte.amarrar(m.position + Vector3.UP * 0.75, d.miolo(m.sala).end.y - ponte.position.y)
			if ponte.usado():
				ponte.passar(0.0)
				ponte.fincar(vivas._mundo)

static func _soltar(vivas: SalasVivas, m: Node3D) -> void:
	m.add_to_group(Recheio.TRILHO)
	vivas.add_child(m)
	vivas._mundo.sombrear(m, m.position + Vector3.UP * 0.5)

# O forro da sala k.
static func forrar(vivas: SalasVivas, k: int) -> ForroDaSala:
	var d := vivas.masmorra
	var celulas := {}
	for f: AABB in d.faixas(k):
		for x in range(int(f.position.x), int(f.end.x)):
			for z in range(int(f.position.z), int(f.end.z)):
				celulas[Vector2i(x, z)] = int(f.position.y)
	var vaos := {}
	for n: int in d.planta.portas_de(k):
		var c := Lote.no_mundo(Alvenaria.vao(d.planta.portas[n]), d.canto, d.giro)
		for x in range(int(c.position.x), int(c.end.x)):
			for z in range(int(c.position.z), int(c.end.z)):
				vaos[Vector2i(x, z)] = true
	var canto := d.miolo(k).position
	var alto := ChaoDaSala.de(d.planta.salas[k].desenho, d.planta.salas[k].giro).alto
	if k == Planta.ENTRADA and d.planta.caracol:  # o tronco inteiro, até a rua
		alto = d.desce + 1
	var m := ForroDaSala.new()
	m.position = canto
	_soltar(vivas, m)
	m.forrar(celulas, vaos, alto)
	return m
