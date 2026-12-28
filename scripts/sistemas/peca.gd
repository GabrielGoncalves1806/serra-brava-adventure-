extends Estrutura
class_name Peca
# Um pedaço da casa. A casa se repete de 4 em 4: a célula de cada peça é o canto do miolo dela (3 × 3), e a beira de 1
# em volta (o pilar, a borda da fundação) é dividida com a vizinha: fica com quem chegou primeiro e passa pra outra.

const PASSO := 4
const ABERTA := -1.75  # quanto a folha da porta gira, pra dentro
const FUNDO := 6  # até quantos blocos a fundação desce pra achar chão
# Os degraus da escada, a partir da quina e do pé: [x, y, z]. Ela sobe ao longo do z e abre o buraco no piso em cima dela.
const DEGRAUS: Array[Vector3i] = [Vector3i(1, 0, 1), Vector3i(1, 0, 2), Vector3i(1, 1, 2), Vector3i(1, 0, 3), Vector3i(1, 1, 3), Vector3i(1, 2, 3)]

var aberta := false     # a porta
var aguas: Array = []   # o telhado inteiro de que ela faz parte, contado a partir dela (ver Telhado.aguas)
var folha: MeshInstance3D  # a da porta; quem põe é o Casario

static func e_peca(id: StringName) -> bool:
	return Estrutura.ESTRUTURAS.get(String(id), {}).has("casa")

# "modulo" ocupa um quadrado inteiro; "parede" fica na divisa.
static func forma(id: StringName) -> String:
	return Estrutura.ESTRUTURAS[String(id)]["casa"]

# A célula do pilar da quina de onde se conta tudo.
static func quina_de(id: StringName, p: Vector3i, dir: int) -> Vector3i:
	if forma(id) == "modulo":
		return p - Vector3i(1, 0, 1)
	return p - (Vector3i(0, 0, 1) if dir % 2 == 1 else Vector3i(1, 0, 0))

func quina() -> Vector3i:
	return quina_de(StringName(tipo), celula, giro)

# Tudo que uma peça seguraria ali, sem olhar o que já tem. Quem fala do telhado e do chão embaixo da fundação é quem chama.
static func lugares(id: StringName, p: Vector3i, dir: int, com := [[Rect2i(0, 0, 1, 1), true]]) -> Array[Vector3i]:
	var q := quina_de(id, p, dir)
	var lista: Array[Vector3i] = []
	if id == &"telhado":
		for c in Telhado.celulas(com, Vector2i.ZERO):
			lista.append(q + c)
		return lista
	if forma(id) == "parede":
		for k in 5:
			for y in 3:
				lista.append(q + (Vector3i(0, y, k) if dir % 2 == 1 else Vector3i(k, y, 0)))
		return lista
	for x in 5:
		for z in 5:
			lista.append(q + Vector3i(x, 0, z))
	if id == &"piso_escada":
		for d in DEGRAUS:
			lista.append(q + virar(d, dir) + Vector3i(0, -3, 0))
		for z in [1, 2, 3]:
			lista.erase(q + virar(Vector3i(1, 0, z), dir))
	return lista

# Uma célula do módulo, dando `dir` quartos de volta em torno do meio dele.
static func virar(c: Vector3i, dir: int) -> Vector3i:
	for i in posmod(dir, 4):
		c = Vector3i(c.z, c.y, PASSO - c.x)
	return c

# Só dela: ninguém mais pode ocupar.
func miolo(c: Vector3i) -> bool:
	var t := Estrutura.tamanho(StringName(tipo), giro)
	return c.x >= celula.x and c.z >= celula.z and c.x < celula.x + t.x and c.z < celula.z + t.z

func celulas() -> Array[Vector3i]:
	var lista := lugares(StringName(tipo), celula, giro, aguas) if tipo != "telhado" or not aguas.is_empty() else lugares(&"telhado", celula, giro)
	if tipo == "fundacao" and _mundo != null:
		for c: Vector3i in lista.duplicate():
			for y in range(1, FUNDO + 1):
				if _mundo.solido(c + Vector3i(0, -y, 0)):
					break
				lista.append(c + Vector3i(0, -y, 0))
	return lista

