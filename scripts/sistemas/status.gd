extends Node
class_name Status
# Conta de vida e fome do jogador.

var local := false  # só a máquina dona deste status simula e salva
var vida := 100.0
var fome := 100.0

const COMIDA := {
	"assada": {"fome": 45, "vida": 20},
	"milho": {"fome": 30, "vida": 7},
	"batata": {"fome": 24, "vida": 5},
	"cenoura": {"fome": 18, "vida": 4},
	"fruta": {"fome": 12, "vida": 3},
	"cogumelo": {"fome": 14, "vida": 2},
	"remedio": {"fome": 0, "vida": 60},
	"carne": {"fome": 15, "vida": -8},
}

func _ready() -> void:
	if local:
		add_to_group("persistente")

func id_save() -> StringName:
	return &"status"

func salvar() -> Dictionary:
	return {"vida": vida, "fome": fome}

func carregar(d: Dictionary) -> void:
	vida = d.get("vida", 100.0)
	fome = d.get("fome", 100.0)

func _process(dt: float) -> void:
	if local:
		passar(dt)

func passar(dt: float) -> void:
	fome = clamp(fome - Dados.const_("fome_por_s") * dt, 0.0, 100.0)
	if fome == 0.0:
		vida -= Dados.const_("dano_sem_comida_s") * dt
	elif fome > 50.0:
		vida += 0.6 * dt
	vida = clamp(vida, 0.0, 100.0)

func comer(id: StringName) -> String:
	if vida > 95.0 and fome > 95.0:
		return "Tá de bucho cheio"
	var chave := String(id)
	if not COMIDA.has(chave):
		return "Isso não é comida"
	var c: Dictionary = COMIDA[chave]
	fome = clamp(fome + c["fome"], 0.0, 100.0)
	vida = clamp(vida + c["vida"], 0.0, 100.0)
	return ""
