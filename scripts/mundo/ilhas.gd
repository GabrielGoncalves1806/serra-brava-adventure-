extends RefCounted
class_name Ilhas
# O mapa do mundo: onde fica cada ilha, que cara ela tem e quem mora nela. Quem levanta a terra é a Ilha; quem põe no mundo é o Arquipelago.

const FUNDO := 6           # blocos de água no mar aberto
const COMECA_A_DESCER := 128.0  # m do meio da ilha de casa: até aí é a beirada de mar dela, que tem 1 bloco
const DESCE_A_CADA := 4.0
const CASA := {"id": "casa", "nome": "Sua ilha", "centro": Vector2i(Mundo.MEIO, Mundo.MEIO), "raio": 115.0, "origem": Vector2i.ZERO, "lado": 256, "giro": 0.0}
# raio = até a praia, mais ou menos; lado = do quadrado dela, múltiplo de 16 e com mar em toda a beirada; longe = m entre o meio dela e o da ilha de casa
const FORMAS := {
	"farol": {"nome": "Ilha do Farol", "raio": 46.0, "lado": 128, "longe": 250.0},
	"grande": {"nome": "Terra Grande", "raio": 214.0, "lado": 512, "longe": 543.06},
	"partida": {"nome": "Ilha Partida", "raio": 60.0, "lado": 160, "longe": 272.0},
	"canion": {"nome": "Ilha do Cânion", "raio": 104.0, "lado": 256, "longe": 424.0},  # as que vieram depois entram no fim: o sorteio das de antes não muda
	"outono": {"nome": "Bosque de Outono", "raio": 62.0, "lado": 160, "longe": 368.0},
}
const NOVAS := ["canion", "outono"]  # chegaram com gente já jogando: em partida antiga só entram se não tem nada de ninguém no quadrado delas. Ver Arquipelago.sem_lugar
# Quem mora em cada ilha. Bicho manso: por bioma, como em Fauna.SORTEIO (sem o bioma, vale o de lá). lobo = quantos andam juntos de dia; 0 = não tem.
# Inimigo novo: uma linha em cada ilha em que ele mora, e quem faz ele nascer pergunta Ilhas.mora("nome", onde).
const MORAM := {
	"casa": {"lobo": 3, "ogro": 1, "goblin": 1, "aranha": 2, "sapo": 2, "slime": 2, "raposa": 1, "cabra": 2},
	"farol": {"aranha": 1, "slime": 1, "raposa": 1, "bichos": {Terreno.Bioma.MATA: ["coelho", "cervo"], Terreno.Bioma.CAMPO: ["coelho"]}},
	"partida": {"aranha": 1, "slime": 1, "bichos": {Terreno.Bioma.MATA: ["coelho", "cervo"], Terreno.Bioma.CAMPO: ["coelho", "coelho", "cervo"]}},
	"canion": {"lobo": 2, "bichos": {Terreno.Bioma.CANION: ["coelho", "coelho", "javali"], Terreno.Bioma.CAMPO: ["coelho", "coelho", "javali"]}},
	"outono": {"raposa": 1, "bichos": {Terreno.Bioma.OUTONO: ["cervo", "coelho", "coelho"], Terreno.Bioma.CAMPO: ["cervo", "coelho", "coelho"]}},
	"grande": {"lobo": 4, "goblin": 1, "aranha": 2, "sapo": 2, "slime": 3, "raposa": 1, "cabra": 2, "bichos": {Terreno.Bioma.CAMPO: ["cervo", "cervo", "javali", "coelho"], Terreno.Bioma.MATA: ["cervo", "javali", "javali"]}},
}

static var _semente := -1
static var _lista: Array[Dictionary] = []
static var _fora: Array[String] = []  # as que esta partida não tem

