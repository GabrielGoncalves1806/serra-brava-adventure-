extends RefCounted
class_name Obras
# Os modelos das construções, montados e do tamanho que elas têm no mundo. Os GLBs vêm de Modelos.

# Construção feita de mais de um GLB, ou maior que ele: [nome, escala, posição, giro em graus (opcional)].
const OBRAS := {
	"roda_agua": [["roda_agua", Vector3(2.6, 2.6, 1.28), Vector3(0, 0.05, 0)], ["roda_apoio", Vector3.ONE, Vector3.ZERO]],
	"serraria": [["serraria", Vector3.ONE * 1.95, Vector3.ZERO], ["mastro", Vector3.ONE, Vector3(-0.78, 0, -0.88), -90.0]],
	"bomba": [["bomba", Vector3.ONE, Vector3.ZERO]],
	"gerador": [["gerador", Vector3.ONE * 1.95, Vector3.ZERO]],
	"moinho": [["moinho", Vector3.ONE, Vector3.ZERO], ["moinho_cubo", Vector3.ONE, Vector3(0, 7.39, 1.95)]],  # só pra sombra de quem vai pôr
	# a saída é +z, como na reta; o nome diz de que lado o item chega
	"esteira_da_esquerda": [["esteira_curva_esp", Vector3.ONE, Vector3.ZERO, 90.0]],
	"esteira_da_direita": [["esteira_curva", Vector3.ONE, Vector3.ZERO, -90.0]],
}
# O que gira quando trabalha: peças do primeiro GLB da obra ([] = ele todo), pivô e eixo dentro dele, voltas por segundo.
const GIRAM := {
	"roda_agua": [[], Vector3(0, 0.5, 0), Vector3.BACK, 0.13],
	"serraria": [["disco", "centro"], Vector3(0.1, 0.5, 0), Vector3.BACK, 1.6],
	"bomba": [["aro", "raio_1", "raio_2", "raio_3", "cubo", "manopla"], Vector3(0.3, 0.55, 0), Vector3.RIGHT, 0.7],
	"gerador": [["eixo", "polia"], Vector3(0.02, 0.42, 0), Vector3.RIGHT, 2.0],
}

# Peças do primeiro GLB que só aparecem com ela trabalhando (o começo do nome).
const ACENDEM := {"gerador": ["lampada"], "fornalha": ["brasas", "lingua"], "fornalha_eletrica": ["resistencia", "lampada"]}
# As que têm mais de uma peça viva: o começo do nome de cada uma. Quem mexe nelas é o nó da própria máquina.
const VIVAS := {"quebrador": ["braco_", "roda1_", "roda2_", "roda3_", "luz_"], "funil": ["fole_", "roda1_", "roda2_", "luz_"], "filtro": ["porta_", "roda1_"],
	"composteira": ["tambor_", "pedra_", "fio_", "roda1_", "roda2_", "verde_", "terra_", "pronta_"],
	"portal": ["gigante_", "anel_", "pequena_", "quente_", "manivela_", "biela_", "haste_", "folha_a_", "folha_b_", "miolo_", "boca_", "alavanca_", "ponteiro_", "luz_"],
	"triturador": ["rolo_e_", "rolo_d_", "pinhao_", "caneca_", "ponteiro_", "sino_", "luz_", "fatia_"],
	"colocador": ["lanca_", "pinca_", "garra_d_", "garra_e_", "roda1_", "roda2_", "luz_"], "moinho": [],
	"quadro_forca": ["ponteiro_", "luz_d_", "luz_l_", "luz_f_"]}
const PE_DA_PA := 0.4  # m do eixo até onde a pá começa
const TERRA_MOLHADA := {"terra_escura": "#33200f", "terra_solta": "#472c1a", "terra_clara": "#593a24"}

static var _prontas: Dictionary = {}

# A construção inteira numa malha só, do tamanho que ela tem no mundo.
static func obra(id: StringName) -> ArrayMesh:
	if Trofeus.tem(id):
		return Trofeus.malha(id)
	if Carpintaria.desenha(id):
		return Carpintaria.solta(id)
	if id == &"calha":
		return calha([Vector3i.LEFT, Vector3i.RIGHT])
	if id == &"portal":
		var inteiro := "obra " + _modelo(id)
		if not _prontas.has(inteiro):
			_prontas[inteiro] = PortalVivo.inteiro(_modelo(id))
		return _prontas[inteiro]
	if not OBRAS.has(String(id)):
		return Modelos.malha(String(id))
	var chave := "obra " + id
	if not _prontas.has(chave):
		_prontas[chave] = Modelos._juntar(_partes_da_obra(id))
	return _prontas[chave]

