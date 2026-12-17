extends Node3D

var mundo
var chunk_inst: MeshInstance3D

func _ready() -> void:
	montar()

func montar() -> void:
	var mundo_script := load("res://scripts/mundo/mundo.gd")
	mundo = mundo_script.new()
	var blocos := Gerador.gerar(12345)
	# Popular o mundo com os blocos gerados do chunk (0,0,0)
	for x in range(16):
		for z in range(16):
			for y in range(64):
				var id := blocos[x + z * 128 + y * 128 * 128]
				if id != 0:
					mundo.definir_bloco(Vector3i(x, y, z), id)
	var mesh := MalhaChunk.construir(mundo, Vector3i(0, 0, 0))
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	chunk_inst = mi
