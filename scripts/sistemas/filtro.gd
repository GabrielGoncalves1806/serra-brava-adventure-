extends Esteira
class_name Filtro
# Esteira que separa: o item escolhido segue em frente, e o resto sai pro lado.

var escolhido: StringName = &""  # &"" = passa tudo
var lado := Vector3i.ZERO        # por onde o resto sai agora; quem acha é o Transporte

func saidas() -> Array[Vector3i]:
	if escolhido == &"" or item == escolhido:
		return super()
	var a := Vector3i(-dir.z, 0, dir.x)
	return [-a, a] if lado == -a else [a, -a]

func motivo(ligado: bool) -> String:
	if not ligado:
		return "Sem energia. Traga um fio até ele"
	return "Escolha o que segue em frente" if escolhido == &"" else ""

func salvar() -> Dictionary:
	return super().merged({"escolhido": escolhido})

func carregar(d: Dictionary) -> void:
	super(d)
	escolhido = StringName(d.get("escolhido", ""))
