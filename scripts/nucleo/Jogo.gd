extends Node

var semente := 0
var tempo := 0.0  # segundos jogados; um dia tem dia_segundos (constantes.json)
var mundo: Mundo
var jogador: Jogador
var inventario: Inventario
var drops: Drops
var construcao: Construcao
var fauna: Fauna
var progressao: Progressao
var concluidos: Array = []  # ids de objetivos; quem escreve é a Progressao
var pausado := false

func _ready() -> void:
	add_to_group("persistente")

func pausar(valor: bool) -> void:
	pausado = valor
	get_tree().paused = valor
	if jogador != null:
		jogador.camera_rig.soltar_ou_prender_mouse()

func id_save() -> StringName:
	return &"jogo"

func salvar() -> Dictionary:
	return {"tempo": tempo}

func carregar(d: Dictionary) -> void:
	tempo = d.get("tempo", 0.0)

func _process(dt: float) -> void:
	if not pausado:
		tempo += dt
