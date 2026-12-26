extends RefCounted
class_name Mira

var mundo: Mundo
var inteiro := false  # conta também o teto da dungeon que a visão de cima esconde: a flecha bate nele
var teto := INF  # peça da casa e bloco de obra daqui pra cima não contam: estão escondidos (ver Casario e VisaoMundo.cortar)

# {} ou {bloco, normal, objeto}. Objeto que não é peça da casa vem com normal ZERO. Bloco que não enche a célula traz também a `caixa` dele. Anda célula por célula e para na primeira coisa que encontrar.
func raio(origem: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	if mundo == null or dir.is_zero_approx():
		return {}
	dir = dir.normalized()
	var celula := Vector3i(origem.floor())
	var passo := Vector3i(dir.sign())
	var delta := Vector3(INF, INF, INF)      # quanto o raio anda pra cruzar uma célula em cada eixo
	var proxima := Vector3(INF, INF, INF)    # distância até a próxima parede em cada eixo
	for e in 3:
		if dir[e] != 0:
			delta[e] = absf(1.0 / dir[e])
			var ate: float = (celula[e] + 1 - origem[e]) if passo[e] > 0 else (origem[e] - celula[e])
			proxima[e] = ate * delta[e]
	var normal := Vector3i.ZERO
	var andou := 0.0
	while andou <= alcance:
		var objeto: ObjetoMundo = mundo.ocupados.get(celula)
		if objeto is Peca:  # a peça da casa conta por célula, como bloco: tem lado pra encostar coisa
			if objeto.tapa(celula) and celula.y < teto:
				return {"bloco": celula, "normal": normal, "objeto": objeto}
		elif objeto != null:
			var ponto: Variant = objeto.caixa().intersects_ray(origem, dir)
			if ponto != null and origem.distance_to(ponto) <= alcance:
				return {"bloco": celula, "normal": Vector3i.ZERO, "objeto": objeto}
		var escondido := celula.y >= mundo.corte and not inteiro or celula.y >= teto and Formas.de_obra(mundo.bloco(celula))
		if escondido:
			pass
		elif mundo.bloco(celula) >= Formas.DE:
			var forma := _na_forma(celula, origem, dir, alcance)
			if not forma.is_empty():
				return forma
		elif mundo.solido(celula):
			return {"bloco": celula, "normal": normal, "objeto": null}
		var eixo := proxima.min_axis_index()
		andou = proxima[eixo]
		proxima[eixo] += delta[eixo]
		celula[eixo] += passo[eixo]
		normal = Vector3i.ZERO
		normal[eixo] = -passo[eixo]
	return {}

# Meio bloco, escada, telhado: o raio passa por onde eles não enchem.
func _na_forma(celula: Vector3i, origem: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	var perto := alcance
	var achou := {}
	var toda := AABB()
	for q in Formas.caixas(mundo, celula):
		q.position += Vector3(celula)
		toda = q if toda.size == Vector3.ZERO else toda.merge(q)
		var ponto: Variant = q.intersects_ray(origem, dir)
		if ponto != null and origem.distance_to(ponto) <= perto:
			perto = origem.distance_to(ponto)
			var longe: Vector3 = ((ponto as Vector3) - q.get_center()) / q.size
			var eixo := longe.abs().max_axis_index()
			var normal := Vector3i.ZERO
			normal[eixo] = int(signf(longe[eixo]))
			achou = {"bloco": celula, "normal": normal, "objeto": null}
	if not achou.is_empty():
		achou["caixa"] = toda
	return achou