func fincar(mundo: Mundo) -> void:
	_mundo = mundo
	segurar()

# Fica com o que é dela e com a beira que ninguém segura.
func segurar() -> void:
	for c in celulas():
		if not _mundo.solido(c) and (miolo(c) and _mundo.ocupados.get(c) is Peca or not _mundo.ocupados.has(c)):
			_mundo.ocupados[c] = self

# Larga sem ir embora: o telhado mudou de forma.
func largar() -> void:
	for c in celulas():
		if _mundo.ocupados.get(c) == self:
			_mundo.ocupados.erase(c)

func _visual() -> void:
	add_to_group("construcao")
	set_process(false)

func vao(c: Vector3i) -> bool:
	return tipo == "parede_porta" and c.y < celula.y + 2 and c == Vector3i(celula.x + (0 if giro % 2 == 1 else 1), c.y, celula.z + (1 if giro % 2 == 1 else 0))

func tapa(c: Vector3i) -> bool:
	return not (aberta and vao(c))

func texto_acao() -> String:
	return ("Fechar a porta" if aberta else "Abrir a porta") if tipo == "parede_porta" else ""

func interagir(_quem: Node = null) -> void:
	if tipo != "parede_porta":
		return
	for pessoa: Pessoa in Jogo.pessoas:  # não fecha em cima de ninguém
		if aberta and is_instance_valid(pessoa) and (pessoa.ocupa(_meio_do_vao()) or pessoa.ocupa(_meio_do_vao() + Vector3i.UP)):
			return
	aberta = not aberta
	set_process(true)
	Eventos.coisa_mudou.emit(self)
	Sons.tocar("colocar", position + Vector3.UP)

# Dá pra pregar uma tocha nesta célula? No vão da porta e no da janela, não.
func prende(c: Vector3i) -> bool:
	var no_meio := c - _meio_do_vao()
	return forma(StringName(tipo)) == "parede" and not vao(c) and not (tipo == "parede_janela" and no_meio.x == 0 and no_meio.z == 0 and no_meio.y in [0, 1])

func _meio_do_vao() -> Vector3i:
	return celula + (Vector3i(0, 0, 1) if giro % 2 == 1 else Vector3i(1, 0, 0))

# Só a porta, enquanto a folha anda.
func _process(dt: float) -> void:
	var vai := ABERTA if aberta else 0.0
	if folha != null:
		folha.rotation.y = move_toward(folha.rotation.y, vai, dt * 7.0)
	if folha == null or folha.rotation.y == vai:
		set_process(false)

func golpear(item: StringName, quem: Jogador = null) -> String:
	if forma(StringName(tipo)) == "modulo" and tipo != "telhado":
		for x in 3:
			for z in 3:
				var em_cima: Variant = _mundo.ocupados.get(celula + Vector3i(x, 1, z))
				if em_cima != null and not em_cima is Peca:
					return "Tem coisa em cima"
	return super(item, quem)

# A lasca e o som saem de perto de quem bate, não do meio do cômodo.
func _onde_bateu() -> Vector3:
	var j := Jogo.jogador
	if j == null or j.alvo.get("objeto") != self:
		return position + Vector3.UP
	return Vector3(j.alvo["bloco"]) + Vector3.ONE * 0.5 + Vector3(j.alvo["normal"]) * 0.4

func caixa() -> AABB:
	var t := Vector3(Estrutura.tamanho(StringName(tipo), giro)) + (Vector3(1, 0, 1) if forma(StringName(tipo)) == "modulo" else (Vector3(-0.6, 0, 1) if giro % 2 == 1 else Vector3(1, 0, -0.6)))
	if tipo == "telhado":
		t.y = 2.2
	return AABB(position - Vector3(t.x / 2, 0, t.z / 2), t)
