extends RefCounted
class_name Ferragem
# O desenho do que tem dentro da dungeon: portas, grade, chaves, baú, alavanca e braseiro. As portas olham pro z, com o de dentro do atalho no -z.

const MADEIRA := ["#6a472c", "#5c3c25", "#755033"]
const FERRO := "#4b525a"
const FERRO_CLARO := "#7f8992"
const OURO := "#d9a53a"
const OURO_CLARO := "#ffd166"
const PEDRA := ["#77736a", "#6b675f", "#827e74"]
const ESCURA := ["#3d4356", "#353a4c", "#464d62"]
const BREU := "#17151a"
const EIXO := 0.36                          # y em que a alavanca gira
const DOBRADICA := Vector3(0, 0.48, -0.32)  # da tampa do baú
const BRASA := 0.86                         # y do fogo

static var _prontas: Dictionary = {}

static func _guardada(chave: String, fazer: Callable) -> ArrayMesh:
	if not _prontas.has(chave):
		_prontas[chave] = fazer.call()
	return _prontas[chave]

static func _c(m: Molde, x: float, y: float, z: float, l: float, a: float, f: float, cor: String, giro := 0.0) -> void:
	m.caixa(Vector3(x, y, z), Vector3(l, a, f), Color(cor), Basis(Vector3.BACK, giro))

# O que brilha sozinho entra como mais uma superfície.
static func _com_brilho(m: Molde, aceso: Molde) -> ArrayMesh:
	var malha := m.malha()
	var arrays := aceso.malha().surface_get_arrays(0)
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha.surface_set_material(malha.get_surface_count() - 1, Malha.material_aceso())
	return malha

static func porta(liga: int) -> ArrayMesh:
	return _guardada("porta %d" % liga, {Planta.Liga.CHAVE: _de_chave, Planta.Liga.MESTRA: _grande}.get(liga, _do_atalho))

# Tábua escura com cintas de ferro, e o cadeado no meio.
static func _de_chave() -> ArrayMesh:
	var m := Molde.new()
	for k in 5:
		_c(m, -1.2 + k * 0.6, 1.5, 0, 0.58, 3.0, 0.26 if k % 2 == 0 else 0.22, MADEIRA[k % 3])
	for y: float in [0.5, 2.5]:
		_c(m, 0, y, 0, 3.0, 0.26, 0.34, FERRO)
		for k in 6:
			_c(m, -1.25 + k * 0.5, y, 0, 0.1, 0.1, 0.4, FERRO_CLARO)
	_c(m, 0, 1.45, 0, 0.92, 0.92, 0.36, FERRO)
	_c(m, 0, 1.38, 0, 0.62, 0.56, 0.46, OURO)
	for x: float in [-0.19, 0.19]:
		_c(m, x, 1.75, 0, 0.09, 0.3, 0.3, FERRO_CLARO)
	_c(m, 0, 1.88, 0, 0.47, 0.09, 0.3, FERRO_CLARO)
	_c(m, 0, 1.44, 0, 0.15, 0.15, 0.48, BREU, PI / 4)
	_c(m, 0, 1.3, 0, 0.08, 0.2, 0.48, BREU)
	return m.malha()

# A que pede mais de uma chave: tábua de raiz, cintas, e um cadeado por chave, em pé um do lado do outro.
static func de_fechos(quantos: int) -> ArrayMesh:
	return _guardada("fechos %d" % quantos, func() -> ArrayMesh:
		var m := Molde.new()
		for k in 5:
			_c(m, -1.2 + k * 0.6, 1.5, 0, 0.58, 3.0, 0.26 if k % 2 == 0 else 0.22, MADEIRA[(k + 1) % 3])
		for y: float in [0.45, 2.55]:
			_c(m, 0, y, 0, 3.0, 0.26, 0.34, FERRO)
			for k in 6:
				_c(m, -1.25 + k * 0.5, y, 0, 0.1, 0.1, 0.4, FERRO_CLARO)
		_c(m, 0, 1.45, 0, 2.7, 0.86, 0.32, FERRO)
		for k in quantos:
			var x := onde_o_fecho(k, quantos).x
			_c(m, x, 1.38, 0, 0.56, 0.52, 0.42, OURO)
			for lado: float in [-0.17, 0.17]:
				_c(m, x + lado, 1.73, 0, 0.08, 0.28, 0.28, FERRO_CLARO)
			_c(m, x, 1.85, 0, 0.42, 0.08, 0.28, FERRO_CLARO)
			_c(m, x, 1.36, 0, 0.13, 0.24, 0.44, BREU)
		return m.malha())

