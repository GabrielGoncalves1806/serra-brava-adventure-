extends RefCounted
class_name Visitas
# Quem aparece em volta de quem joga, sem lugar marcado e fora do limite dos bichos de caça. Quantos ao mesmo tempo, em cada ilha, é o Ilhas.MORAM.
# Bicho novo: uma linha aqui e uma lá. O sorteio é só daqui: o da Fauna não muda por causa deles.

# biomas; longe = m de quem joga; cada = s até o próximo, depois que um caiu ou se foi; fogo e obra = m que guarda de fogueira e de construção
const QUEM := {
	"slime": {"biomas": [Terreno.Bioma.CAMPO, Terreno.Bioma.PANTANO], "longe": [14.0, 32.0], "cada": [25.0, 50.0], "fogo": 8.0, "obra": 8.0},
	"raposa": {"biomas": [Terreno.Bioma.MATA, Terreno.Bioma.CAMPO, Terreno.Bioma.OUTONO], "longe": [18.0, 36.0], "cada": [60.0, 120.0], "fogo": 6.0, "obra": 10.0},
	"cabra": {"biomas": [Terreno.Bioma.SERRA], "longe": [16.0, 36.0], "cada": [50.0, 100.0], "fogo": 6.0, "obra": 10.0},
}
const COMECA := 3.0       # s depois de abrir a partida: quem abre já encontra alguém
const TENTA := 1.0        # s entre uma tentativa e outra, enquanto não acha lugar
const FUNDO := 3.0        # m de terra em cima de quem joga: lá dentro não vem visita

var sorte := RandomNumberGenerator.new()
var _fauna: Fauna
var _mundo: Mundo
var _em := {}             # espécie -> s até olhar de novo

func _init(fauna: Fauna, mundo: Mundo) -> void:
	_fauna = fauna
	_mundo = mundo
	for especie: String in QUEM:
		_em[especie] = COMECA

static func familia(a: Animal) -> String:
	return Animal.linha(a.especie).get("de", a.especie)

static func de_visita(a: Animal) -> bool:
	return (QUEM.has(familia(a)) or Redutos.QUEM.has(a.especie)) and not a.cerca.has_volume()

func passo(dt: float) -> void:
	for especie: String in QUEM:
		_em[especie] -= dt
		if _em[especie] <= 0.0:
			_em[especie] = _chamar(especie)

# Devolve em quantos segundos olhar de novo.
func _chamar(especie: String) -> float:
	var como: Dictionary = QUEM[especie]
	var onde := _fauna._pessoa_para_nascer().corpo.position
	var quantos := Ilhas.mora(especie, onde)
	var vivos := _fauna.bichos.filter(func(a: Animal) -> bool: return familia(a) == especie and not a.cerca.has_volume()).size()
	if vivos >= quantos:
		return _descansa(como)
	if _mundo.fundo(onde + Vector3.UP) > FUNDO:
		return TENTA
	var p: Variant = _fauna.lugar(onde, como["longe"][0], como["longe"][1], como["fogo"], como["longe"][0], 5.0, _serve.bind(como))
	if p == null:
		return TENTA
	var a := _fauna.criar(especie, p)
	if sorte.randi() % Dourado.UM_EM == 0:
		a.dourar()
	a.casa = p
	a.quintal = 12.0
	a.morreu.connect(func(_quem: Animal) -> void: _em[especie] = _descansa(como))
	return TENTA if vivos == 0 and quantos > 1 else _descansa(como)

func _descansa(como: Dictionary) -> float:
	return sorte.randf_range(como["cada"][0], como["cada"][1])

func _serve(p: Vector3, como: Dictionary) -> bool:
	if not _mundo.bioma(p) in como["biomas"]:
		return false
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		if Fauna._distancia(e.position, p) < como["obra"]:
			return false
	return true
