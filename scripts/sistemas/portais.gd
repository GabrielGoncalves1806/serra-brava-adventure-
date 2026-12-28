extends Node
class_name Portais
# Todos os portais do mundo: quem são, que nome cada um ganha, pra onde cada um vai e se dá pra ir agora.

signal mudou  # entrou, saiu, trocou de nome ou de destino

const NOME_ATE := Mapa.NOME_ATE
const DA_ILHA := {"farol": "Portal do farol", "partida": "Ilha Partida", "grande": "Terra Grande", "canion": "Portal do cânion", "outono": "Portal do bosque"}
const DO_BIOMA := {Terreno.Bioma.MATA: "Portal da mata", Terreno.Bioma.SERRA: "Portal da serra", Terreno.Bioma.PANTANO: "Portal do pântano", Terreno.Bioma.CAMPO: "Portal do campo"}
const EM_CASA := 40.0      # m da cama
const EMBAIXO := 2.0       # m de rocha em cima: já é caverna

var lista: Array[Estrutura] = []

func montar(construcao: Construcao) -> void:
	construcao.entrou.connect(_entrou)
	construcao.saiu.connect(_saiu)

# A quest: só conta quem saiu por um portal, e não toda travessia.
func _chegou(quem: Jogador) -> void:
	if quem == Jogo.jogador:
		Eventos.fez.emit("usou:portal", 1)

static func e_portal(e: Estrutura) -> bool:
	return e != null and e.tipo == "portal"

static func de(e: Estrutura) -> Portal:
	return Jogo.fabrica.peca(e) as Portal

func _entrou(e: Estrutura) -> void:
	if e_portal(e):
		lista.append(e)
		if de(e) != null and Jogo.mundo != null:
			de(e).nome = sugerir(e)  # o do save, se houver, vem por cima
		mudou.emit()

func _saiu(e: Estrutura, _quebrada: bool) -> void:
	if e_portal(e):
		lista.erase(e)
		mudou.emit()

# Pro mapa: {nome, lugar, ligado}. Não é marcador de ninguém: não entra nos dele nem no save.
func marcas() -> Array[Dictionary]:
	var todas: Array[Dictionary] = []
	for e in lista:
		todas.append({"nome": de(e).nome, "lugar": e.position, "ligado": not e.desligada})
	return todas

# O que os mapas desenham. Cena de teste sem partida não tem portais: aí é vazio.
static func no_mapa() -> Array[Dictionary]:
	var nenhum: Array[Dictionary] = []
	return Jogo.portais.marcas() if Jogo.portais != null else nenhum

func outros(e: Estrutura) -> Array[Estrutura]:
	return lista.filter(func(o: Estrutura) -> bool: return o != e)

# O que está escrito como destino, se ainda existe.
func destino(e: Estrutura) -> Estrutura:
	var p := de(e)
	var o := Jogo.construcao.no_canto(p.destino) if p != null and p.destino != Portal.NENHUM else null
	return o if e_portal(o) and o != e else null

# Por que não dá pra ir de um pro outro agora; "" = dá. Basta um dos dois ter força.
func problema(a: Estrutura, b: Estrutura) -> String:
	if a.desligada:
		return "Este portal está desligado: suba a alavanca"
	if b.desligada:
		return "O portal de lá está desligado"
	if _forca(a, b) <= 0.0:
		return "Falta energia: leve um fio até um dos dois"
	return ""

# O mesmo, olhando também se tem onde sair. Só na hora de ir: procurar lugar custa.
func motivo(a: Estrutura, b: Estrutura) -> String:
	var nao := problema(a, b)
	return nao if nao != "" else "A saída de lá está toda tapada" if saida(b) == Vector3.INF else ""

static func _forca(a: Estrutura, b: Estrutura) -> float:
	return maxf(Jogo.fabrica.quanto(a), Jogo.fabrica.quanto(b))

# A força com que a tampa deste abre, de 0 a 1.
func passo(e: Estrutura) -> float:
	var o := destino(e)
	return _forca(e, o) if o != null and problema(e, o) == "" else 0.0

