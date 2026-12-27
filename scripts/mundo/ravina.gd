extends RefCounted
class_name Ravina
# Um rasgo comprido, torto e fundo na terra, a céu aberto: paredes em degraus com minério à vista, uma trilha que desce encostada na parede, duas pontes de pedra e um fundo verde.
# Só o plano: diz que blocos mudam numa terra que já existe. O mesmo plano na mesma terra dá sempre os mesmos blocos; quem guarda o lugar é o Ravinas.

const FORMA := 1            # vai no save: mudou a conta daqui, a que já existe continua com a dela
const FUNDO := 8            # y em que se pisa lá embaixo
const LARGO := 5.4          # metade da largura no alto, no meio dela
const FAIXA := 4            # m de altura de cada degrau da parede
const TRILHA := 1.45        # metade da largura
const CABE := 4             # m livres em cima da trilha
const PONTA := 6.0          # m que o fundo leva pra subir, em cada ponta
# por metal: quantos grupos, blocos em cada um, e a altura em que aparece
const MINERIO := {
	Mundo.Bloco.CARVAO: [9, 4, FUNDO, 28], Mundo.Bloco.COBRE: [8, 4, FUNDO, 27],
	Mundo.Bloco.ESTANHO: [5, 3, FUNDO, 24], Mundo.Bloco.FERRO: [6, 4, FUNDO, 17],
}
const PRA_TODO_LADO: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.BACK, Vector3i.FORWARD, Vector3i.UP, Vector3i.DOWN]
const MATO := [[0.50, "arbusto"], [0.80, "cogumelo"], [1.0, "flor_brejo"]]
const LADOS: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.BACK, Vector3i.FORWARD]

var meio: Vector2i          # em blocos do mundo
var rumo := 0.0             # rad
var longo := 76             # m de ponta a ponta
var semente := 0            # a dela
var salas: Array = []       # ver SalasDaRavina: [qual, u, lado]
var sem_escolher := false   # gravada antes de as salas existirem: ver Ravinas.completar
var _frente := Vector2.RIGHT
var _lado := Vector2.DOWN
var _rasgo := {}
var _alto := 0              # y em que se pisa na ponta em que a trilha começa

func _init(onde: Vector2i, pra: float, tamanho: int, sua: int) -> void:
	meio = onde
	rumo = roundf(pra * 1000.0) / 1000.0  # no save vai em milésimos: a conta de volta tem que dar igual
	longo = tamanho
	semente = sua
	_frente = Vector2.from_angle(rumo)
	_lado = _frente.orthogonal()

func metade() -> float:
	return longo / 2.0

# (ao longo, de lado contando do meio dela) da coluna.
func daqui(x: int, z: int) -> Vector2:
	var d := Vector2(x + 0.5 - meio.x, z + 0.5 - meio.y)
	var u := d.dot(_frente)
	return Vector2(u, d.dot(_lado) - _torto(u))

# A coluna que fica u m pra frente e v m pro lado.
func coluna(u: float, v: float) -> Vector2i:
	var p := Vector2(meio) + _frente * u + _lado * (v + _torto(u))
	return Vector2i(p.floor())

func _torto(u: float) -> float:
	return (Gerador._noise(semente + 1, u / 21.0 + 50.0, 0.5) - 0.5) * 13.0 + (Gerador._noise(semente + 2, u / 8.0 + 50.0, 0.5) - 0.5) * 3.0

# Metade da largura no alto, sem os degraus: afina nas pontas.
func largo(u: float) -> float:
	var t := absf(u) / metade()
	return 0.0 if t >= 1.0 else LARGO * pow(1.0 - pow(t, 3.0), 0.6)

# Até onde a parede vai, deste lado e nesta altura. Cada faixa de altura entra e sai por conta própria: daí as saliências.
func _parede(u: float, y: int, g: int, lado: int) -> float:
	var w := largo(u)
	if w <= 0.0:
		return 0.0
	var solta := (Gerador._noise(semente + 7 + lado, u / 9.0 + 70.0, 0.5) * 3.0)
	var faixa := floorf((y + solta) / FAIXA)
	var fora := (Gerador._noise(semente + 11 + lado * 3, u / 5.5 + 90.0, faixa * 7.3) - 0.5) * 3.6
	var sobe := clampf((y - FUNDO) / float(maxi(g - FUNDO, 1)), 0.0, 1.0)
	if y >= g - 1:  # a beira esfarela
		fora = maxf(fora, 0.0) * 0.5 + 0.5
	return maxf(w * (0.72 + 0.28 * sobe) + fora * minf(1.0, w / 3.0), 0.0)