static func _partes_da_obra(id: StringName) -> Array:
	return OBRAS.get(String(id), [[String(id), Vector3.ONE, Vector3.ZERO]]).map(func(p: Array) -> Array:
		return [p[0], Transform3D(Basis(Vector3.UP, deg_to_rad(p[3] if p.size() > 3 else 0.0)) * Basis.from_scale(p[1]), p[2]), {}])

# A obra sem a peça que gira, e só ela: {malha, pivo, eixo, voltas}.
static func fixa(id: StringName) -> ArrayMesh:
	if VIVAS.has(String(id)):
		var parada := "parada " + _modelo(id)
		if not _prontas.has(parada):
			_prontas[parada] = Modelos._juntar([[_modelo(id), Transform3D(), {}, func(peca: String) -> bool:
				return not VIVAS[String(id)].any(func(comeco: String) -> bool: return peca.begins_with(comeco))]])
		return _prontas[parada]
	if not GIRAM.has(String(id)) and not ACENDEM.has(String(id)):
		return obra(id)
	var chave := "fixa " + id
	if not _prontas.has(chave):
		var pecas := _partes_da_obra(id)
		var solta: Array = GIRAM.get(String(id), [[]])[0]
		if solta.is_empty() and not ACENDEM.has(String(id)):
			pecas.remove_at(0)
		else:
			pecas[0].append(func(peca: String) -> bool: return not solta.has(peca) and not _acende(id, peca))
		_prontas[chave] = Modelos._juntar(pecas)
	return _prontas[chave]

# Na qualidade Leve, a versão magra dela: a mesma silhueta com menos da metade dos triângulos.
static func _modelo(id: StringName) -> String:
	return String(id) + ("_leve" if Qualidade.nivel() == Qualidade.LEVE else "")

# Uma das peças vivas, contada a partir do ponto em que ela gira.
static func viva(id: StringName, comeco: String, pivo: Vector3) -> ArrayMesh:
	var chave := "viva %s %s %s" % [_modelo(id), comeco, pivo]
	if not _prontas.has(chave):
		_prontas[chave] = Modelos._juntar([[_modelo(id), Transform3D(Basis(), -pivo), {}, func(peca: String) -> bool: return peca.begins_with(comeco)]])
	return _prontas[chave]

# O cubo do moinho com tantas pás, numa malha só, com o eixo no zero.
static func helice(pas: int) -> ArrayMesh:
	var chave := "helice %s %d" % [_modelo(&"moinho"), pas]
	if not _prontas.has(chave):
		var cubo := _modelo(&"moinho_cubo")
		var partes := [[cubo, Transform3D(Basis(), Vector3(0, -Modelos.malha(cubo).get_aabb().get_center().y, 0))]]
		for k in pas:
			partes.append([_modelo(&"moinho_pa"), pa_em(k)])
		_prontas[chave] = Modelos._juntar(partes)
	return _prontas[chave]

static func pa() -> ArrayMesh:
	return Modelos.malha(_modelo(&"moinho_pa"))

# Onde fica a pá de número k, a partir do eixo.
static func pa_em(k: int) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, -Moinho.ORDEM[k] * TAU / Moinho.CABE), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, PE_DA_PA, 0))

# O item: a torre já com a cara de moinho.
static func moinho_inteiro() -> ArrayMesh:
	if not _prontas.has("moinho inteiro"):
		var partes := _partes_da_obra(&"moinho")
		for k in Moinho.CABE:
			partes.append(["moinho_pa", Transform3D(Basis(), Moinho.EIXO) * pa_em(k)])
		_prontas["moinho inteiro"] = Modelos._juntar(partes)
	return _prontas["moinho inteiro"]

const MIUDO_ATE := 30.0       # m
const MIUDO_NA_LEVE := 14.0

