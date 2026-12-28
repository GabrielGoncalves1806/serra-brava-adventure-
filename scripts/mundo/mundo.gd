extends Node
class_name Mundo

signal recarregado
signal agua_mudou(p: Vector3i)  # entrou, secou ou mudou de força; o chão não muda
signal desocupou(p: Vector3i)   # o que estava fincado ali saiu

const TAM := Vector3i(256, 64, 256)  # a ilha de casa, que vai de 0 a 255 em x e z. O mundo é maior: de DE até ATE
const AREA := TAM.x * TAM.z
const CASA := AREA * TAM.y  # os índices daqui pra cima são de fora da ilha de casa
const DE := -512            # x e z em que o mundo começa
const ATE := 768            # e o primeiro em que já acabou
const MEIO := 128  # x e z do começo
const CHUNK := 16
const LONGE := 8192         # o índice de fora conta daqui e não de DE: se o mundo crescer de novo, o save continua valendo
const NIVEL_AGUA := 32
const CAINDO := 8  # força da água que vem de cima
const FONTE := 9   # rio, mar e poço: não acaba
const LAGO := 10   # parada como a fonte, mas posta pela bomba
const DE_BOMBA := 16  # somado à força de tudo que veio dela

const ESCURO := 6.5     # metros de rocha em cima: daí pra baixo a luz do dia não chega (é o mesmo do shader)
const SOMBRA_DE_CASA := 3  # quanto de rocha o telhado vale, em metros
const SO_DO_SOL := 8    # camada do que só o sol pode fazer sombra: a da tocha não conta (ver Boneco.so_sombra)
const SEM_SOL := 4      # camada de desenho do que está lá: o sol não toca nela, tocha e fogo sim

enum Bloco { AR, GRAMA, TERRA, PEDRA, AGUA, COBRE, ESTANHO, FERRO, RUINA, NEVE, LAMA, TABUA, TIJOLO, CARVAO, TRONCO, BARRO, LISA, GELO = 18, BRASA, QUEIMADA, AREIA, TERRA_VERMELHA, AZULEJO }  # de Formas.DE em diante, os que não enchem a célula

# A ilha de casa agora, na ordem de indice(). Leitura direta é pra quem percorre muito.
var blocos := PackedByteArray()
var diferencas: Dictionary = {}  # índice -> id, só o que não é igual ao gerado
var corrente: Dictionary = {}    # índice -> força, com DE_BOMBA se for o caso; água que não está aqui é fonte
var ocupados: Dictionary = {}    # Vector3i -> ObjetoMundo (árvore, cerca, graveto...)
var biomas := PackedByteArray()  # Terreno.Bioma de cada coluna, x + z * TAM.x
var rio: Dictionary = {}         # Vector2i(x, z) -> Vector2i da correnteza, como o gerador fez
var topo := PackedByteArray()    # Terreno.topo da ilha de casa: y do bloco de cima quando ela nasceu; 0 = água
var ausente := Callable()        # (célula) -> tipo do que nasceu ali e não está montado, por estar longe, ou "". Quem sabe é o Objetos
var fora := Arredores.new()      # o resto do mundo
var mexidas: Dictionary = {}     # Vector2i da coluna -> true: nela o topo de quando nasceu já não vale
var selo := Callable()           # (célula) -> true onde ninguém quebra, põe nem molha. Quem sabe é o Masmorras
var _base := PackedByteArray()
var _base_propria := false       # já é uma cópia só deste mundo
var _abertas: Dictionary = {}    # colunas em que uma dungeon abriu o chão: Vector2i -> true
var _claras: Dictionary = {}     # colunas de ravina: Vector2i -> até onde a luz desce, mesmo com ponte ou saliência em cima

func _init() -> void:
	_base.resize(CASA)
	blocos = _base.duplicate()

func _ready() -> void:
	if is_inside_tree():
		add_to_group("persistente")

func iniciar(gerado: PackedByteArray, novo_rio := {}, novos_biomas := PackedByteArray(), novo_topo := PackedByteArray()) -> void:
	rio = novo_rio
	biomas = novos_biomas
	topo = novo_topo
	fora.limpar()
	mexidas.clear()
	_abertas.clear()
	_claras.clear()
	_base = gerado  # a do Gerador, que ele guarda pra próxima vez: ninguém escreve nela (ver assentar)
	_base_propria = false
	blocos = gerado.duplicate()
	diferencas.clear()
	corrente.clear()

# Uma ilha nova, longe da de casa.
func por_terra(t: Trecho) -> void:
	fora.por(t)
	if not t.rio.is_empty():
		rio = rio.merged(t.rio)

