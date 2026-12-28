extends Node

var semente := 0
var tempo := 0.0  # segundos jogados; um dia tem dia_segundos (constantes.json)
var mundo: Mundo
var jogador: Jogador
var pessoas: Array[Pessoa] = []
var inventario: Inventario
var drops: Drops
var construcao: Construcao
var fabrica: Fabrica
var fauna: Fauna
var bichinhos: Bichinhos
var flechas: Flechas
var progressao: Progressao
var descobertas: Descobertas
var mapa: Mapa
var pomar: Pomar
var covil: Covil
var redutos: Redutos
var tocas: Tocas
var masmorras: Masmorras
var ravinas: Ravinas
var barcos: Barcos
var caidos: Caidos
var arquipelago: Arquipelago
var sono: Sono
var travessia: Travessia
var portais: Portais
var concluidos: Array = []  # ids de objetivos; quem escreve é a Progressao
var visitantes: Visitantes
var objetos: Objetos
var receitas: Dictionary = {}  # as que a pessoa já conhece: id -> true; quem escreve é a Descobertas
var pausado := false  # um menu está aberto
var em_rede := false   # tem mais alguém na ilha: menu aberto não para o mundo
var mando := true      # o mundo é decidido nesta máquina: sozinho e hospedando. Visitando, ela só mostra

# As pessoas que a ilha já sente. O amigo está em `pessoas`, mas até a tarefa de cada um os bichos (R15a), o mapa (R16c) e as salas das dungeons (R22a) passam sem ele.
func sem_amigos() -> Array[Pessoa]:
	return pessoas.filter(func(p: Variant) -> bool: return not p is Amigo) if em_rede else pessoas

# A fauna mede distância no chão, sem considerar a altura.
func mais_perto(p: Vector3) -> Pessoa:
	var melhor: Pessoa = null
	var distancia := INF
	# Partidas e testes que montam só o jogador local ainda têm uma pessoa.
	if is_instance_valid(jogador) and not jogador.is_queued_for_deletion() and jogador.corpo != null:
		var falta := jogador.corpo.position - p
		distancia = Vector2(falta.x, falta.z).length_squared()
		melhor = jogador
	for pessoa: Pessoa in sem_amigos():
		if not is_instance_valid(pessoa) or pessoa.is_queued_for_deletion() or pessoa.corpo == null:
			continue
		var falta := pessoa.corpo.position - p
		var d := Vector2(falta.x, falta.z).length_squared()
		if d < distancia:
			distancia = d
			melhor = pessoa
	return melhor

func _ready() -> void:
	add_to_group("persistente")

func pausar(valor: bool) -> void:
	pausado = valor
	get_tree().paused = valor and not em_rede
	if jogador != null and jogador.camera_rig != null:
		jogador.camera_rig.soltar_ou_prender_mouse()

func id_save() -> StringName:
	return &"jogo"

func salvar() -> Dictionary:
	return {"tempo": tempo}

func carregar(d: Dictionary) -> void:
	tempo = d.get("tempo", 0.0)

func _process(dt: float) -> void:
	if not pausado or em_rede:
		tempo += dt
