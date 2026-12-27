extends Node
class_name Status
# Conta de vida, fome e calor do jogador.

var local := false  # só a máquina dona deste status simula e salva
var vida := 100.0
var fome := 100.0
var calor := 100.0  # só cai na neve; quem chama sentir() é o Frio

const ESFRIA_S := 60.0   # sem nada, de cheio a zero
const DANO_DO_FRIO := 2.0

const SARA_DORMINDO := 0.4  # de vida por segundo
const FOME_DE_QUEM_ACORDA := 8.0  # dormir não leva ninguém abaixo disto

const COMIDA := {
	"assada": {"fome": 45, "vida": 20},
	"milho": {"fome": 30, "vida": 7},
	"batata": {"fome": 24, "vida": 5},
	"cenoura": {"fome": 18, "vida": 4},
	"fruta": {"fome": 12, "vida": 3},
	"cogumelo": {"fome": 14, "vida": 2},
	"remedio": {"fome": 0, "vida": 60},
	"curativo": {"fome": 0, "vida": 30},
	"carne": {"fome": 15, "vida": -8},
	"peixe": {"fome": 10, "vida": -2},
	"peixe_assado": {"fome": 30, "vida": 14},
}

func _ready() -> void:
	if local:
		add_to_group("persistente")

func id_save() -> StringName:
	return &"status"

func salvar() -> Dictionary:
	return {"vida": vida, "fome": fome, "calor": calor}

func carregar(d: Dictionary) -> void:
	vida = d.get("vida", 100.0)
	fome = d.get("fome", 100.0)
	calor = d.get("calor", 100.0)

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

# O tempo que passou dormindo, de uma vez. A coberta esquenta, e ninguém passa fome por dormir.
func dormir(segundos: float) -> void:
	if fome > 0.0:
		vida = minf(100.0, vida + SARA_DORMINDO * segundos)
	fome = maxf(minf(fome, FOME_DE_QUEM_ACORDA), fome - Dados.const_("fome_por_s") * segundos)
	calor = 100.0

func sentir(dt: float, frio: bool, tocha: bool, fogo: bool, casaco: bool) -> void:
	if fogo:
		calor += 25.0 * dt
	elif not frio:
		calor += 12.0 * dt
	elif casaco:
		calor += 4.0 * dt
	else:
		calor -= 100.0 / ESFRIA_S * (0.5 if tocha else 1.0) * dt
		if calor <= 0.0:
			vida = maxf(0.0, vida - DANO_DO_FRIO * dt)
	calor = clampf(calor, 0.0, 100.0)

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
