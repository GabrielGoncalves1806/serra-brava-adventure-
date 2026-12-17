extends Node

func test_visao_mundo_monta_malha() -> bool:
	var script := load("res://scripts/mundo/visao_mundo.gd")
	var vm: Node3D = script.new()
	var pai := Node.new()
	pai.add_child(vm)
	vm.montar()
	var filhos: Array = vm.get_children()
	for f in filhos:
		if f.get_class() == "MeshInstance3D":
			return true
	return false