# Onde se aparece: em pé na frente dele, ou no lado que estiver livre. INF = tudo tapado.
static func saida(e: Estrutura) -> Vector3:
	var frente := Vector3i((Basis(Vector3.UP, e.giro * PI / 2.0) * Vector3.BACK).round())
	var lado := Vector3i(frente.z, 0, -frente.x)
	var meio := Vector3i(e.position.floor())
	for longe: int in [1, 2, 3]:
		for y: int in [0, 1, -1]:
			for x: int in [0, 1, -1]:
				if Sono._cabe(meio + frente * longe + lado * x + Vector3i(0, y, 0)):
					return Sono._no_meio(meio + frente * longe + lado * x + Vector3i(0, y, 0))
	for y: int in [0, 1, -1]:
		for c: Vector3i in [lado * 2, -lado * 2, -frente, lado - frente, -lado - frente, lado * 2 + frente, -lado * 2 + frente, lado * 2 - frente, -lado * 2 - frente, lado * 3, -lado * 3, -frente * 2]:
			if Sono._cabe(meio + c + Vector3i(0, y, 0)):
				return Sono._no_meio(meio + c + Vector3i(0, y, 0))
	return Vector3.INF

# Pra que lado a câmera fica, saindo dele: de costas pra ele.
static func olhar(e: Estrutura) -> float:
	return wrapf(e.giro * PI / 2.0 + PI, -PI, PI)

# Um nome pelo lugar, que nenhum outro tenha.
func sugerir(e: Estrutura) -> String:
	var p := e.position
	var ilha: String = Ilhas.em(p).get("id", "")
	var nome: String = DO_BIOMA.get(Jogo.mundo.bioma(p), "Portal da praia")
	if Jogo.mundo.fundo(p + Vector3.UP) >= EMBAIXO:
		nome = "Portal da caverna"
	elif DA_ILHA.has(ilha):
		nome = DA_ILHA[ilha]
	elif Jogo.sono != null and Jogo.sono.cama != Sono.NENHUMA and Vector3(Jogo.sono.cama).distance_to(p) < EM_CASA:
		nome = "Portal de casa"
	var usados := outros(e).map(func(o: Estrutura) -> String: return de(o).nome if de(o) != null else "")
	var k := 2
	var livre := nome
	while usados.has(livre):
		livre = "%s %d" % [nome.left(NOME_ATE - 3), k]
		k += 1
	return livre

# Quem joga pede, e isto confere e faz. "" ou o motivo.
func batizar(quem: Jogador, e: Estrutura, nome: String) -> String:
	return _pedir(quem, e, {"como": &"nome", "nome": nome.strip_edges().left(NOME_ATE).strip_edges()})

func chave(quem: Jogador, e: Estrutura, ligar: bool) -> String:
	return _pedir(quem, e, {"como": &"chave", "ligar": ligar})

func atravessar(quem: Jogador, e: Estrutura, pra: Estrutura) -> String:
	return _pedir(quem, e, {"como": &"ir", "pra": pra.celula})

func _pedir(quem: Jogador, e: Estrutura, dados: Dictionary) -> String:
	return Pedidos.aplicar({"tipo": &"portal", "quem": quem, "item": quem.mao(), "celula": e.celula}.merged(dados), _aplicar)

func _aplicar(pedido: Dictionary) -> String:
	var e := Jogo.construcao.em(pedido["celula"])
	match pedido["como"]:
		&"nome":
			de(e).nome = pedido["nome"]
		&"chave":
			Jogo.fabrica.desligar(e, not pedido["ligar"])
		&"ir":
			var o := Jogo.construcao.no_canto(pedido["pra"])
			var nao := motivo(e, o)
			if nao != "":
				return nao
			de(e).destino = o.celula
			if destino(o) == null:  # o de lá ainda não ia a lugar nenhum: fica virado pra cá
				de(o).destino = e.celula
			Jogo.travessia.chegou.connect(_chegou, CONNECT_ONE_SHOT)
			Jogo.travessia.levar(pedido["quem"], saida(o), olhar(o))
	mudou.emit()
	return ""
