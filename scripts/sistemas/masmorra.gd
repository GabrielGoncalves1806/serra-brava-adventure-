extends Node3D
class_name Masmorra
# Uma dungeon no mundo: onde ela fica, que pedra ela tem e em que sala está cada ponto.
# Por dentro tudo é contado como na Alvenaria; `no_mundo` e `daqui` fazem a volta.

var planta: Planta
var canto: Vector3i         # onde fica o canto da casa (0, 0) da planta, no chão das salas
var giro := 0               # quartos de volta da planta
var desce := 0              # degraus da escada
var pecas: Array[Dictionary] = []  # {o_que, onde: Vector3i do mundo, sala}
var caixa: AABB             # tudo, com a casca e a escada
var estado: EstadoDaMasmorra
var vivas: SalasVivas       # o que tem dentro; null enquanto a ilha dela não chega
var _mundo: Mundo
var _miolos: Array[AABB] = []

func montar(mundo: Mundo, da: Planta, lugar: Dictionary) -> void:
	_mundo = mundo
	planta = da
	estado = EstadoDaMasmorra.new(da)
	canto = lugar["canto"]
	giro = lugar["giro"]
	desce = lugar["desce"]
	for k in planta.salas.size():
		_miolos.append(Lote.no_mundo(Alvenaria.miolo(planta, k), canto, giro))
	caixa = _escada()
	for m in _miolos:
		caixa = caixa.merge(m.grow(Alvenaria.CASCA))

func _escada() -> AABB:
	var pe := Alvenaria.pe_da_escada(planta)
	var c := AABB(pe + Vector3i(-1, 0, -3), Vector3(3, desce + Alvenaria.ESCADA, desce + 3))
	return Lote.no_mundo(c, canto, giro).grow(Alvenaria.CASCA)

func dados() -> Dictionary:
	return Dados.masmorra(planta.id)

func tema() -> String:
	return dados().get("tema", "")

func no_mundo(local: Vector3i) -> Vector3i:
	return Lote.girar(local, giro) + canto

func daqui(p: Vector3i) -> Vector3i:
	return Lote.girar(p - canto, posmod(-giro, 4))

# Põe a pedra dela no mundo, como se a ilha tivesse nascido assim.
func assentar() -> void:
	var obra := Alvenaria.new(planta, desce)
	var blocos := {}
	for p: Vector3i in obra.blocos:
		blocos[no_mundo(p)] = Alvenaria.virado(obra.blocos[p], giro)
	_na_saida(blocos)
	_mundo.assentar(blocos)
	pecas.clear()
	for peca in obra.pecas:
		pecas.append({"o_que": peca["o_que"], "onde": no_mundo(peca["onde"]), "sala": peca["sala"]})
	vivas = SalasVivas.new()
	vivas.montar(self, _mundo)
	add_child(vivas)

# Lá em cima ela não tapa nada: a casca só existe embaixo do chão, e a escada sai a céu aberto.
func _na_saida(blocos: Dictionary) -> void:
	for p: Vector3i in blocos.keys():
		if blocos[p] != Mundo.Bloco.AR:
			var chao := _mundo.nasceu(p.x, p.z)
			if p.y > (chao if chao > 0 else Mundo.NIVEL_AGUA - 1):  # 0 = passa embaixo de rio ou de mar, e lá é tudo casca
				blocos.erase(p)

# O número da sala em que o ponto está; -1 = em nenhuma.
func sala_em(p: Vector3) -> int:
	if caixa.has_point(p):
		for k in _miolos.size():
			if _miolos[k].has_point(p):
				return k
	return -1

# As salas de um ponto: a dele ou, no vão de uma porta, as duas; na escada, a da entrada. [] = lá fora.
func em_volta(p: Vector3) -> Array:
	var sala := sala_em(p)
	if sala >= 0:
		return [sala]
	if not caixa.has_point(p):
		return []
	for v in planta.portas:
		if Lote.no_mundo(Alvenaria.vao(v), canto, giro).grow(0.05).has_point(p):
			return [v.de, v.ate]
	return [Planta.ENTRADA] if dela(Vector3i(p.floor())) else []

func miolo(sala: int) -> AABB:
	return _miolos[sala]

# Esta célula é dela? O ar das salas, a escada e a casca de pedra em volta.
func dela(p: Vector3i) -> bool:
	var meio := Vector3(p) + Vector3.ONE * 0.5
	if not caixa.has_point(meio):
		return false
	if _miolos.any(func(m: AABB) -> bool: return m.grow(Alvenaria.CASCA).has_point(meio)):
		return true
	# a escada: cada degrau com a casca dele, que passa por cima e por baixo dos vizinhos
	var c := daqui(p) - Alvenaria.pe_da_escada(planta)
	if absi(c.x) > 1 + Alvenaria.CASCA or c.z < -3 or c.z > desce - 1 + Alvenaria.CASCA:
		return false
	return c.y >= maxi(c.z + 1 - Alvenaria.CASCA, 0) - Alvenaria.CASCA and c.y < clampi(c.z + 1 + Alvenaria.CASCA, 0, desce) + Alvenaria.ESCADA + Alvenaria.CASCA

# Ninguém quebra, põe nem molha aqui? Tudo dela, até o chefe cair; depois, só a sala dele, que é onde se luta de novo.
func selada(p: Vector3i) -> bool:
	return estado.selada() or _miolos[Planta.CHEFE].grow(Alvenaria.CASCA).has_point(Vector3(p) + Vector3.ONE * 0.5)

# Onde se fica de pé do lado de fora, olhando pra escada.
func porta_de_fora() -> Vector3i:
	return no_mundo(Alvenaria.pe_da_escada(planta) + Vector3i(0, desce + 1, desce + 1))

func salvar() -> Dictionary:
	return {"planta": planta.salvar(), "canto": [canto.x - Mundo.MEIO, canto.y, canto.z - Mundo.MEIO], "giro": giro, "desce": desce, "estado": estado.salvar()}

func carregar(d: Dictionary) -> void:
	estado.carregar(d)
	if vivas != null:
		vivas.refazer()

static func lugar_do_save(d: Dictionary) -> Dictionary:
	return {"canto": Vector3i(int(d["canto"][0]) + Mundo.MEIO, int(d["canto"][1]), int(d["canto"][2]) + Mundo.MEIO), "giro": int(d["giro"]), "desce": int(d["desce"])}
