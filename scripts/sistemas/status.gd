extends Node
class_name Status
# Conta de vida, fome e calor do jogador.

var local := false  # só a máquina dona deste status simula e salva
var vida := 100.0
var fome := 100.0
var calor := 100.0  # só cai na neve; quem chama sentir() é o Frio
var prato := &""       # o último que ele comeu, enquanto faz efeito (Pratos)
var prato_por := 0.0   # s que ainda dura
var espera := 0.0      # s até poder usar remédio ou curativo de novo
var espera_de := 0.0   # de quanto era, pra tela saber quanto já passou
var males := Males.new()  # fogo, lentidão e veneno

const ESFRIA_S := 60.0   # sem nada, de cheio a zero
const DANO_DO_FRIO := 2.0

const FOME_CHEIA := 80.0     # daqui pra cima a vida volta sozinha; a barra de fome marca este ponto
const SARA_DE_BARRIGA_CHEIA := 0.6  # de vida por segundo
const SARA_DORMINDO := 0.4  # de vida por segundo
const FOME_DE_QUEM_ACORDA := 8.0  # dormir não leva ninguém abaixo disto

# Comer enche a fome. Curar na hora é só do remédio e do curativo; o que está cru faz mal.
# `espera`: quanto se leva pra poder se curar de novo, com qualquer um dos dois. `tira`: o mal (Males) que sai na hora.
const COMIDA := {
	"assada": {"fome": 45},
	"milho": {"fome": 30},
	"batata": {"fome": 24},
	"cenoura": {"fome": 18},
	"fruta": {"fome": 12},
	"cogumelo": {"fome": 14},
	"remedio": {"fome": 0, "vida": 60, "espera": 20.0},
	"curativo": {"fome": 0, "vida": 30, "espera": 10.0, "tira": &"veneno"},
	"carne": {"fome": 15, "vida": -8},
	"peixe": {"fome": 10, "vida": -2},
	"peixe_assado": {"fome": 30},
	"figo_cacto": {"fome": 14},
	"espeto_cogumelo": {"fome": 50},
	"ensopado": {"fome": 75},
	"moqueca": {"fome": 70},
	"torta_fruta": {"fome": 85},
	"figo_em_calda": {"fome": 60},
}

func _ready() -> void:
	if local:
		add_to_group("persistente")

func id_save() -> StringName:
	return &"status"

func salvar() -> Dictionary:
	var d := {"vida": vida, "fome": fome, "calor": calor}
	if prato != &"":
		d["prato"] = String(prato)
		d["prato_por"] = prato_por
	if espera > 0.0:
		d["espera"] = espera
		d["espera_de"] = espera_de
	if males.algum():
		d["males"] = males.salvar()
	return d

func carregar(d: Dictionary) -> void:
	vida = d.get("vida", 100.0)
	fome = d.get("fome", 100.0)
	calor = d.get("calor", 100.0)
	prato = StringName(d.get("prato", ""))
	prato_por = d.get("prato_por", 0.0)
	espera = d.get("espera", 0.0)
	espera_de = d.get("espera_de", 0.0)
	males.carregar(d.get("males", {}))
	if not Pratos.e_prato(prato):
		prato = &""

func _process(dt: float) -> void:
	if local:
		passar(dt)

func passar(dt: float) -> void:
	fome = clamp(fome - Dados.const_("fome_por_s") * da("fome") * dt, 0.0, 100.0)
	var sara := 0.0 if males.tem(&"veneno") else 1.0  # envenenada, a vida não volta sozinha
	vida = males.passar(vida, dt) + da("sara", 0.0) * sara * dt
	_gastar_prato(dt)
	espera = maxf(0.0, espera - dt)
	if fome == 0.0:
		vida -= Dados.const_("dano_sem_comida_s") * dt
	elif fome >= FOME_CHEIA:
		vida += SARA_DE_BARRIGA_CHEIA * sara * dt
	vida = clamp(vida, 0.0, 100.0)

# O que o prato faz agora: por quanto se multiplica, ou `sem` se não é ele.
func da(efeito: String, sem := 1.0) -> float:
	return Pratos.PRATOS[String(prato)]["quanto"] if prato != &"" and Pratos.PRATOS[String(prato)]["efeito"] == efeito else sem

func _gastar_prato(s: float) -> void:
	prato_por = maxf(0.0, prato_por - s)
	if prato_por <= 0.0:
		prato = &""

# O tempo que passou dormindo, de uma vez. A coberta esquenta, e ninguém passa fome por dormir.
func dormir(segundos: float) -> void:
	if fome > 0.0:
		vida = minf(100.0, vida + SARA_DORMINDO * segundos)
	fome = maxf(minf(fome, FOME_DE_QUEM_ACORDA), fome - Dados.const_("fome_por_s") * segundos)
	calor = 100.0
	espera = 0.0
	males.limpar()
	_gastar_prato(segundos)

# Quanto ainda falta pra usar este, de 0 a 1; 0 = pode, ou ele não tem espera.
func falta_da(id: StringName) -> float:
	return espera / espera_de if espera > 0.0 and COMIDA.get(String(id), {}).has("espera") else 0.0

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

# Só leva à boca o que faz alguma coisa agora: matar fome, curar ou dar o efeito do prato.
func comer(id: StringName) -> String:
	var problema := pode_comer(id)
	if problema == "":
		engolir(id)
	return problema

# "" = dá. Ou por que não.
func pode_comer(id: StringName) -> String:
	var chave := String(id)
	if not COMIDA.has(chave):
		return "Isso não é comida"
	var c: Dictionary = COMIDA[chave]
	var cura: int = c.get("vida", 0)
	var enche: bool = c["fome"] > 0 and fome <= 95.0
	var limpa: bool = c.has("tira") and males.tem(c["tira"])
	var sara: bool = cura > 0 and vida <= 95.0 or limpa
	var pelo_efeito := Pratos.e_prato(id) and (id != prato or prato_por < Pratos.dura(id) / 2.0)
	if not enche and not sara and not pelo_efeito:
		if c["fome"] == 0:
			return "Tá com a vida inteira"
		return "Tá de bucho cheio" + (". A vida volta sozinha" if vida <= 95.0 else "")
	if c.has("espera") and espera > 0.0:
		return "Espere %d s pra se curar de novo" % ceili(espera)
	return ""

func engolir(id: StringName) -> void:
	var c: Dictionary = COMIDA[String(id)]
	if c.has("espera"):
		espera = c["espera"]
		espera_de = espera
	fome = clamp(fome + c["fome"], 0.0, 100.0)
	vida = clamp(vida + c.get("vida", 0), 0.0, 100.0)
	if c.has("tira") and males.tem(c["tira"]):
		males.tirar(c["tira"])
	if Pratos.e_prato(id):
		prato = id
		prato_por = Pratos.dura(id)