static func onde_o_fecho(k: int, quantos: int) -> Vector3:
	return Vector3((k - (quantos - 1) / 2.0) * 0.86, 1.38, 0)

# O fecho cuja chave a pessoa já tem.
static func fecho_aceso() -> ArrayMesh:
	return _guardada("fecho aceso", func() -> ArrayMesh:
		var aceso := Molde.new()
		_c(aceso, 0, 0, 0, 0.6, 0.56, 0.45, "#a8661c")
		_c(aceso, 0, 0, 0, 0.4, 0.36, 0.5, "#ffb84d")
		return _com_brilho(Molde.new(), aceso))

# Duas folhas de pedra escura, moldura de ouro e um olho fechado de pedra vermelha no meio, com o buraco da chave.
static func _grande() -> ArrayMesh:
	var m := Molde.new()
	var aceso := Molde.new()
	for lado: float in [-1.0, 1.0]:
		_c(m, lado * 1.25, 2.5, 0, 2.46, 5.0, 0.5, ESCURA[0])
		_c(m, lado * 1.25, 4.1, 0, 1.7, 0.9, 0.58, ESCURA[2])
		_c(m, lado * 1.25, 0.95, 0, 1.7, 0.9, 0.58, ESCURA[2])
		_c(m, lado * 2.36, 2.5, 0, 0.24, 5.0, 0.64, OURO)
	for y: float in [0.13, 4.87]:
		_c(m, 0, y, 0, 5.0, 0.26, 0.64, OURO)
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0) * 1.12
		_c(m, d.x, 2.5 + d.y, 0, 0.2, 0.94, 0.72, OURO, k * TAU / 8.0)
		if k % 2 == 1:
			_c(m, d.x * 1.42, 2.5 + d.y * 1.42, 0, 0.16, 0.5, 0.62, OURO_CLARO, k * TAU / 8.0 + PI / 2.0)
	for giro: float in [0.0, PI / 4.0]:
		_c(m, 0, 2.5, 0, 1.6, 1.6, 0.62, ESCURA[1], giro)
	for lado: float in [-1.0, 1.0]:
		_c(aceso, lado * 0.42, 2.5, 0, 0.42, 0.3, 0.7, "#b0301f", lado * 0.5)
	_c(m, 0, 2.62, 0, 0.34, 0.34, 0.76, BREU, PI / 4.0)
	_c(m, 0, 2.3, 0, 0.17, 0.44, 0.76, BREU)
	return _com_brilho(m, aceso)

# Laje inteira de um lado; do outro, a tranca de madeira que se levanta.
static func _do_atalho() -> ArrayMesh:
	var m := Molde.new()
	_c(m, 0, 1.5, 0, 3.0, 3.0, 0.2, "#45423c")
	for y in 4:
		for x in 3:
			var junta := y % 2  # uma fileira sim, outra não, a junta anda
			var largo := 0.94 if junta == 0 else 1.26 if x == 1 else 0.78
			_c(m, (x - 1) * (1.0 if junta == 0 else 1.09), 0.375 + y * 0.75, 0, largo, 0.69, 0.32 + 0.05 * ((x + y) % 2), PEDRA[(x * 2 + y) % 3])
	for musgo: Array in [[-1.1, 0.12, 0.7, 0.2], [0.9, 0.1, 0.9, 0.16], [-0.5, 2.3, 0.5, 0.12], [1.15, 1.6, 0.4, 0.14]]:
		_c(m, musgo[0], musgo[1], 0, musgo[2], musgo[3], 0.42, "#66753c")
	_c(m, 0, 1.5, 0.05, 0.62, 0.62, 0.42, "#5b574f", PI / 4.0)
	for x: float in [-0.95, 0.95]:
		_c(m, x, 1.42, -0.3, 0.2, 0.52, 0.34, FERRO)
	_c(m, 0, 1.5, -0.33, 2.8, 0.28, 0.2, MADEIRA[2])
	return m.malha()

