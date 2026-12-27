extends RefCounted
class_name Recheio
# Põe no mundo o que as salas de uma dungeon têm: as portas dos vãos e um móvel pra cada letra do desenho, como o estado diz que estão.

const TRILHO := &"trilho_da_mina"
const DE_LETRA := {"T": "braseiro", "A": "alavanca", "B": "arca", "L": "altar", "V": "vagonete", "v": "vagonete", "*": "cristais", "b": "tralha", "H": "painel", "K": "carrinho", "Y": "manivela", "P": "placa", "a": "lanterna", "g": "cogumelo", "j": "casulo", "n": "no", "s": "fio", "G": "coluna_de_gelo", "r": "ventania", "m": "alavanca_do_frio", "M": "alavanca_de_la", "e": "espelho", "l": "farol", "t": "gelo_da_chave", "q": "amarra", "u": "ovo"}

const CONTADOS := ["alavanca", "cogumelo"]
const DE_PERTO := 10.0      # m da casca, embaixo da terra

# O que falta fazer pra ela ficar inteira, na ordem: cada passo põe uma coisa, e leva poucos ms até num celular.
static func passos(vivas: SalasVivas) -> Array[Callable]:
	var d := vivas.masmorra
	var planta := d.planta
	var lista: Array[Callable] = []
	for k in planta.portas.size():
		lista.append(_por_porta.bind(vivas, k))
	for k in planta.salas.size():
		lista.append(_por_trilho.bind(vivas, k))
	if d.tema() == "mina":
		lista.append(EntradaDaMina.fincar_em.bind(vivas))
	elif d.tema() == "mata":
		for k in planta.portas.size():
			lista.append(RecheioDaMata.moldura.bind(vivas, k))
	var alavancas := {}  # sala -> quantas já pôs, de quem se conta: alavanca e cogumelo
	for p in d.pecas:
		var sala: int = p["sala"]
		var tipo: String = DE_LETRA.get(p["o_que"], "")
		if tipo == "" or tipo == "arca" and planta.salas[sala].bau < 0 and not (sala == Planta.CHEFE and vivas.estado.vitorias > 0):
			continue
		lista.append(_por_peca.bind(vivas, tipo, p["onde"], sala, alavancas.get(sala, 0) if tipo in CONTADOS else 0))
		if tipo in CONTADOS:
			alavancas[sala] = alavancas.get(sala, 0) + 1
	if d.tema() == "mata":
		if planta.caracol:
			lista.append(EntradaDaArvore.fincar_em.bind(vivas))
		lista.append(RecheioDaMata.ligar.bind(vivas))
	elif d.tema() == "gelada":
		lista.append(EntradaDaGeleira.fincar_em.bind(vivas))
		lista.append(RecheioDaGeleira.ligar.bind(vivas))
	return lista

static func _por_porta(vivas: SalasVivas, k: int) -> void:
	var vao := vivas.masmorra.planta.portas[k]
	var grade := [vao.de, vao.ate].any(func(s: int) -> bool: return vivas.tranca(s) or fecha(vivas.masmorra, s))
	if grade or vao.liga != Planta.Liga.ABERTA:
		var p := PortaDeMasmorra.new()
		p.por(vivas.masmorra, k, grade)
		fincar(vivas, p)
		vivas.portas[k] = p

static func _por_trilho(vivas: SalasVivas, k: int) -> void:
	var linha := trilho_de(vivas.masmorra, k)
	if not linha.is_empty():
		vivas.add_child(_deitar(vivas, linha, k))

static func _por_peca(vivas: SalasVivas, tipo: String, celula: Vector3i, sala: int, numero: int) -> void:
	var movel := _novo(tipo)
	if tipo == "altar":
		vivas.altar = movel
	por(vivas, tipo, celula, sala, numero, movel)