# Pedra que passa a valer como se a ilha tivesse nascido com ela: não vai pro save, e o que alguém já mudou ali continua por cima. célula -> Bloco
func assentar(novos: Dictionary) -> void:
	if not _base_propria:
		_base = _base.duplicate()
		_base_propria = true
	for p: Vector3i in novos:
		if not dentro(p):
			continue
		var i := indice(p)
		if i >= CASA:
			fora.assentar(i, p, novos[p])
		else:
			_base[i] = novos[p]
			if not diferencas.has(i):
				blocos[i] = novos[p]
		if novos[p] == Bloco.AR and p.y >= nasceu(p.x, p.z):
			_abertas[Vector2i(p.x, p.z)] = true
	mexidas.merge(_abertas)

# Colunas em que a ilha já chegou com o chão aberto por uma dungeon: a luz desce ali, e nada do mapa nasce em cima.
func abrir_colunas(quais: Array[Vector2i]) -> void:
	for c in quais:
		_abertas[c] = true
	mexidas.merge(_abertas)

# O mesmo, num rasgo a céu aberto: a luz entra pelos lados e chega embaixo da ponte e da saliência. Vector2i -> y do chão mais fundo
func abrir_rasgo(quais: Dictionary) -> void:
	_claras.merge(quais, true)
	for c: Vector2i in quais:
		_abertas[c] = true
	mexidas.merge(_abertas)

func no_rasgo(x: int, z: int) -> bool:
	return _claras.has(Vector2i(x, z))

# Uma dungeon abriu o chão desta coluna? O que nascia em cima dela (graveto, flor) não nasce mais.
func aberta(p: Vector3i) -> bool:
	return _abertas.has(Vector2i(p.x, p.z))

func selado(p: Vector3i) -> bool:
	return selo.is_valid() and selo.call(p)

static func dentro(p: Vector3i) -> bool:
	return p.y >= 0 and p.y < TAM.y and p.x >= DE and p.x < ATE and p.z >= DE and p.z < ATE

static func em_casa(x: int, z: int) -> bool:
	return x >= 0 and x < TAM.x and z >= 0 and z < TAM.z

# O pedaço de 16 x 16 em que a coluna fica.
static func pedaco(x: int, z: int) -> Vector2i:
	return Vector2i(floori(x / float(CHUNK)), floori(z / float(CHUNK)))

# Os que têm blocos próprios; o resto é mar.
func pedacos() -> Array:
	var lista: Array = fora.pedacos()
	for x in TAM.x / CHUNK:
		for z in TAM.z / CHUNK:
			lista.append(Vector2i(x, z))
	return lista