# tam: metade da largura, e a altura
static func grade(tam: Vector2i) -> ArrayMesh:
	return _guardada("grade %s" % tam, func() -> ArrayMesh:
		var m := Molde.new()
		var largo := tam.x * 2 + 1.0
		var quantas := roundi(largo / 0.5)
		for k in quantas:
			var x := (k + 0.5) * largo / quantas - largo / 2.0
			_c(m, x, tam.y / 2.0 + 0.1, 0, 0.11, tam.y - 0.2, 0.11, FERRO if k % 2 == 0 else "#565e67")
			_c(m, x, 0.16, 0, 0.13, 0.13, 0.08, FERRO_CLARO, PI / 4.0)
		for y: float in [0.62, tam.y / 2.0 + 0.3, tam.y - 0.12]:
			_c(m, 0, y, 0, largo, 0.13, 0.16, FERRO_CLARO)
		return m.malha())

static func chave(da_grande: bool) -> ArrayMesh:
	return _guardada("chave %s" % da_grande, func() -> ArrayMesh:
		var m := Molde.new()
		var aceso := Molde.new()
		var t := 1.35 if da_grande else 1.0
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8.0) * 0.15 * t
			_c(m, d.x, 0.2 * t + d.y, 0, 0.06 * t, 0.14 * t, 0.07 * t, OURO if k % 2 == 0 else OURO_CLARO, k * TAU / 8.0)
		_c(m, 0, -0.14 * t, 0, 0.07 * t, 0.42 * t, 0.07 * t, OURO)
		for y: float in [-0.31, -0.2]:
			_c(m, 0.085 * t, y * t, 0, 0.12 * t, 0.06 * t, 0.06 * t, OURO_CLARO)
		_c(aceso, 0, 0.2 * t, 0, 0.12 * t, 0.12 * t, 0.09 * t, "#c23a24" if da_grande else "#ffe9a8", PI / 4.0)
		return _com_brilho(m, aceso))

static func arca() -> ArrayMesh:
	return _guardada("arca", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.24, 0, 0.92, 0.48, 0.64, MADEIRA[1])
		_c(m, 0, 0.46, 0, 0.8, 0.05, 0.52, BREU)
		for x: float in [-0.43, 0.43]:
			_c(m, x, 0.24, 0, 0.12, 0.5, 0.7, OURO)
		_c(m, 0, 0.05, 0, 0.98, 0.1, 0.7, FERRO)
		return m.malha())

# Contada da dobradiça.
static func tampa() -> ArrayMesh:
	return _guardada("tampa", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.09, 0.32, 0.92, 0.18, 0.66, MADEIRA[2])
		_c(m, 0, 0.2, 0.32, 0.92, 0.09, 0.44, MADEIRA[0])
		for x: float in [-0.43, 0.43]:
			_c(m, x, 0.11, 0.32, 0.12, 0.24, 0.7, OURO)
		_c(m, 0, 0.02, 0.66, 0.2, 0.24, 0.08, OURO_CLARO)
		return m.malha())

# O que sai pela fresta da tampa e em volta do fecho, na cor da raridade.
static func brilho_da_arca(raridade: String) -> ArrayMesh:
	return _guardada("brilho " + raridade, func() -> ArrayMesh:
		var m := Molde.new()
		var cor: String = "#" + (Saque.COR[raridade] as Color).darkened(0.25).to_html(false)
		_c(m, 0, 0.485, 0, 0.99, 0.035, 0.75, cor)
		_c(m, 0, 0.5, 0.37, 0.3, 0.3, 0.02, cor, PI / 4.0)
		for x: float in [-0.43, 0.43]:
			_c(m, x, 0.1, 0.37, 0.05, 0.16, 0.02, cor)
		var malha := m.malha()
		malha.surface_set_material(0, Malha.material_aceso())
		return malha)

static func base_da_alavanca() -> ArrayMesh:
	return _guardada("base", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.13, 0, 0.66, 0.26, 0.56, PEDRA[1])
		_c(m, 0, 0.31, 0.17, 0.4, 0.14, 0.1, FERRO)
		_c(m, 0, 0.31, -0.17, 0.4, 0.14, 0.1, FERRO)
		return m.malha())

static func haste() -> ArrayMesh:
	return _guardada("haste", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.32, 0, 0.09, 0.64, 0.09, FERRO_CLARO)
		_c(m, 0, 0.68, 0, 0.2, 0.2, 0.2, "#b8402e", PI / 4.0)
		return m.malha())