static func _novo(tipo: String) -> MovelDeMasmorra:
	match tipo:
		"altar":
			return AltarDoChefe.new()
		"carrinho":
			return Vagonete.new()
		"manivela":
			return ChaveDoTrilho.new()
		"lanterna":
			return LanternaApagada.new()
		"coluna_de_gelo":
			return ColunaDeGelo.new()
		"ventania":
			return Ventania.new()
		"espelho":
			return EspelhoDeGelo.new()
		"farol":
			return FarolDaGeleira.new()
		"gelo_da_chave":
			return GeloDaChave.new()
		"alavanca_do_frio", "alavanca_de_la":
			return LagoQueCongela.new()
		"cogumelo":
			return CogumeloDaOrdem.new()
		"casulo":
			return PonteDeCasulo.new()
		"no":
			return NoDoFio.new()
		"fio":
			return FioQueSobe.new()
		"amarra":
			return AmarraDaRainha.new()
		"ovo":
			return OvoDaRainha.new()
	return MovelDeMasmorra.new()

# Um móvel, virado pro meio da sala.
static func por(vivas: SalasVivas, tipo: String, onde: Vector3i, sala: int, numero := 0, m := MovelDeMasmorra.new()) -> MovelDeMasmorra:
	m.masmorra = vivas.masmorra
	m.sala = sala
	m.numero = numero
	var pro_meio := vivas.masmorra.miolo(sala).get_center() - Vector3(onde)
	m.virado = atan2(signf(pro_meio.x), 0.0) if absf(pro_meio.x) > absf(pro_meio.z) else atan2(0.0, signf(pro_meio.z))
	m.configurar(tipo, onde)
	fincar(vivas, m)
	vivas.moveis.append(m)
	return m

static func fincar(vivas: SalasVivas, o: ObjetoMundo) -> void:
	vivas.add_child(o)
	o.fincar(vivas._mundo)

# A sala da entrada com vagonete só deixa passar depois da placa: é a que ensina.
static func fecha(d: Masmorra, sala: int) -> bool:
	return sala == Planta.ENTRADA and d.pecas.any(func(p: Dictionary) -> bool: return p["sala"] == sala and p["o_que"] == "P")

static func onde(d: Masmorra, letra: String, sala: int) -> Vector3i:
	return d.pecas[d.pecas.find_custom(func(p: Dictionary) -> bool: return p["sala"] == sala and p["o_que"] == letra)]["onde"]

# As células com trilho desta sala: célula do mundo -> letra.
static func trilho_de(d: Masmorra, sala: int) -> Dictionary:
	var linha := {}
	for p in d.pecas:
		if p["sala"] == sala and p["o_que"] in Trilhos.LETRAS:
			linha[p["onde"]] = p["o_que"]
	return linha

static func _deitar(vivas: SalasVivas, linha: Dictionary, sala: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var canto := Vector3i(vivas.masmorra.miolo(sala).position)
	m.mesh = Trilhos.malha(linha, canto)
	m.position = Vector3(canto)
	m.add_to_group(TRILHO)
	vivas._mundo.sombrear(m, Vector3(canto) + Vector3.ONE)
	return m

# De dentro sempre se vê, e aí nem pergunta. De fora, só quem está embaixo da terra ali do lado, ou quem já venceu e pode ter aberto a parede.
static func da_pra_ver(vivas: SalasVivas, gente: Array) -> bool:
	var em_volta := vivas.masmorra.caixa.grow(DE_PERTO)
	return gente.any(func(p: Pessoa) -> bool: return em_volta.has_point(p.corpo.position) and (vivas.estado.vitorias > 0 or vivas._mundo.fundo(p.corpo.position + Vector3.UP) > 0.0))

# Sem ninguém por perto, só a boca se desenha: a torre, o que está no chão de fora e a sala da entrada. O resto custava 60 desenhos por quadro a quem nem desceu.
static func desenhar(vivas: SalasVivas, tudo: bool) -> void:
	var boca := vivas.masmorra.miolo(Planta.ENTRADA).grow(2.0)
	var fora := vivas.masmorra.porta_de_fora().y - 3
	for no in vivas.get_children():
		if no is Node3D:
			(no as Node3D).visible = tudo or no.position.y > fora or boca.has_point(no.position)