# As outras ilhas desta semente, sem a de casa: {id, nome, centro, raio, origem, lado, giro}. centro e origem em blocos do mundo.
static func lista(semente: int) -> Array[Dictionary]:
	if semente == _semente:
		return _lista
	var nova: Array[Dictionary] = []
	var quina := int(Gerador._hash(semente, 9001, 3) * 4.0)  # o canto do mundo em que fica a maior; as outras se arrumam em volta
	var pro_lado := 0 if Gerador._hash(semente, 9002, 5) < 0.5 else 1
	for id: String in FORMAS:
		var f: Dictionary = FORMAS[id]
		var rumo := _rumo(id, quina, pro_lado, Gerador._hash(semente, 9003 + nova.size(), 7) - 0.5)
		var canto: Vector2 = Vector2(Mundo.MEIO, Mundo.MEIO) + rumo * f["longe"] - Vector2.ONE * f["lado"] / 2.0
		var origem := Vector2i((canto / Mundo.CHUNK).round()) * Mundo.CHUNK
		var ilha := f.duplicate()
		ilha.merge({"id": id, "origem": origem, "centro": origem + Vector2i.ONE * (int(f["lado"]) / 2), "giro": Gerador._hash(semente, 9010 + nova.size(), 11) * TAU})
		nova.append(ilha)
	_lista = nova.filter(func(i: Dictionary) -> bool: return not i["id"] in _fora)
	_semente = semente
	return _lista

# Nesta partida estas ilhas não existem: ali é mar.
static func tirar(quais: Array[String]) -> void:
	_fora = quais
	_semente = -1

# A grande vai num canto do mundo; as pequenas, de frente pra um lado da ilha de casa. Assim nenhum quadrado encosta em outro.
static func _rumo(id: String, quina: int, pro_lado: int, torce: float) -> Vector2:
	if id in ["grande", "canion"]:  # a do cânion, no canto oposto
		return Vector2.from_angle((quina + (0.5 if id == "grande" else 2.5)) * PI / 2.0)
	if id == "outono":  # no canto livre que é vizinho do Farol: de cima da torre se vê o dourado dela
		return Vector2.from_angle((quina + (1.5 if pro_lado == 1 else 3.5)) * PI / 2.0)
	var do_outro_lado := 2 if id == "partida" else 0  # pra todo canto do mar tem alguma coisa
	return Vector2.from_angle((quina + pro_lado + do_outro_lado) * PI / 2.0 + torce * 0.5)

# A ilha em que p está, contando o mar em volta dela; {} = mar aberto.
static func em(p: Vector3) -> Dictionary:
	if Mundo.em_casa(floori(p.x), floori(p.z)):
		return CASA
	for i in lista(Jogo.semente):
		if Rect2(Vector2(i["origem"]), Vector2.ONE * i["lado"]).has_point(Vector2(p.x, p.z)):
			return i
	return {}

# Este inimigo mora aqui? Devolve quantos (0 = não).
static func mora(quem: String, p: Vector3) -> int:
	return MORAM.get(em(p).get("id", ""), {}).get(quem, 0)

# Os mansos deste lugar; [] = os de sempre do bioma. De dentro da água, valem os do campo dela.
static func bichos(p: Vector3, bioma: int) -> Array:
	if bioma == Terreno.Bioma.MAR:
		bioma = Terreno.Bioma.CAMPO
	return MORAM.get(em(p).get("id", ""), {}).get("bichos", {}).get(bioma, [])

# De que lugar é o ar em p: no braço de mar do cânion, e na ponte por cima dele, o chão é mar, mas o ar é o do cânion. No lago do bosque de outono, o mesmo.
static func ar(p: Vector3) -> int:
	var bioma := Jogo.mundo.bioma(p)
	var ilha := em(p) if bioma == Terreno.Bioma.MAR else {}
	return {"canion": Terreno.Bioma.CANION, "outono": Terreno.Bioma.OUTONO}.get(ilha.get("id", ""), bioma) if not ilha.is_empty() and ate(ilha, p) < -8.0 else bioma

# Metros de p até a praia, por fora.
static func ate(ilha: Dictionary, p: Vector3) -> float:
	return Vector2(p.x, p.z).distance_to(Vector2(ilha["centro"])) - ilha["raio"]

# "norte", "sudeste"... de quem está em `de`.
static func pra_que_lado(de: Vector3, ate_la: Vector3) -> String:
	var falta := ate_la - de
	return ["leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste", "norte", "nordeste"][posmod(roundi(atan2(falta.z, falta.x) / (TAU / 8.0)), 8)]

# Blocos de água no mar em volta da ilha de casa. As outras têm o fundo delas no próprio Trecho.
static func fundura(x: int, z: int) -> int:
	var dx := x + 0.5 - Mundo.MEIO
	var dz := z + 0.5 - Mundo.MEIO
	return clampi(1 + int((sqrt(dx * dx + dz * dz) - COMECA_A_DESCER) / DESCE_A_CADA), 1, FUNDO)