func tem_blocos(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < TAM.x / CHUNK and c.y >= 0 and c.y < TAM.z / CHUNK or fora.tem(c)

# Nenhuma coluna deste pedaço nasceu com terra?
func so_mar(c: Vector2i) -> bool:
	var x0 := c.x * CHUNK
	var casa := em_casa(x0, c.y * CHUNK)
	var t: Trecho = null if casa else fora.trecho(x0, c.y * CHUNK)
	if not casa and t == null:
		return true
	for z in range(c.y * CHUNK, (c.y + 1) * CHUNK):
		var i := x0 + z * TAM.x if casa else t.coluna(x0, z)
		if (topo if casa else t.topo).slice(i, i + CHUNK).count(0) < CHUNK:
			return false
	return true

# Vai no save. Na ilha de casa é o mesmo de quando o mapa era só ela.
static func indice(p: Vector3i) -> int:
	if p.x >= 0 and p.x < TAM.x and p.z >= 0 and p.z < TAM.z:
		return p.x + p.z * TAM.x + p.y * AREA
	return CASA + p.x + LONGE + (p.z + LONGE + p.y * 2 * LONGE) * 2 * LONGE

static func lugar(i: int) -> Vector3i:
	if i < CASA:
		return Vector3i(i % TAM.x, i / AREA, i / TAM.x % TAM.z)
	i -= CASA
	var linha_de_fora := i / (2 * LONGE)
	return Vector3i(i % (2 * LONGE) - LONGE, linha_de_fora / (2 * LONGE), linha_de_fora % (2 * LONGE) - LONGE)

func bloco(p: Vector3i) -> int:
	if p.x >= 0 and p.x < TAM.x and p.z >= 0 and p.z < TAM.z and p.y >= 0 and p.y < TAM.y:
		return blocos[p.x + p.z * TAM.x + p.y * AREA]
	if dentro(p):
		return fora.bloco(p)
	return Bloco.PEDRA if p.y < 0 and dentro(Vector3i(p.x, 0, p.z)) else Bloco.AR

# n blocos seguidos em x.
func linha(x: int, y: int, z: int, n: int) -> PackedByteArray:
	if x >= 0 and x + n <= TAM.x and z >= 0 and z < TAM.z:
		var i := x + z * TAM.x + y * AREA
		return blocos.slice(i, i + n)
	var saida := PackedByteArray()
	while n > 0:
		var quantos := mini(n, CHUNK - posmod(x, CHUNK))
		if em_casa(x, z):
			var i := x + z * TAM.x + y * AREA
			saida.append_array(blocos.slice(i, i + quantos))
		else:
			saida.append_array(fora.linha(x, y, z, quantos))
		x += quantos
		n -= quantos
	return saida

# Do chão ao alto, todas as linhas de um quadrado de até CHUNK + 2 colunas: x + z * lado + y * lado * lado. Quando ele cai inteiro numa terra só, que é quase sempre, copia direto dela: são mais de mil linhas por pedaço de chão.
func quadrado(x0: int, z0: int, lado: int) -> PackedByteArray:
	var saida := PackedByteArray()
	var de: PackedByteArray
	var canto := 0
	var largo := 0
	var area := 0
	if x0 >= 0 and z0 >= 0 and x0 + lado <= TAM.x and z0 + lado <= TAM.z:
		de = blocos
		canto = x0 + z0 * TAM.x
		largo = TAM.x
		area = AREA
	else:
		var t := fora.trecho_de(x0, z0, lado)
		if t == null:
			for y in TAM.y:
				for z in range(z0, z0 + lado):
					saida.append_array(linha(x0, y, z, lado))
			return saida
		de = t.blocos
		canto = t.coluna(x0, z0)
		largo = t.lado.x
		area = t.area()
	for y in TAM.y:
		var i := canto + y * area
		for z in lado:
			saida.append_array(de.slice(i, i + lado))
			i += largo
	return saida

# Quando a ilha nasceu: y do bloco de cima, 0 = água.
func nasceu(x: int, z: int) -> int:
	return topo[x + z * TAM.x] if em_casa(x, z) else fora.topo(x, z)

# Até onde a luz do dia desce nesta coluna. Parede de ruína em que ninguém mexeu não conta.
func topo_da_luz(x: int, z: int) -> int:
	if mexidas.has(Vector2i(x, z)):
		return clampi(altura_da_terra(x, z) - 1, 0, _claras.get(Vector2i(x, z), TAM.y))
	var y := nasceu(x, z)
	return y if y > 0 else NIVEL_AGUA - 1

func definir_bloco(p: Vector3i, id: int) -> void:
	if not dentro(p):
		return
	if bloco(p) == id:
		return
	var i := indice(p)
	corrente.erase(i)
	_trocar(i, p, id)
	Eventos.bloco_mudou.emit(p)

func _trocar(i: int, p: Vector3i, id: int) -> void:
	mexidas[Vector2i(p.x, p.z)] = true
	_abrir_em_volta(p)
	var mudou := true
	if i < CASA:
		blocos[i] = id
		mudou = _base[i] != id
	else:
		mudou = fora.trocar(i, p, id)
	if mudou:
		diferencas[i] = id
	else:
		diferencas.erase(i)

# Buraco na beira de um pedaço mostra a parede do vizinho: se ele era só mar, precisa de blocos pra ter parede.
func _abrir_em_volta(p: Vector3i) -> void:
	if p.x > 0 and p.x < TAM.x - 1 and p.z > 0 and p.z < TAM.z - 1:
		return  # no meio da ilha de casa, sempre tem
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var c := pedaco(p.x + d.x, p.z + d.y)
		if not tem_blocos(c):
			fora.abrir(c)

# A força da água ali: 0 = não tem, 1 (rasa) a 7, CAINDO, FONTE ou LAGO.
func agua(p: Vector3i) -> int:
	return corrente.get(indice(p), FONTE) & ~DE_BOMBA if bloco(p) == Bloco.AGUA else 0

# O lago e o que escorre dele. Não gira roda: senão a roda ligava a bomba que enche o lago que gira a roda.
func da_bomba(p: Vector3i) -> bool:
	return bloco(p) == Bloco.AGUA and corrente.get(indice(p), 0) & DE_BOMBA != 0

# Até onde ela sobe dentro da célula.
func altura_da_agua(p: Vector3i) -> float:
	if agua(p + Vector3i.UP) > 0 and agua(p) > 0:
		return 1.0
	return MalhaChunk.ALTURA_AGUA * mini(agua(p), CAINDO) / CAINDO

# Pra onde a corrente vai: do mais cheio pro mais vazio, e pra onde ela cai.
func rumo(p: Vector3i) -> Vector2:
	var daqui := agua(p)
	var soma := Vector2.ZERO
	if daqui == 0 or daqui >= FONTE:
		return soma
	for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var dela := agua(p + d)
		if dela > 0:
			soma += Vector2(d.x, d.z) * (daqui - mini(dela, CAINDO))
		elif bloco(p + d) == Bloco.AR and agua(p + d + Vector3i.DOWN) > 0:
			soma += Vector2(d.x, d.z) * CAINDO
	return soma.normalized()

# Só em célula sem bloco sólido. 0 seca.
func por_agua(p: Vector3i, forca: int, bomba := false) -> void:
	var i := indice(p)
	if forca in [0, FONTE]:
		corrente.erase(i)
	else:
		corrente[i] = forca | (DE_BOMBA if bomba else 0)
	_trocar(i, p, Bloco.AR if forca == 0 else Bloco.AGUA)
	agua_mudou.emit(p)

# O que quem hospeda diz que há nesta célula: o bloco e, se é água que corre, a força dela como em `corrente`.
func por_de_fora(i: int, id: int, forca: int) -> void:
	var p := lugar(i)
	var era := bloco(p)
	if i < 0 or not dentro(p) or id < 0 or id > 255 or era == id and corrente.get(i, 0) == forca:
		return
	if forca == 0:
		corrente.erase(i)
	else:
		corrente[i] = forca
	if era != id:
		_trocar(i, p, id)
	if era in [Bloco.AR, Bloco.AGUA] and id in [Bloco.AR, Bloco.AGUA]:
		agua_mudou.emit(p)
	else:
		Eventos.bloco_mudou.emit(p)

func solido(p: Vector3i) -> bool:
	var id := bloco(p)
	return id != Bloco.AR and id != Bloco.AGUA

func bioma(p: Vector3) -> int:
	var x := floori(p.x)
	var z := floori(p.z)
	if biomas.is_empty():
		return Terreno.Bioma.CAMPO  # mundo montado à mão, sem ilha
	return biomas[x + z * TAM.x] if em_casa(x, z) else fora.bioma(x, z)

# Quantos metros de rocha tem em cima. 0 = vê o céu. A luz entra um pouco pelos lados, como no shader.
func fundo(p: Vector3) -> float:
	var menor := INF
	for d: Vector2 in [Vector2.ZERO, Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
		menor = minf(menor, altura_da_terra(floori(p.x + d.x), floori(p.z + d.y)) - p.y)
		if menor <= 0.5:
			return 0.0
	return menor

# A camada de desenho do que fica em p.
func camada(p: Vector3) -> int:
	return SEM_SOL if fundo(p) >= ESCURO else 1

# Dá ao que se desenha em `no` a camada do lugar p. Pode chamar sempre: só trabalha quando muda de célula.
func sombrear(no: Node3D, p: Vector3) -> void:
	var celula := Vector3i(p.floor())
	if no.get_meta("celula", Vector3i.MIN) == celula:
		return
	no.set_meta("celula", celula)
	var qual := camada(p)
	if no.get_meta("camada", 1) != qual:
		no.set_meta("camada", qual)
		for g: GeometryInstance3D in no.find_children("*", "GeometryInstance3D", true, false):
			g.layers = qual

# Onde se começa e se acorda.
func comeco() -> Vector3:
	return Vector3(MEIO + 0.5, altura(MEIO, MEIO), MEIO + 0.5)

# Pra onde o rio ou a corrente dele vai aqui, num eixo só. ZERO = água parada (mar, nascente, lago), de bomba, ou não é água.
func correnteza(p: Vector3i) -> Vector3i:
	if da_bomba(p):
		return Vector3i.ZERO
	var vai := rumo(p)
	if vai != Vector2.ZERO:
		return Vector3i(int(signf(vai.x)), 0, 0) if absf(vai.x) >= absf(vai.y) else Vector3i(0, 0, int(signf(vai.y)))
	if p.y != NIVEL_AGUA or bloco(p) != Bloco.AGUA:
		return Vector3i.ZERO
	var d: Vector2i = rio.get(Vector2i(p.x, p.z), Vector2i.ZERO)
	return Vector3i(d.x, 0, d.y)

# Fora das ilhas, onde não dá pé: lá se boia, e só de barco se vai longe. Sala ou caverna que passa embaixo do mar não é mar: de p até a tona tem que ser tudo água.
func mar_aberto(p: Vector3) -> bool:
	var x := floori(p.x)
	var z := floori(p.z)
	if em_casa(x, z) or bloco(Vector3i(x, NIVEL_AGUA - 2, z)) != Bloco.AGUA or bloco(Vector3i(x, NIVEL_AGUA, z)) != Bloco.AGUA \
			or fora.bioma(x, z) != Terreno.Bioma.MAR or biomas.is_empty():
		return false
	for y in range(floori(p.y + 0.2), NIVEL_AGUA - 2):
		if bloco(Vector3i(x, y, z)) != Bloco.AGUA:
			return false
	return true

# O que o corpo não atravessa: bloco sólido, objeto sólido ou a borda do mapa.
func barra(p: Vector3i) -> bool:
	if p.x < DE or p.x >= ATE or p.z < DE or p.z >= ATE:
		return true
	return solido(p) or (ocupados.has(p) and ocupados[p].tapa(p))

# O mesmo, contando a árvore e a pedra que estão longe demais pra estar em `ocupados`.
func barra_mesmo_longe(p: Vector3i) -> bool:
	return barra(p) or segura_de_longe(p)

func segura_de_longe(p: Vector3i) -> bool:
	var tipo: String = ausente.call(p) if ausente.is_valid() else ""
	return tipo != "" and ObjetoMundo.TIPOS[tipo].has("altura")

# Tem alguma coisa nesta célula, montada ou não?
func tem_coisa(p: Vector3i) -> bool:
	return ocupados.has(p) or ausente.is_valid() and ausente.call(p) != ""

# Segura o que se apoia, tapa a câmera e para o golpe: bloco ou peça da casa.
func firme(p: Vector3i) -> bool:
	var tem: Variant = ocupados.get(p)
	return solido(p) or (tem is Peca or tem is Porta or tem is PortaDeMasmorra or tem is ColunaDeGelo) and tem.tapa(p)

# O mesmo num ponto certo: por cima do meio bloco e do lado da escada se passa.
func cheio(p: Vector3) -> bool:
	var c := Vector3i(p.floor())
	return firme(c) and (bloco(c) < Formas.DE or Formas.caixas(self, c).any(func(q: AABB) -> bool: return q.has_point(p - Vector3(c))))

# Dá pra pôr coisa em cima, ou pregar na parede?
func apoia(c: Vector3i) -> bool:
	return firme(c) and bloco(c) < Formas.DE and not (ocupados.get(c) is Porta or ocupados.get(c) is PortaDeMasmorra)

# Tem telhado, piso ou peça da casa em cima?
func coberto(p: Vector3) -> bool:
	var c := Vector3i(p.floor())
	for y in range(1, 24):
		if ocupados.get(c + Vector3i(0, y, 0)) is Peca or Formas.de_obra(bloco(c + Vector3i(0, y, 0))):
			return true
	return false

func altura(x: int, z: int) -> int:
	for y in range(TAM.y - 1, -1, -1):
		if solido(Vector3i(x, y, z)):
			return y + 1
	return 0  # só rocha abaixo do mapa

# O mesmo, sem contar o que a pessoa ergueu: casa não é caverna. Lá dentro só fica um pouco mais escuro.
func altura_da_terra(x: int, z: int) -> int:
	var alto := altura(x, z)
	var y := alto
	while y > 0:
		var id := bloco(Vector3i(x, y - 1, z))
		if id != Bloco.AR and id != Bloco.AGUA and not Formas.de_obra(id):
			break
		y -= 1
	return mini(alto, y + SOMBRA_DE_CASA)

func id_save() -> StringName:
	return &"mundo"

func salvar() -> Dictionary:
	var lista: Array[int] = []
	for i in diferencas:
		lista.append(i)
		lista.append(diferencas[i])
	var forcas: Array[int] = []
	for i in corrente:
		forcas.append(i)
		forcas.append(corrente[i])
	return {"diferencas": lista, "corrente": forcas}

func carregar(d: Dictionary) -> void:
	blocos = _base.duplicate()
	fora.desfazer()
	diferencas.clear()
	corrente.clear()
	mexidas = _abertas.duplicate()
	var lista: Array = d.get("diferencas", [])
	for k in range(0, lista.size() - 1, 2):
		var i := int(lista[k])
		var p := lugar(i)
		if i >= CASA:
			if dentro(p):
				_trocar(i, p, int(lista[k + 1]))
			continue
		mexidas[Vector2i(p.x, p.z)] = true
		_abrir_em_volta(p)
		blocos[i] = int(lista[k + 1])
		diferencas[i] = int(lista[k + 1])
	var forcas: Array = d.get("corrente", [])
	for k in range(0, forcas.size() - 1, 2):
		corrente[int(forcas[k])] = int(forcas[k + 1])
	recarregado.emit()
