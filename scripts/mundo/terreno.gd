extends RefCounted
class_name Terreno
# A forma da ilha: altura, bioma e rio de cada coluna. Mesma semente, mesma ilha. Quem vira isso em bloco é o Gerador.

enum Bioma { MAR, CAMPO, MATA, SERRA, PANTANO, CANION, OUTONO }  # CANION e OUTONO só existem na ilha deles

const TAM := Mundo.TAM.x
const MEIO := Mundo.MEIO
const NIVEL := Mundo.NIVEL_AGUA
const PLANO := 8              # raio do começo, todo na mesma altura
const BORDA := 34.0           # daqui pra fora começam os outros biomas
const TERCO := TAU / 3.0      # serra, mata e pântano dividem a volta
const SETORES := [Bioma.SERRA, Bioma.MATA, Bioma.PANTANO]
const PICO := 21.0
const MARGEM_PLANA := 3.5     # do rio, contando do último bloco de água
const VALE := 28              # até onde o rio rebaixa o terreno

static var _ultimo: Terreno

var semente := 0
var tam := TAM                    # do lado; só a ilha grande, na hora de cavar o rio, tem outro
var meio := MEIO
var topo := PackedByteArray()     # y do bloco de cima; 0 = água
var bioma := PackedByteArray()
var rio: Dictionary = {}          # Vector2i -> Vector2i da correnteza (ZERO = nascente)
var margem := PackedFloat32Array() # metros até a água do rio, no máximo VALE
var cavernas: Cavernas
var ruinas: Ruinas
var giro := 0.0                   # onde começa a serra, em volta do centro
var sentido := 1.0

static func da(qual: int) -> Terreno:
	if _ultimo == null or _ultimo.semente != qual:
		_ultimo = Terreno.new()
		_ultimo.semente = qual
		_ultimo._levantar()
	return _ultimo

func _levantar() -> void:
	giro = Gerador._hash(semente, 7001, 13) * TAU
	sentido = 1.0 if Gerador._hash(semente, 7002, 29) < 0.5 else -1.0
	topo.resize(TAM * TAM)
	bioma.resize(TAM * TAM)
	var poca := Ruido.mapa(semente + 611, 7.0, TAM)
	_relevo()
	rio = Rio.cavar(self)
	margem = Rio.margem(rio)
	for i in TAM * TAM:
		if topo[i] == 0:
			continue
		if margem[i] == 0.0:
			topo[i] = 0
		elif margem[i] < VALE:
			topo[i] = mini(topo[i], NIVEL + maxi(0, ceili(margem[i] - MARGEM_PLANA)))
		if bioma[i] == Bioma.PANTANO and topo[i] == NIVEL and margem[i] > 2.0 and poca[i] > 0.62:
			topo[i] = 0
	var sem_boca := topo.duplicate()
	for vez in 10:  # quase sempre a primeira serve
		topo = sem_boca.duplicate()
		cavernas = Cavernas.new(self, vez)
		if cavernas.inteira():
			break
	ruinas = Ruinas.new(self)

# Campo no meio e um terço da volta pra cada um dos outros. A divisa entorta, e entre dois biomas passa um corredor de campo.
func _relevo() -> void:
	var morro := Ruido.mapa(semente, 22.0, TAM)
	var morrinho := Ruido.mapa(semente + 40, 10.0, TAM)
	var costa := Ruido.mapa(semente + 101, 26.0, TAM)
	var praia := Ruido.mapa(semente + 102, 8.0, TAM)
	var torto := Ruido.mapa(semente + 201, 34.0, TAM)
	var divisa := Ruido.mapa(semente + 202, 18.0, TAM)
	var pedreira := Ruido.mapa(semente + 301, 19.0, TAM)
	var i := -1
	for z in TAM:
		for x in TAM:
			i += 1
			var dx := x - MEIO
			var dz := z - MEIO
			var r := sqrt(dx * dx + dz * dz)
			var ate_o_mar := (0.80 + 0.15 * costa[i] + 0.04 * praia[i]) * MEIO - r
			if ate_o_mar <= 0.0:
				continue  # topo 0, bioma MAR
			var volta := wrapf((atan2(dz, dx) - giro) * sentido + (torto[i] - 0.5) * 0.9, 0.0, TAU)
			var setor := mini(int(volta / TERCO), 2)
			var ate_a_divisa := minf(volta - setor * TERCO, (setor + 1) * TERCO - volta) * r
			var pra_dentro := r - BORDA - divisa[i] * 14.0
			var peso := smoothstep(0.0, 10.0, pra_dentro) * smoothstep(0.0, 8.0, ate_a_divisa)
			var alto := clampf((morro[i] * 0.7 + morrinho[i] * 0.3 - 0.22) * 9.0 + 1.0, 1.0, 5.9)
			bioma[i] = Bioma.CAMPO
			if peso > 0.5:
				bioma[i] = SETORES[setor]
			if setor == 0:
				var sobe := smoothstep(0.0, 34.0, pra_dentro) * smoothstep(0.0, 26.0, ate_o_mar) * smoothstep(0.0, 26.0, ate_a_divisa)
				alto = lerpf(alto, 4.0 + PICO * sobe * (0.38 + 0.62 * pedreira[i]), peso)
			elif setor == 2:
				alto = lerpf(alto, 0.4, peso)
			var nivel := int(alto)
			# Em volta do começo, no máximo 1 degrau por bloco: senão ele nasce cercado de paredão.
			var degraus := maxi(0, ceili(r) - PLANO)
			if degraus < 4:
				nivel = clampi(nivel, 2 - mini(degraus, 1), 2 + degraus)
			topo[i] = NIVEL + nivel
