extends "res://tests/dungeon_de_teste.gd"
# O salão de prova do dragão: a dungeon de prova com ele no lugar do chefe, e um ninho redondo com seis colunas de gelo. Não existe no jogo: os dados entram ao montar e saem ao limpar.

const QUAL := "salao_do_dragao"
const NINHO := {"nome": "ninho de prova", "tipo": "chefe", "desenho": [
	"########.........########",
	"######.............######",
	"####.........L.......####",
	"###...................###",
	"##..........G..........##",
	"##.....................##",
	"#.......................#",
	"#...G...............G...#",
	".........................",
	".........................",
	".........................",
	".........................",
	"............X............",
	".........................",
	".........................",
	".........................",
	"....G...............G....",
	"#.......................#",
	"#.......................#",
	"##..........G..........##",
	"##.....................##",
	"###...................###",
	"####.........B.......####",
	"######.............######",
	"########.........########"]}
const CHEFE := {"de": "dragao", "chefe": "Dragão da geleira", "vida": 480, "solta": {},
	"ponto": {"forma": "escama", "parte": "peito", "onde": [0, 1.86, 1.84], "raio": 0.46, "dura": 5.0, "batida": 1.35, "depois_de": ["soterrado"], "furia": 0.9, "cor": "#ffb03a",
		"aviso": "A escama dele não racha: faça o fogo pegar numa coluna perto dele"}}

var dragao: Dragao
var _salas_de_antes: Array

func montar_salao(semente := 5, pessoa := Vector3(0, 0, 9)) -> Dragao:
	_salas_de_antes = Dados.salas_arr
	Dados.salas_arr = _salas_de_antes.filter(func(s: Dictionary) -> bool: return s["nome"] != "arena") + [NINHO]
	var receita: Dictionary = Dados.masmorra("prova").duplicate(true)
	receita["chefe"] = CHEFE
	Dados.masmorras_arr[QUAL] = receita
	montar(semente, 0, {}, QUAL)
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	por_pessoa(pessoa)
	olhar()
	olhar()
	dragao = d.vivas.salas[Planta.CHEFE].bichos[0]
	dragao.atencao.fase = Atencao.Fase.BRAVO
	dragao._era = Atencao.Fase.BRAVO
	return dragao

# Contado do meio do ninho, em m.
func no_ninho(onde: Vector3) -> Vector3:
	var m := d.miolo(Planta.CHEFE)
	return Vector3(m.get_center().x, m.position.y, m.get_center().z) + onde

func por_pessoa(onde: Vector3) -> void:
	j._pular_pra(no_ninho(onde))

func por_dragao(onde: Vector3) -> void:
	dragao.corpo.position = no_ninho(onde)
	dragao._de = dragao.corpo.position

func colunas() -> Array:
	return ColunaDeGelo.de_pe(mundo)

# A coluna mais perto deste lugar do ninho.
func coluna(onde: Vector3) -> ColunaDeGelo:
	var lista := colunas()
	lista.sort_custom(func(a: ColunaDeGelo, b: ColunaDeGelo) -> bool: return a.meio().distance_to(no_ninho(onde)) < b.meio().distance_to(no_ninho(onde)))
	return lista[0]

# Conta os passos na mão, do dragão e das colunas; devolve em quantos s `ate` valeu, ou INF.
func passar(s: float, ate := Callable()) -> float:
	for k in int(s * 60.0):
		if is_instance_valid(dragao) and dragao.vida > 0:
			dragao._physics_process(DT)
		for c in ColunaDeGelo.todas.duplicate():
			if is_instance_valid(c):
				c.passar(DT)
		if ate.is_valid() and ate.call():
			return k / 60.0
	return INF

func limpar() -> void:
	Dados.salas_arr = _salas_de_antes
	Dados.masmorras_arr.erase(QUAL)
	super()
