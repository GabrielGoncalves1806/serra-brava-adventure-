extends RefCounted
class_name BausFalsos
# Onde ficam os mímicos: um canto de sala de caverna em que não mora ninguém, e algumas ruínas da ilha de casa. Sempre os mesmos lugares, em cada ilha.
# Valem as regras das Tocas: nascem fora da vista, luz ou construção no lugar impede, e quem caiu demora a voltar.

const NAS_SALAS := 60      # de cada cem salas vazias, quantas têm um
const NAS_RUINAS := 55
const JUNTOS := 1          # vivos ao mesmo tempo
const LONGE_DO_CAVALEIRO := 16.0   # m: na ruína em que ele mora, baú é baú
const PASSOS := 260        # quanto do chão se olha pra achar um canto

var lista: Array[Tocas.Toca] = []
var _tocas: Tocas
var _mundo: Mundo

func _init(tocas: Tocas, mundo: Mundo) -> void:
	_tocas = tocas
	_mundo = mundo
	Esqueleto._pronto("mimico")  # monta o corpo agora, e não na hora em que aparece

static func _cem(p: Vector3, semente: int) -> int:
	return posmod(hash([semente, floori(p.x), floori(p.y), floori(p.z)]), 100)

func morar(lugar: Vector3, raio: float) -> void:
	var t := Tocas.Toca.new()
	t.lugar = lugar
	t.raio = raio
	t.quantos = 1
	t.vivos = 1
	lista.append(t)

# vazias = as salas sem goblin (ver Tocas); as que o Breu pegou também não servem.
func das_salas(vazias: Array[Dictionary], semente: int) -> void:
	for s in vazias:
		if _cem(s["pos"], semente) < NAS_SALAS and not _tocas.breu.lista.any(func(n: Breu.Ninho) -> bool: return n.lugar == s["pos"]):
			morar(s["pos"], s["raio"])

func das_ruinas(ruinas: Array[Dictionary], semente: int) -> void:
	for r in ruinas:
		var p := Trilha.meio(r["pos"])
		if _cem(p, semente) < NAS_RUINAS:
			morar(p, r["raio"])

func passo(gente: Array[Pessoa]) -> void:
	for t in lista:
		if Jogo.redutos != null and Fauna._distancia(Jogo.redutos.todos["cavaleiro"].lugar, t.lugar) < LONGE_DO_CAVALEIRO:
			continue
		if _tocas.cuidar(t, gente) or t.vivos <= 0 or not _tocas.da_pra_nascer(t, gente):
			continue
		if Jogo.fauna.bichos.filter(func(a: Animal) -> bool: return a is Mimico).size() < JUNTOS:
			_povoar(t)

# De costas pra uma parede, com espaço na frente, como baú que alguém pôs ali.
func _povoar(t: Tocas.Toca) -> void:
	t.tenta_em = Jogo.tempo + Tocas.TENTA_A_CADA
	var chao := Trilha.chao(_mundo, Vector3i(_tocas._livre_perto(t.lugar).floor()), ceili(t.raio * 1.6), PASSOS).keys()
	chao = chao.filter(func(c: Vector3i) -> bool: return Fauna._distancia(Trilha.meio(c), t.lugar) < t.raio + 1.0)
	chao.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return hash(a) < hash(b))  # o mesmo canto sempre
	for c: Vector3i in chao:
		for d in Trilha.LADOS:
			if not _mundo.barra(c + d) or _mundo.barra(c - d) or _mundo.barra(c - d * 2) or _mundo.barra(c + Vector3i.UP):
				continue
			var p := Trilha.meio(c)
			if _tocas._tem_gente(p) or Jogo.fauna.a_vista(p + Vector3.UP * 0.5):
				break
			var m: Mimico = Jogo.fauna.talvez_dourado(Jogo.fauna.criar("mimico", p))
			m.virar_pra(atan2(-d.x, -d.z))
			m.morreu.connect(_tocas.caiu.bind(t))
			t.bichos.append(m)
			return
