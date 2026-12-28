extends RefCounted
class_name Males
# O que um golpe deixa em quem leva: fogo, lentidão e veneno. Pegar de novo só recomeça o tempo. Quem passa o tempo é o Status, e vai no save dele.

# tira = de vida por segundo; ate = daqui pra baixo já não tira
const MALES := {
	&"fogo": {"dura": 4.0, "tira": 3.0, "ate": 0.0},   # só a água apaga
	&"lento": {"dura": 3.0},
	&"veneno": {"dura": 10.0, "tira": 1.0, "ate": 5.0},  # enquanto dura a vida não volta sozinha; o curativo tira
}
const LENTIDAO := [&"gelo", &"teia", &"lama"]  # de onde ela vem: cada uma sai de um jeito
const ANDA := 0.6
const ROLA := 1.5       # quanto cansa rolar

var resta := {}         # mal -> s
var veio := &""         # de onde é a lentidão de agora

# qual = um dos três, ou de onde vem a lentidão. segura: do tempo dele, o que fica na armadura; 1 = não pega
func pegar(qual: StringName, segura := 0.0) -> void:
	if segura >= 1.0:
		return
	if qual in LENTIDAO:
		veio = qual
		qual = &"lento"
	resta[qual] = MALES[qual]["dura"] * (1.0 - segura)

# O nome dele em MALES: a do gelo, a da teia e a da lama são todas lentidão.
static func geral(qual: StringName) -> StringName:
	return &"lento" if qual in LENTIDAO else qual

func tem(qual: StringName) -> bool:
	return resta.has(qual)

func algum() -> bool:
	return not resta.is_empty()

# De 1 (agora) a 0 (acabou), pro relógio da tela.
func falta(qual: StringName) -> float:
	return resta.get(qual, 0.0) / MALES[qual]["dura"]

func tirar(qual: StringName) -> void:
	resta.erase(qual)

func limpar() -> void:
	resta.clear()

# Bateu na teia até ela soltar, ou chegou perto do fogo com gelo no pé.
func soltar(de_onde: StringName) -> void:
	if veio == de_onde:
		tirar(&"lento")

func esquentar() -> void:
	soltar(&"gelo")

func anda() -> float:
	return ANDA if tem(&"lento") else 1.0

func rola() -> float:
	return ROLA if tem(&"lento") else 1.0

# Devolve quanto sobra da vida.
func passar(vida: float, dt: float) -> float:
	for qual: StringName in resta.keys():
		var dele: Dictionary = MALES[qual]
		if dele.has("tira") and vida > dele["ate"]:
			vida = maxf(dele["ate"], vida - dele["tira"] * minf(dt, resta[qual]))
		resta[qual] -= dt
		if resta[qual] <= 0.0:
			resta.erase(qual)
	return vida

func salvar() -> Dictionary:
	var d := {}
	for qual: StringName in resta:
		d[String(qual)] = resta[qual]
	if tem(&"lento"):
		d["veio"] = String(veio)
	return d

func carregar(d: Dictionary) -> void:
	limpar()
	veio = StringName(d.get("veio", ""))
	for qual: StringName in MALES:
		var s: float = d.get(String(qual), 0.0)
		if s > 0.0:
			resta[qual] = minf(s, MALES[qual]["dura"])

# A lama mole do pântano: a da beira da água.
static func na_lama(mundo: Mundo, p: Vector3) -> bool:
	var c := Vector3i((p + Vector3.DOWN * 0.05).floor())
	return mundo.bloco(c) == Mundo.Bloco.LAMA and mundo.bioma(p) == Terreno.Bioma.PANTANO \
		and Agua.LADOS.any(func(d: Vector3i) -> bool: return mundo.agua(c + d) > 0)