func _chao(u: float) -> int:
	var perto_da_ponta := maxf(0.0, absf(u) - (metade() - PONTA))
	return FUNDO + int(perto_da_ponta * 1.6) + (1 if Gerador._noise(semente + 5, u / 4.0 + 30.0, 2.5) > 0.66 else 0)

# A trilha: começa na superfície numa ponta e chega ao fundo perto da outra.
func _comeco_da_trilha() -> float:
	return -metade() + 1.0

func trilha_em(u: float) -> int:
	var de := _comeco_da_trilha()
	var ate := metade() - PONTA - 3.0
	return maxi(FUNDO, _alto - int(clampf((u - de) / (ate - de), 0.0, 1.0) * (_alto - FUNDO)))

# O meio dela, em m pro lado: encostada na parede.
func trilha_de_lado(u: float) -> float:
	return maxf(largo(u) - 0.9, 0.0)

# As duas pontes: a do alto continua o chão lá de fora, e a do meio sai da trilha pra outra parede.
func ponte_do_alto() -> float:
	return metade() * 0.34

func ponte_do_meio() -> float:
	return -metade() * 0.12

func _na_ponte(l: Vector2, y: int, g: int) -> bool:
	var pra_fora := clampf(l.y / maxf(largo(l.x), 1.0), -1.0, 1.0)
	var arco := pra_fora * pra_fora * 4.0
	var fino := 1.5 + 0.7 * Gerador._noise(semente + 21, l.y / 2.5 + 40.0, 3.5) + absf(pra_fora) * 0.7
	if absf(l.x - ponte_do_alto()) < fino and y > g - 3 - arco:
		return true
	var pisa := trilha_em(ponte_do_meio())
	return absf(l.x - ponte_do_meio()) < fino and y < pisa and y > pisa - 3 - arco

