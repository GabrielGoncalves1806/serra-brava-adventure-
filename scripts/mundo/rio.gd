extends RefCounted
class_name Rio
# Nasce no pé da serra, passa do lado do começo e deságua no pântano.

const MEIO_RIO := 1.6         # metade da largura, na nascente
const MEIO_NA_FOZ := 2.4
const POCO := 3.0             # raio da nascente
const LADOS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
# graus a partir do começo da serra, e metros até o centro. Os das pontas só dão a curva.
const PONTOS := [[84, 78], [62, 60], [26, 31], [-8, 18], [-42, 42], [-60, 88], [-62, 142], [-62, 180]]

static func cavar(t: Terreno) -> Dictionary:
	var meio := Vector2(Terreno.MEIO, Terreno.MEIO)
	var pontos := PackedVector2Array()
	for p: Array in PONTOS:
		pontos.append(meio + Vector2.from_angle(t.giro + t.sentido * deg_to_rad(p[0])) * p[1])
	var caminho := PackedVector2Array()
	for i in range(1, pontos.size() - 2):
		var de_lado := (pontos[i + 1] - pontos[i]).orthogonal().normalized()
		for k in 160:
			var p := pontos[i].cubic_interpolate(pontos[i + 1], pontos[i - 1], pontos[i + 2], k / 160.0)
			caminho.append(p + de_lado * (Gerador._noise(t.semente + 3, caminho.size() / 60.0, 0.5) - 0.5) * 9.0)
	var leito := {}
	var corre := Vector2i.ZERO
	var no_mar := 0
	for i in caminho.size():
		var p := caminho[i]
		var c := Vector2i(p.floor())
		if c.x < 3 or c.y < 3 or c.x > Terreno.TAM - 4 or c.y > Terreno.TAM - 4:
			break
		no_mar = no_mar + 1 if t.topo[c.x + c.y * Terreno.TAM] == 0 else 0
		if no_mar > 12:
			break
		# só vira quando o outro eixo ganha com folga, pra correnteza não ziguezaguear na diagonal
		var rumo := caminho[mini(i + 12, caminho.size() - 1)] - caminho[maxi(i - 12, 0)]
		var deitado := absf(rumo.x) > absf(rumo.y) * (0.77 if corre.x != 0 else 1.3)
		corre = Vector2i(int(signf(rumo.x)), 0) if deitado else Vector2i(0, int(signf(rumo.y)))
		var raio := POCO if i == 0 else lerpf(MEIO_RIO, MEIO_NA_FOZ, i / float(caminho.size()))
		for x in range(floori(p.x - raio), floori(p.x + raio) + 1):
			for z in range(floori(p.y - raio), floori(p.y + raio) + 1):
				var aqui := Vector2i(x, z)
				if not leito.has(aqui) and Vector2(x + 0.5, z + 0.5).distance_to(p) <= raio and t.topo[x + z * Terreno.TAM] > 0:
					leito[aqui] = Vector2i.ZERO if i == 0 else corre
	return _so_o_ligado(leito, Vector2i(caminho[0].floor()))

# Na foz a praia pode separar um bloco do resto: esse fica de fora.
static func _so_o_ligado(leito: Dictionary, nascente: Vector2i) -> Dictionary:
	var ligado := {nascente: leito[nascente]}
	var fila: Array[Vector2i] = [nascente]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in LADOS:
			if leito.has(c + d) and not ligado.has(c + d):
				ligado[c + d] = leito[c + d]
				fila.append(c + d)
	return ligado

# Distância de cada coluna até a água do rio. Espalha a partir dela, cada uma lembrando de que bloco de água veio.
static func margem(rio: Dictionary) -> PackedFloat32Array:
	var longe := PackedFloat32Array()
	longe.resize(Terreno.TAM * Terreno.TAM)
	longe.fill(Terreno.VALE)
	var fila: Array[Vector2i] = []
	var de: Array[Vector2i] = []
	for c: Vector2i in rio:
		longe[c.x + c.y * Terreno.TAM] = 0.0
		fila.append(c)
		de.append(c)
	var k := 0
	while k < fila.size():
		for d in LADOS:
			var v := fila[k] + d
			if v.x < 0 or v.y < 0 or v.x >= Terreno.TAM or v.y >= Terreno.TAM:
				continue
			var ate := Vector2(v - de[k]).length()
			if ate < longe[v.x + v.y * Terreno.TAM] - 0.001:
				longe[v.x + v.y * Terreno.TAM] = ate
				fila.append(v)
				de.append(de[k])
		k += 1
	return longe