# A mesa do altar: pedra escura com friso de ouro. As três pedras que contam os dias e o que flutua em cima são do AltarDoChefe.
static func altar() -> ArrayMesh:
	return _guardada("altar", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.09, 0, 1.7, 0.18, 1.1, PEDRA[1])
		_c(m, 0, 0.45, 0, 1.2, 0.56, 0.7, ESCURA[0])
		for x: float in [-0.52, 0.52]:
			_c(m, x, 0.45, 0, 0.2, 0.6, 0.82, ESCURA[2])
		_c(m, 0, 0.8, 0, 1.6, 0.16, 1.0, ESCURA[1])
		_c(m, 0, 0.74, 0, 1.66, 0.05, 1.06, OURO)
		_c(m, 0, 0.9, 0, 0.62, 0.06, 0.62, OURO)
		_c(m, 0, 0.92, 0, 0.44, 0.06, 0.44, BREU)
		return m.malha())

static func pedrinha() -> ArrayMesh:
	return _guardada("pedrinha", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0, 0, 0.17, 0.17, 0.1, "#ffffff", PI / 4.0)
		return m.malha())

static func braseiro() -> ArrayMesh:
	return _guardada("braseiro", func() -> ArrayMesh:
		var m := Molde.new()
		var aceso := Molde.new()
		_c(m, 0, 0.07, 0, 0.56, 0.14, 0.56, PEDRA[1])
		_c(m, 0, 0.36, 0, 0.26, 0.5, 0.26, PEDRA[0])
		_c(m, 0, 0.68, 0, 0.62, 0.2, 0.62, FERRO)
		for giro in 4:
			var d := Vector2.from_angle(giro * PI / 2.0 + PI / 4.0) * 0.4
			m.caixa(Vector3(d.x, 0.8, d.y), Vector3(0.09, 0.26, 0.09), Color(FERRO_CLARO))
		_c(aceso, 0, 0.79, 0, 0.5, 0.06, 0.5, "#c8481c")
		return _com_brilho(m, aceso))

# Uma laje lisa em pé, com moldura, e nada escrito: o lugar está guardado pra história.
static func painel() -> ArrayMesh:
	return _guardada("painel", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.14, 0, 2.1, 0.28, 0.8, ESCURA[0])
		_c(m, 0, 1.45, 0, 1.6, 2.4, 0.3, PEDRA[2])
		for x: float in [-0.86, 0.86]:
			_c(m, x, 1.45, 0, 0.2, 2.5, 0.46, ESCURA[2])
		_c(m, 0, 2.72, 0, 2.0, 0.24, 0.5, ESCURA[1])
		return m.malha())

# A placa embaixo do trilho: a pedra aparece dos dois lados dele.
static func placa() -> ArrayMesh:
	return _guardada("placa", func() -> ArrayMesh:
		var m := Molde.new()
		_c(m, 0, 0.03, 0, 1.5, 0.1, 1.5, ESCURA[0])
		_c(m, 0, 0.06, 0, 1.3, 0.1, 1.3, PEDRA[2])
		return m.malha())

# O friso que chama o olho.
static func placa_acesa() -> ArrayMesh:
	return _guardada("placa acesa", func() -> ArrayMesh:
		var m := Molde.new()
		for lado: float in [-1.0, 1.0]:
			_c(m, lado * 0.58, 0.1, 0, 0.09, 0.05, 1.24, "#d98a1e")
			_c(m, 0, 0.1, lado * 0.58, 1.24, 0.05, 0.09, "#d98a1e")
		var malha := m.malha()
		malha.surface_set_material(0, Malha.material_aceso())
		return malha)

# A seta do desvio, deitada, apontando pro z.
static func seta() -> ArrayMesh:
	return _guardada("seta", func() -> ArrayMesh:
		var m := Molde.new()
		m.caixa(Vector3(0, 0.05, -0.12), Vector3(0.2, 0.07, 0.62), Color("#d8402c"))
		for k in 4:
			m.caixa(Vector3(0, 0.05, 0.2 + k * 0.085), Vector3(0.56 - k * 0.15, 0.07, 0.09), Color("#d8402c"))
		m.caixa(Vector3(0, 0.03, 0), Vector3(0.3, 0.05, 0.3), Color(FERRO), Basis(Vector3.UP, PI / 4.0))
		return m.malha())