# O que muda nesta terra, contando as salas: {blocos: célula -> Bloco, abertas: coluna -> y do chão mais fundo dela, e ali nada do mapa nasce, objetos: [{tipo, pos, giro}], enfeites: [como em Grutas], luzes: [{pos, cor, forca, alcance}], baus: [{pos, giro, tem}], verde: [como em VerdeDaRavina], bica: como em BicaDaRavina.achar}. enfeita = false: só os blocos do rasgo. terra = o Mundo ou a TerraDeIlha.
func obra(terra: Object, enfeita := true) -> Dictionary:
	var ponta := coluna(_comeco_da_trilha() - 1.0, 0.0)
	_alto = int(terra.nasceu(ponta.x, ponta.y)) + 1
	var blocos := {}
	var abertas := {}
	var alcance := ceili(metade() + 10.0)
	for z in range(meio.y - alcance, meio.y + alcance + 1):
		for x in range(meio.x - alcance, meio.x + alcance + 1):
			var l := daqui(x, z)
			if absf(l.x) > metade() + 2.0 or absf(l.y) > LARGO + 5.0:
				continue
			var g: int = terra.nasceu(x, z)
			if g > 0:
				_abrir(blocos, l, Vector3i(x, g, z))
	for p: Vector3i in blocos:  # a coluna, e até onde ela desce
		if blocos[p] == Mundo.Bloco.AR:
			abertas[Vector2i(p.x, p.z)] = mini(abertas.get(Vector2i(p.x, p.z), Mundo.TAM.y), p.y - 1)
	_forrar(blocos, abertas, terra)
	_escorrer_terra(blocos, terra)
	if not enfeita:
		return {"blocos": blocos}
	_por_minerio(blocos, terra)
	var o := {"blocos": blocos, "abertas": abertas, "objetos": _plantar(blocos, terra), "enfeites": [], "luzes": [], "baus": []}
	for s: Array in salas:
		SalasDaRavina.abrir(self, s, o)
	var bica := BicaDaRavina.achar(self, blocos, terra)
	if not bica.is_empty():
		for p: Vector3i in bica["cava"]:
			blocos[p] = Mundo.Bloco.AR
			if p != (bica["boca"] as Vector3i) - (bica["pra"] as Vector3i):
				abertas[Vector2i(p.x, p.z)] = mini(abertas.get(Vector2i(p.x, p.z), Mundo.TAM.y), p.y - 1)
		o["objetos"] = o["objetos"].filter(func(c: Dictionary) -> bool: return blocos.get((c["pos"] as Vector3i) + Vector3i.DOWN, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR and Vector2(c["pos"].x - bica["boca"].x, c["pos"].z - bica["boca"].z).length() > 1.6)
		o["bica"] = bica
	o["verde"] = VerdeDaRavina.plantar(self, blocos, abertas, terra)
	return o

func _abrir(blocos: Dictionary, l: Vector2, alto: Vector3i) -> void:
	var g := alto.y
	var lado := 1 if l.y > 0.0 else 0
	var na_trilha := l.x > _comeco_da_trilha() - 1.5 and l.x < metade() - PONTA + 1.0 and absf(l.y - trilha_de_lado(l.x)) < TRILHA
	var pisa := trilha_em(l.x) if na_trilha else 0
	# embaixo da trilha a rocha entra na parede em mísula: mais grossa do lado de dentro
	var grossa := 2 + int(clampf(l.y - trilha_de_lado(l.x) + TRILHA, 0.0, 3.0) * 1.4)
	for y in range(_chao(l.x), g + 1):
		var p := Vector3i(alto.x, y, alto.z)
		if na_trilha and y < pisa and y >= pisa - grossa:
			blocos[p] = Mundo.Bloco.PEDRA
		elif na_trilha and y >= pisa and y < pisa + CABE:  # antes da ponte: a do meio encosta nela, e não pode virar um degrau de dois
			blocos[p] = Mundo.Bloco.AR
		elif _na_ponte(l, y, g):
			if y < g - 2:  # podia ter caverna passando
				blocos[p] = Mundo.Bloco.PEDRA
		elif absf(l.y) < _parede(l.x, y, g, lado):
			blocos[p] = Mundo.Bloco.AR

# O fundo e as saliências que veem o céu têm terra e mato; o resto é pedra. Caverna que passava rente por baixo ganha chão.
func _forrar(blocos: Dictionary, abertas: Dictionary, terra: Object) -> void:
	for c: Vector2i in abertas:
		var ve_o_ceu := true
		for y in range(int(terra.nasceu(c.x, c.y)), FUNDO - 1, -1):
			var p := Vector3i(c.x, y, c.y)
			var vazio: bool = blocos.get(p, Mundo.Bloco.PEDRA) == Mundo.Bloco.AR
			if vazio and blocos.get(p + Vector3i.DOWN, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR:
				var chao := p + Vector3i.DOWN
				var n := Gerador._noise(semente + 31, p.x / 4.5, p.z / 4.5)
				if ve_o_ceu and n > (0.30 if p.y < FUNDO + 3 else 0.42) and _largo_ali(blocos, p):
					blocos[chao] = Mundo.Bloco.TERRA  # a céu aberto, é grama
				else:
					blocos[chao] = Mundo.Bloco.PEDRA
			if not vazio and y <= int(terra.nasceu(c.x, c.y)):
				ve_o_ceu = false

# O chão continua em volta desta célula? Mato num bloco só, saindo da parede, parece um cubo solto.
static func _largo_ali(blocos: Dictionary, p: Vector3i) -> bool:
	var quantos := 0
	for x in range(-1, 2):
		for z in range(-1, 2):
			var q := p + Vector3i(x, 0, z)
			quantos += 1 if blocos.get(q, Mundo.Bloco.PEDRA) == Mundo.Bloco.AR and blocos.get(q + Vector3i.DOWN, Mundo.Bloco.PEDRA) != Mundo.Bloco.AR else 0
	return quantos >= 5

# A terra de cima escorre pela parede em línguas, umas curtas e outras de até 12 m: sem isso ela é um cinza só, do alto ao chão.
func _escorrer_terra(blocos: Dictionary, terra: Object) -> void:
	for p: Vector3i in blocos.keys():
		if blocos[p] != Mundo.Bloco.AR:
			continue
		for d in LADOS:
			var q := p + d
			var falta: int = int(terra.nasceu(q.x, q.z)) - q.y
			if falta < 3 or falta > 13 or blocos.has(q):
				continue
			var l := daqui(q.x, q.z)
			var ate := 2.0 + 11.0 * smoothstep(0.52, 0.84, Gerador._noise(semente + 81, l.x / 2.7 + 60.0, 7.5 if l.y > 0.0 else 19.5)) + 1.6 * Gerador._hash(semente, q.x + 41, q.z + 43)
			if falta <= int(ate) and _solida(q, blocos, terra):
				blocos[q] = Mundo.Bloco.TERRA

func _solida(p: Vector3i, blocos: Dictionary, terra: Object) -> bool:
	if blocos.has(p):
		return blocos[p] == Mundo.Bloco.PEDRA
	return terra.linha(p.x, p.y, p.z, 1)[0] == Mundo.Bloco.PEDRA

# Grupinhos na parede, à vista de quem desce.
func _por_minerio(blocos: Dictionary, terra: Object) -> void:
	var beirada: Array[Vector3i] = []
	for p: Vector3i in blocos:
		if blocos[p] == Mundo.Bloco.AR and p.y < int(terra.nasceu(p.x, p.z)) - 3:
			for d in LADOS:
				if not blocos.has(p + d) and _solida(p + d, blocos, terra):
					beirada.append(p + d)
	beirada.sort()
	if beirada.is_empty():
		return
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(semente * 41 + 5)
	for metal: int in MINERIO:
		var como: Array = MINERIO[metal]
		for vez: int in como[0]:
			for tentativa in 60:
				var p := beirada[sorte.randi() % beirada.size()]
				if p.y < como[2] or p.y > como[3] or not _solida(p, blocos, terra) or blocos.has(p):
					continue
				var grupo: Array[Vector3i] = [p]
				for k in 24:
					if grupo.size() == int(como[1]):
						break
					var q: Vector3i = grupo[sorte.randi() % grupo.size()] + PRA_TODO_LADO[sorte.randi() % 6]
					if not grupo.has(q) and not blocos.has(q) and _solida(q, blocos, terra):
						grupo.append(q)
				for q in grupo:
					blocos[q] = metal
				break

# O que cresce e o que caiu lá dentro.
func _plantar(blocos: Dictionary, terra: Object) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for p: Vector3i in blocos:
		if blocos[p] != Mundo.Bloco.AR or blocos.get(p + Vector3i.DOWN, Mundo.Bloco.AR) == Mundo.Bloco.AR or blocos.get(p + Vector3i.UP, Mundo.Bloco.AR) != Mundo.Bloco.AR:
			continue
		if p.y > int(terra.nasceu(p.x, p.z)) - 3 or na_trilha(p):
			continue
		var dado := Gerador._hash(semente + p.y * 3, p.x + 700, p.z + 700)
		var qual := Gerador._hash(semente + p.y * 5, p.x + 900, p.z + 900)
		if blocos[p + Vector3i.DOWN] == Mundo.Bloco.TERRA:
			if dado < 0.09:
				lista.append({"tipo": Gerador._sortear(MATO, qual), "pos": p})
		elif dado < 0.035:
			lista.append({"tipo": "pedra", "pos": p})
	return lista

# Os blocos dela sem sala nenhuma. Quem procura lugar pergunta duas vezes seguidas: a segunda sai de graça.
func rasgo(terra: Object) -> Dictionary:
	if _rasgo.is_empty():
		var com := salas
		salas = []
		_rasgo = obra(terra, false)["blocos"]
		salas = com
	return _rasgo

func esquecer() -> void:
	_rasgo = {}

func _fora(p: Vector3i) -> bool:
	var l := daqui(p.x, p.z)
	return absf(l.x) > metade() + 3.0 or absf(l.y) > LARGO + 3.0

# Esta célula é da trilha, ou do lado dela?
func na_trilha(p: Vector3i) -> bool:
	var l := daqui(p.x, p.z)
	return absf(l.y - trilha_de_lado(l.x)) < TRILHA + 0.7 and absi(p.y - trilha_em(l.x)) < 3

# Do fundo dá pra voltar pra superfície a pé, por dentro dela, sem cavar nem pôr bloco? Saída por caverna não conta.
func da_pra_subir(terra: Object) -> bool:
	var blocos := rasgo(terra)
	var livre := func(p: Vector3i) -> bool:
		var id: int = blocos[p] if blocos.has(p) else terra.linha(p.x, p.y, p.z, 1)[0]
		return id == Mundo.Bloco.AR
	var c := coluna(metade() * 0.1, 0.0)
	var de := Vector3i(c.x, FUNDO, c.y)
	while not livre.call(de) and de.y < FUNDO + 4:
		de.y += 1
	var visto := {de: true}
	var fila: Array[Vector3i] = [de]
	var k := 0
	while k < fila.size() and k < 6000:
		var p := fila[k]
		k += 1
		if p.y > int(terra.nasceu(p.x, p.z)):
			return true
		for d in LADOS:
			for sobe: int in [0, 1, -1]:
				var q := p + d + Vector3i(0, sobe, 0)
				var alta := p if sobe > 0 else q
				if not visto.has(q) and not _fora(q) and livre.call(q) and livre.call(q + Vector3i.UP) and not livre.call(q + Vector3i.DOWN) and (sobe == 0 or livre.call(alta + Vector3i.UP * 2)):
					visto[q] = true
					fila.append(q)
					break
	return false

func salvar() -> Array:
	return [FORMA, meio.x - Mundo.MEIO, meio.y - Mundo.MEIO, roundi(rumo * 1000.0), longo, semente, salas]

static func ler(d: Array) -> Ravina:
	var r := Ravina.new(Vector2i(int(d[1]) + Mundo.MEIO, int(d[2]) + Mundo.MEIO), float(d[3]) / 1000.0, int(d[4]), int(d[5]))
	r.sem_escolher = d.size() <= 6
	if d.size() > 6:
		r.salas = (d[6] as Array).map(func(s: Array) -> Array: return [String(s[0]), int(s[1]), int(s[2])])
	return r
