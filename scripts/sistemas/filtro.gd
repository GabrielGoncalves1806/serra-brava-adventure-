extends Esteira
class_name Filtro
# Esteira que separa: o item escolhido segue em frente, e o resto sai pro lado.

var escolhido: StringName = &""  # &"" = passa tudo

func saidas() -> Array[Vector3i]:
	if escolhido == &"" or item == escolhido:
		return super()
	return [Vector3i(-dir.z, 0, dir.x), Vector3i(dir.z, 0, -dir.x)]

func salvar() -> Dictionary:
	return super().merged({"escolhido": escolhido})

func carregar(d: Dictionary) -> void:
	super(d)
	escolhido = StringName(d.get("escolhido", ""))
