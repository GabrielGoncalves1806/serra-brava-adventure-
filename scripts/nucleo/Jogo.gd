extends Node

var semente := 0
var tempo := 0.0  # segundos jogados; um dia tem dia_segundos (constantes.json)
var mundo: Mundo
var jogador: Jogador
var inventario: Inventario
var drops: Drops
var pausado := false

func _ready() -> void:
	add_to_group("persistente")

func id_save() -> StringName:
	return &"jogo"

func salvar() -> Dictionary:
	return {"tempo": tempo}

func carregar(d: Dictionary) -> void:
	tempo = d.get("tempo", 0.0)

func _process(dt: float) -> void:
	if not pausado:
		tempo += dt
