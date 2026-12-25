extends RefCounted
class_name Tuneis
# As rotas: por onde o túnel passa. Quem cava é a Cavernas.

# Dentro do andar: em linha, contornando o começo do jogo.
static func reto(a: Vector3, b: Vector3) -> Array:
	var centro := Vector2(Terreno.MEIO, Terreno.MEIO)
	var fora := Geometry2D.get_closest_point_to_segment(centro, Vector2(a.x, a.z), Vector2(b.x, b.z)) - centro
	if fora.length() >= Cavernas.CONTORNO - 3.0:
		return [a, b]
	var reto := Vector2(b.x - a.x, b.z - a.z)
	fora = (fora.normalized() if fora.length() > 0.5 else reto.orthogonal().normalized()) * (Cavernas.CONTORNO + 6.0)
	return [a, Vector3(centro.x + fora.x, (a.y + b.y) / 2.0, centro.y + fora.y), b]

# De uma das salas do andar de cima até `ate`. Tenta várias curvas e fica com a que menos encosta no que já foi cavado.
# Sai e chega no nível do piso: dentro da sala o caminho é plano, senão sobraria um degrau na parede.
# porta = a entrada, quando vem da superfície; aí a rota tem que chegar em `ate` seguindo reto dela.
static func rampa(ate: Vector3, de_cima: Array, c: Cavernas, sorte: RandomNumberGenerator, chega_plano := 0.0, porta := Vector3.INF) -> Array:
	var perto := de_cima.duplicate()
	perto.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Vector2(a["pos"].x - ate.x, a["pos"].z - ate.z).length() < Vector2(b["pos"].x - ate.x, b["pos"].z - ate.z).length())
	var melhor: Array = []
	var menos := 999999
	for tentativa in Cavernas.TENTATIVAS:
		var sala: Dictionary = perto[mini(tentativa % 4, perto.size() - 1)]
		var de: Vector3 = sala["pos"]
		var pontos: Array = [de]
		for k in 1 + tentativa % 2:  # uma ou duas curvas
			var no_meio := de.lerp(ate, (k + 1.0) / (2.0 + tentativa % 2))
			var desvio := Vector2.from_angle(sorte.randf() * TAU) * sorte.randf_range(0.0, 14.0 + tentativa * 0.6)
			pontos.append(no_meio + Vector3(desvio.x, 0, desvio.y))
		pontos.append(ate)
		var sai_plano: float = sala["raio"] + 1.0
		if not _serve(pontos, porta, sai_plano + chega_plano):
			continue
		var caminho := amostras(pontos, sorte, sai_plano, chega_plano)
		var bate := _batidas(caminho, de, sala["raio"] + 1.5, ate, c, porta)
		if bate < menos:
			menos = bate
			melhor = caminho
		if menos == 0:
			break
	return melhor

# Rampa suave, longe da beirada e do começo do jogo, e sem curva fechada: nela a perna de baixo comeria o chão da de cima.
static func _serve(pontos: Array, porta: Vector3, plano: float) -> bool:
	var anda := -plano
	var todos := pontos + ([] if porta == Vector3.INF else [porta])
	for k in todos.size() - 1:
		var trecho := Vector2(todos[k + 1].x - todos[k].x, todos[k + 1].z - todos[k].z)
		anda += trecho.length() if k < pontos.size() - 1 else 0.0
		if k > 0:
			var antes := Vector2(todos[k].x - todos[k - 1].x, todos[k].z - todos[k - 1].z)
			if antes.length() < 5.0 or trecho.length() < 5.0 or antes.normalized().dot(trecho.normalized()) < 0.1:
				return false
			var r := Cavernas.raio(todos[k])
			if r > Cavernas.LIMITE + 6.0 or r < Cavernas.CONTORNO:
				return false
	return absf(pontos[0].y - pontos[-1].y) / maxf(anda, 0.1) <= Cavernas.DESCE

# Quantas vezes o caminho encosta em outro túnel, em água, na própria entrada (porta) ou no começo do jogo.
# Perto das pontas, encostar em túnel não conta.
static func _batidas(caminho: Array, de: Vector3, folga: float, ate: Vector3, c: Cavernas, porta: Vector3) -> int:
	var n := 0
	for i in range(0, caminho.size(), 4):  # cruza a si mesmo em outra altura
		for k in range(i + 20, caminho.size(), 4):
			if absf(caminho[i].y - caminho[k].y) < 7.0 and Vector2(caminho[i].x - caminho[k].x, caminho[i].z - caminho[k].z).length() < 4.6:
				n += 10
	for p: Vector3 in caminho:
		var aqui := Cavernas.coluna(p)
		if p.y + Cavernas.ALTO > Cavernas.SOB_AGUA and (c.terreno.topo[aqui] == 0 or c.terreno.margem[aqui] < 4.0 or c.terreno.bioma[aqui] == Terreno.Bioma.PANTANO):
			n += 50
		if Vector2(p.x - porta.x, p.z - porta.z).length() < 8.5:
			n += 50
		if Vector2(p.x - de.x, p.z - de.z).length() < folga or Vector2(p.x - ate.x, p.z - ate.z).length() < 9.0:
			continue
		if Cavernas.raio(p) < Cavernas.LONGE_DO_COMECO + 3.0:
			n += 50
		for d: Vector2 in [Vector2.ZERO, Vector2(2.4, 0), Vector2(-2.4, 0), Vector2(0, 2.4), Vector2(0, -2.4)]:
			var col := Cavernas.coluna(p + Vector3(d.x, 0, d.y))
			for y in range(roundi(p.y) - 2, roundi(p.y) + Cavernas.ALTO + 3):
				if c.vazios.has(col + y * Cavernas.AREA):
					n += 1
	return n

# De meio em meio metro. y é onde se pisa: a mesma rampa do começo ao fim, fora os metros planos de cada ponta.
static func amostras(pontos: Array, sorte: RandomNumberGenerator, plano_de := 0.0, plano_ate := 0.0) -> Array:
	var total := 0.0
	for k in pontos.size() - 1:
		total += Vector2(pontos[k + 1].x - pontos[k].x, pontos[k + 1].z - pontos[k].z).length()
	var fase := sorte.randf() * 100.0
	var andou := 0.0
	var lista: Array = []
	for k in pontos.size() - 1:
		var de := Vector2(pontos[k].x, pontos[k].z)
		var ate := Vector2(pontos[k + 1].x, pontos[k + 1].z)
		var comprido := (ate - de).length()
		var lado := (ate - de).orthogonal().normalized()
		var passos := maxi(1, ceili(comprido / 0.5))
		for i in passos + 1:
			var f := i / float(passos)
			var torto := sin((andou + f * comprido) * 0.23 + fase) * 1.6 * sin(f * PI)  # ondula, e chega reto nas pontas
			var p := de.lerp(ate, f) + lado * torto
			lista.append(Vector3(p.x, lerpf(pontos[0].y, pontos[-1].y, clampf((andou + f * comprido - plano_de) / maxf(total - plano_de - plano_ate, 0.1), 0.0, 1.0)), p.y))
		andou += comprido
	return lista
