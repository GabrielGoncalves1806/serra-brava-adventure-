extends RefCounted
class_name Recheio
# Põe no mundo o que as salas de uma dungeon têm: as portas dos vãos e um móvel pra cada letra do desenho, como o estado diz que estão.

const DE_LETRA := {"T": "braseiro", "A": "alavanca", "B": "arca", "L": "altar"}

static func por_tudo(vivas: SalasVivas) -> void:
	var planta := vivas.masmorra.planta
	for k in planta.portas.size():
		var vao := planta.portas[k]
		var grade := vivas.tranca(vao.de) or vivas.tranca(vao.ate)
		if grade or vao.liga != Planta.Liga.ABERTA:
			var p := PortaDeMasmorra.new()
			p.por(vivas.masmorra, k, grade)
			fincar(vivas, p)
			vivas.portas[k] = p
	var alavancas := {}  # sala -> quantas já pôs
	for p in vivas.masmorra.pecas:
		var sala: int = p["sala"]
		var tipo: String = DE_LETRA.get(p["o_que"], "")
		if tipo == "" or tipo == "arca" and planta.salas[sala].bau < 0 and not (sala == Planta.CHEFE and vivas.estado.vitorias > 0):
			continue
		if tipo == "altar":
			vivas.altar = AltarDoChefe.new()
			por(vivas, tipo, p["onde"], sala, 0, vivas.altar)
		else:
			por(vivas, tipo, p["onde"], sala, alavancas.get(sala, 0) if tipo == "alavanca" else 0)
		if tipo == "alavanca":
			alavancas[sala] = alavancas.get(sala, 0) + 1

# Um móvel, virado pro meio da sala.
static func por(vivas: SalasVivas, tipo: String, onde: Vector3i, sala: int, numero := 0, m := MovelDeMasmorra.new()) -> MovelDeMasmorra:
	m.masmorra = vivas.masmorra
	m.sala = sala
	m.numero = numero
	var pro_meio := vivas.masmorra.miolo(sala).get_center() - Vector3(onde)
	m.virado = atan2(signf(pro_meio.x), 0.0) if absf(pro_meio.x) > absf(pro_meio.z) else atan2(0.0, signf(pro_meio.z))
	m.configurar(tipo, onde)
	fincar(vivas, m)
	vivas.moveis.append(m)
	return m

static func fincar(vivas: SalasVivas, o: ObjetoMundo) -> void:
	vivas.add_child(o)
	o.fincar(vivas._mundo)
