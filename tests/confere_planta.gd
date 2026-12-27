extends RefCounted
# Confere uma planta desenhada antes de ela virar pedra: "" = está certa; senão, o que está errado e onde. Serve pra qualquer uma de data/plantas.json.

const JUNTO := 2  # blocos de pedra entre o ar de uma sala e o da outra

# O ar de cada sala: célula -> número dela. Onde uma está à vista da outra, fica com a de cima.
static func ar(p: Planta) -> Dictionary:
	var dona := {}
	for k in p.salas.size():
		for f in Alvenaria.faixas(p, k):
			for x in range(int(f.position.x), int(f.end.x)):
				for y in range(int(f.position.y), int(f.end.y)):
					for z in range(int(f.position.z), int(f.end.z)):
						dona[Vector3i(x, y, z)] = k
	return dona

# abertas = pares de salas que se veem de propósito: ["ponte poço"]
static func problema(p: Planta, abertas := []) -> String:
	for k in p.salas.size():
		var linhas: Array = Dados.salas().filter(func(d: Dictionary) -> bool: return d["nome"] == p.salas[k].desenho)
		if linhas.size() != 1:
			return "a sala %d usa o desenho %s, que não existe ou está repetido" % [k, p.salas[k].desenho]
		var d: Dictionary = linhas[0]
		if d["tipo"] != p.salas[k].tipo:
			return "a sala %d é %s, e o desenho dela, %s" % [k, p.salas[k].tipo, d["tipo"]]
		for grade: Array in [d["desenho"], d.get("chao", d["desenho"])]:
			if grade.size() != d["desenho"].size() or grade.any(func(l: String) -> bool: return l.length() != d["desenho"][0].length()):
				return "%s: linhas de tamanho diferente" % d["nome"]
		for f in Alvenaria.faixas(p, k):
			if f.size.y < 3:
				return "%s: teto baixo demais" % d["nome"]
	var dona := ar(p)
	for v in p.portas:
		var tem: Vector2i = Alvenaria.VAO.get(v.liga, Alvenaria.VAO_COMUM)
		var pra := Vector3i(v.lado.x, 0, v.lado.y)
		var pro_lado := Vector3i(absi(v.lado.y), 0, absi(v.lado.x))
		for lado: int in [-1, 1]:
			for n in range(-tem.x, tem.x + 1):
				var c := Alvenaria.centro_do_vao(v) + pra * lado * 2 + pro_lado * n
				if dona.get(c, -1) != (v.ate if lado == 1 else v.de) or dona.has(c + Vector3i.DOWN):
					return "a porta de %d pra %d não dá no chão da sala %d, em %s" % [v.de, v.ate, v.ate if lado == 1 else v.de, c]
				for alto in tem.y:
					if dona.get(c + Vector3i.UP * alto) != dona[c]:
						return "a porta de %d pra %d é mais alta que a sala, em %s" % [v.de, v.ate, c]
	for n in range(-1, 2) if not p.caracol else []:
		if dona.get(Alvenaria.pe_da_escada(p) + Vector3i(n, 0, -4)) != Planta.ENTRADA:
			return "a escada não dá na sala da entrada"
	for c: Vector3i in dona:
		for lado: Vector3i in [Vector3i.RIGHT, Vector3i.BACK, Vector3i.UP]:
			for longe in range(1, JUNTO + 1):
				var outra: int = dona.get(c + lado * longe, dona[c])
				if outra != dona[c] and not abertas.has("%d %d" % [mini(outra, dona[c]), maxi(outra, dona[c])]):
					return "as salas %d e %d se encostam em %s" % [dona[c], outra, c]
	return ""
