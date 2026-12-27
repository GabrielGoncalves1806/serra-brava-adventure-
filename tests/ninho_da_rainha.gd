extends "res://tests/dungeon_de_teste.gd"
# O ninho de prova da Aranha-rainha: a dungeon de prova com ela no lugar do chefe, numa sala redonda com seis tocos e quatro casulos. Não existe no jogo: os dados entram ao montar e saem ao limpar.

const QUAL := "ninho_da_rainha"
const NINHO := {"nome": "ninho de prova", "tipo": "chefe", "desenho": [
	"########.........########",
	"######.............######",
	"####.........L.......####",
	"###..................u###",
	"##.....w........w......##",
	"##.....................##",
	"#.......................#",
	"#...................B...#",
	".u.......................",
	".........................",
	"....w...............w....",
	".........................",
	"............X............",
	".........................",
	".........................",
	".........................",
	".........................",
	"#.....w...........w.....#",
	"#u.....................u#",
	"##.....................##",
	"##.....................##",
	"###...................###",
	"####.................####",
	"######.............######",
	"########.........########"]}

var rainha: Rainha
var _salas_de_antes: Array

func montar_ninho(semente := 5, pessoa := Vector3(0, 0, 8)) -> Rainha:
	_salas_de_antes = Dados.salas_arr
	Dados.salas_arr = _salas_de_antes.filter(func(s: Dictionary) -> bool: return s["nome"] != "arena") + [NINHO]
	var receita: Dictionary = Dados.masmorra("prova").duplicate(true)
	receita["chefe"] = Dados.masmorra("arvore_oca")["chefe"]
	Dados.masmorras_arr[QUAL] = receita
	montar(semente, 0, {}, QUAL)
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	Jogo.flechas = Flechas.new()
	Jogo.flechas.montar(mundo)
	Jogo.flechas.quebra = 0.0
	por_pessoa(pessoa)
	olhar()
	olhar()
	rainha = d.vivas.salas[Planta.CHEFE].bichos[0]
	rainha.atencao.fase = Atencao.Fase.BRAVO
	rainha._era = Atencao.Fase.BRAVO
	return rainha

# Contado do meio do ninho, em m.
func no_ninho(onde: Vector3) -> Vector3:
	var m := d.miolo(Planta.CHEFE)
	return Vector3(m.get_center().x, m.position.y, m.get_center().z) + onde

func por_pessoa(onde: Vector3) -> void:
	j._pular_pra(no_ninho(onde))

func tocos() -> Array[AmarraDaRainha]:
	return AmarraDaRainha.de(mundo, d.miolo(Planta.CHEFE))

func com_cabo() -> Array[AmarraDaRainha]:
	return tocos().filter(func(a: AmarraDaRainha) -> bool: return a.ligada())

func ovos() -> Array[OvoDaRainha]:
	return OvoDaRainha.de(mundo, d.miolo(Planta.CHEFE))

# Conta os passos na mão; devolve em quantos s `ate` valeu, ou INF.
func passar(s: float, ate := Callable()) -> float:
	for k in int(s * 60.0):
		if is_instance_valid(rainha) and rainha.vida > 0:
			rainha._physics_process(DT)
			for f in rainha.filhotes.duplicate():
				if is_instance_valid(f):
					f._physics_process(DT)
		for a in AmarraDaRainha.todas.duplicate():
			if is_instance_valid(a):
				a.passar(DT)
		if ate.is_valid() and ate.call():
			return k / 60.0
	return INF

func limpar() -> void:
	Dados.salas_arr = _salas_de_antes
	Dados.masmorras_arr.erase(QUAL)
	Jogo.flechas.free()
	Jogo.flechas = null
	super()