# Engrenagem, corda, lâmpada: não faz sombra, e de longe não se desenha.
static func miuda(m: MeshInstance3D) -> MeshInstance3D:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = MIUDO_NA_LEVE if Qualidade.nivel() == Qualidade.LEVE else MIUDO_ATE
	return m

# Sem escora quando não tem nada do lado pra ela apoiar.
static func mastro(com_escora: bool) -> ArrayMesh:
	if com_escora:
		return Modelos.malha("mastro")
	if not _prontas.has("mastro liso"):
		_prontas["mastro liso"] = Modelos._juntar([["mastro", Transform3D(), {}, func(peca: String) -> bool: return peca != "escora"]])
	return _prontas["mastro liso"]

static func _acende(id: StringName, peca: String) -> bool:
	return ACENDEM.get(String(id), []).any(func(comeco: String) -> bool: return peca.begins_with(comeco))

static func lampada(id: StringName) -> ArrayMesh:
	var chave := "lampada " + id
	if not _prontas.has(chave):
		var parte: Array = _partes_da_obra(id)[0]
		_prontas[chave] = Modelos._juntar([[parte[0], parte[1], {}, func(peca: String) -> bool: return _acende(id, peca)]])
	return _prontas[chave]

static func girante(id: StringName) -> Dictionary:
	var g: Array = GIRAM[String(id)]
	var parte: Array = _partes_da_obra(id)[0]
	var onde: Transform3D = parte[1]
	var chave := "girante " + id
	if not _prontas.has(chave):
		_prontas[chave] = Modelos._juntar([[parte[0], Transform3D(onde.basis, onde.basis * -(g[1] as Vector3)), {},
			func(peca: String) -> bool: return g[0].is_empty() or g[0].has(peca)]])
	return {"malha": _prontas[chave], "pivo": onde * (g[1] as Vector3), "eixo": g[2], "voltas": g[3]}

# Miolo com braço pra cada lado ligado e tábua fechando os outros. Sozinha, é reta.
static func calha(vizinhas: Array) -> ArrayMesh:
	var chave := "calha %s" % [vizinhas]
	if not _prontas.has(chave):
		var pecas := [["calha_meio", Transform3D()]]
		for d: Vector3i in Energia.LADOS:
			pecas.append(["calha_braco" if vizinhas.has(d) else "calha_tampa", Transform3D(_pro_lado(d), Vector3.ZERO)])
		_prontas[chave] = Modelos._juntar(pecas)
	return _prontas[chave]

static func _pro_lado(d: Vector3i) -> Basis:  # leva +x pra d
	return Basis(Vector3.UP, atan2(-d.z, d.x))

# O espelho d'água dela, e a cascatinha nos lados em que desce um degrau.
static func agua_da_calha(vizinhas: Array, desce: Array) -> ArrayMesh:
	var chave := "agua %s %s" % [vizinhas, desce]
	if not _prontas.has(chave):
		var m := Malha.new()
		var azul := Color("#4aa8dc")
		var y := 0.2
		var quadro := func(d: Vector3i, p: Array, cor: Color) -> void:
			for k: Array in [[0, 1, 2], [0, 2, 3]]:
				m.triangulo(_pro_lado(d) * p[k[0]], _pro_lado(d) * p[k[1]], _pro_lado(d) * p[k[2]], cor)
		quadro.call(Vector3i.RIGHT, [Vector3(-.2, y, -.2), Vector3(.2, y, -.2), Vector3(.2, y, .2), Vector3(-.2, y, .2)], azul)
		for d: Vector3i in vizinhas:
			quadro.call(d, [Vector3(.2, y, -.17), Vector3(.5, y, -.17), Vector3(.5, y, .17), Vector3(.2, y, .17)], azul.lightened(0.08))
		for d: Vector3i in desce:
			quadro.call(d, [Vector3(.5, y, -.17), Vector3(.56, y - 1.0, -.2), Vector3(.56, y - 1.0, .2), Vector3(.5, y, .17)], azul.lightened(0.3))
		_prontas[chave] = m.fechar(null, Malha.material_polido())
	return _prontas[chave]

static func canteiro(molhado: bool) -> ArrayMesh:
	return Modelos.tingida("canteiro", TERRA_MOLHADA) if molhado else Modelos.malha("canteiro")
