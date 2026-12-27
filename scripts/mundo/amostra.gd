extends RefCounted
class_name Amostra
# Porta, telha, vidro e janela na mão, no chão, no ícone e na mochila: sozinhos como ficam no mundo eles não diriam o que são. Os outros blocos são do Bloquinho.


static func tem(id: StringName) -> bool:
	return id in [&"porta", &"telha", &"vidro", &"janela"]

static func molde(id: StringName) -> Molde:
	var m := Molde.new()
	if id == &"porta":
		m.somar(Carpintaria.molde_do_batente())
		m.somar(Carpintaria.folha(), Transform3D(Basis.from_scale(Vector3(Porta.LARGA, 0.96, 1)), Vector3(-Porta.LARGA / 2.0, 0, 0)))
		return m
	if id == &"telha":
		_telhinha(m)
		return m
	var janela := id == &"janela"
	m.caixa(Vector3(0, 0.5, 0), Vector3(0.9, 0.9, 0.02), Color("#a9d3e6"))  # na mão ele é azulado: sem parede atrás, só o reflexo não diz que é vidro
	m.somar(Vidraca._fazer(Formas.JANELA + 2 if janela else Formas.VIDRO, [0, 1], [true, true], [true, true], true, true, 0.0), Transform3D(Basis(), Vector3(-0.5, 0, -0.5)))
	for y: float in [0.16, 0.84] if janela else []:
		for x: float in [-0.52, 0.52]:  # sem parede pra encostar, a folha se prende no caixilho
			m.caixa(Vector3(x, y, 0), Vector3(0.12, 0.05, 0.09), Color("#2b2f36"))
	return m

# Um pedaço de telhado: quatro fiadas sobre duas ripas.
static func _telhinha(m: Molde) -> void:
	for x: float in [-0.3, 0.3]:
		m.viga(Vector3(x, 0.05, 0.48), Vector3(x, 0.86, -0.44), 0.1, 0.12, Color(Carpintaria.VIGA[0]))
	var giro := Basis(Vector3.RIGHT, atan2(0.81, 0.92))
	for f in 4:
		for n in 3:
			var folga := 0.17 if f % 2 == 1 else 0.0
			var de := maxf(-0.5, -0.5 + n * 0.34 - folga)
			var ate := minf(0.5, -0.5 + (n + 1) * 0.34 - folga) if n < 2 else 0.5
			m.caixa(Vector3((de + ate) / 2.0, 0.17 + f * 0.21, 0.42 - f * 0.235), Vector3(ate - de - 0.015, 0.07, 0.36), Color(Telhado.TELHA[(f * 2 + n) % 5]), giro * Basis(Vector3.RIGHT, -0.12))
