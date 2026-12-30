extends Node
class_name Visitantes
# Quem já visitou esta ilha, e o que é de cada um nela: a mochila, a vida, onde estava e a cama (D308: o personagem é de cada ilha). Em Jogo.visitantes, com quem hospeda.
# Cada um se reconhece pelo número sorteado no aparelho dele. O número não sai daqui: quem o tem, tem a mochila. Sem visitante nenhum, nada disto entra na partida.

const MUITO := 100000.0  # s ou pontos: daí pra cima não é conta do jogo

var gente := {}  # número -> {nome, mochila: Inventario, pos: Vector3 ou null, olhar, selecionado, estamina, lampiao, status, sono, jornada, premios}

func _ready() -> void:
	add_to_group("persistente")
	add_to_group("so_se_tem")  # ver Salvar.retrato

# O que é desta pessoa aqui. Na primeira vez, a mochila vazia.
func de(numero: String) -> Dictionary:
	if not gente.has(numero):
		gente[numero] = {"nome": "", "mochila": Visita.mochila_nova(), "pos": null, "olhar": Vector2.ZERO, "selecionado": 0, "estamina": Jogador.FOLEGO, "lampiao": true, "status": {}, "sono": {}, "jornada": {}, "premios": {}}
	return gente[numero]

# Cumpriram uma missão com ele na ilha: o dele espera até ele pegar, mesmo que saia antes.
func premiar(numero: String, missao: String) -> void:
	var espera: Dictionary = de(numero)["premios"]
	espera[missao] = espera.get(missao, 0) + 1

# Onde ele está e pra onde olha, como se vê daqui.
func olhar_pra(id: int) -> void:
	var a: Amigo = Junto.corpos.amigos.get(id)
	if a == null or not Junto.gente.has(id):
		return
	var dele := de(Junto.gente[id]["numero"])
	dele["nome"] = Junto.gente[id]["nome"]
	dele["pos"] = Jogo.sono.de_pe(a)
	dele["olhar"] = Vector2(a.camera_rig._yaw, a.camera_rig._pitch)
	dele["selecionado"] = a.selecionado
	dele["lampiao"] = a.lampiao.aceso

# O que só o aparelho dele sabe: fome, frio, males, fôlego, cama, a missão que segue e as dicas que já leu. Vem de fora, e vai pro arquivo de quem hospeda: só passa número no tamanho certo e nome conhecido.
func anotar(numero: String, d: Dictionary) -> void:
	var dele := de(numero)
	dele["estamina"] = _numero(d.get("estamina"), Jogador.FOLEGO)
	var veio: Dictionary = d["status"] if d.get("status") is Dictionary else {}
	var status := {"vida": clampf(_numero(veio.get("vida"), 100.0), 1.0, 100.0)}
	for par: Array in [["fome", 100.0], ["calor", 100.0]]:
		status[par[0]] = clampf(_numero(veio.get(par[0]), par[1]), 0.0, 100.0)
	if veio.get("prato") is String and Pratos.e_prato(StringName(veio["prato"])):
		status["prato"] = veio["prato"]
		status["prato_por"] = _numero(veio.get("prato_por"), 0.0)
	if _numero(veio.get("espera"), 0.0) > 0.0:
		status["espera"] = _numero(veio["espera"], 0.0)
		status["espera_de"] = maxf(status["espera"], _numero(veio.get("espera_de"), 0.0))
	var males := {}
	for qual: StringName in Males.MALES:
		if veio.get("males") is Dictionary and _numero(veio["males"].get(String(qual)), 0.0) > 0.0:
			males[String(qual)] = _numero(veio["males"][String(qual)], 0.0)
	if not males.is_empty():
		if veio["males"].get("veio") is String:
			males["veio"] = String(veio["males"]["veio"]).left(16)
		status["males"] = males
	dele["status"] = status
	dele["jornada"] = Progressao.da_pessoa_conferida(d.get("jornada"))
	var cama: Variant = d["sono"].get("cama") if d.get("sono") is Dictionary else null
	dele["sono"] = {}
	if cama is Array and cama.size() == 3 and cama.all(func(x: Variant) -> bool: return (x is int or x is float) and is_finite(x) and absf(x) < 4096.0):
		dele["sono"] = {"cama": cama.map(func(x: Variant) -> int: return int(x))}

static func _numero(x: Variant, sem: float) -> float:
	return clampf(float(x), 0.0, MUITO) if (x is int or x is float) and is_finite(x) else sem

# Os sistemas dele, como estariam na partida se ele jogasse nesta máquina. É o que vai pra ele quando chega.
func sistemas_de(numero: String) -> Dictionary:
	var dele := de(numero)
	var m: Inventario = dele["mochila"]
	var p: Vector3 = dele["pos"] if dele["pos"] != null else Vector3.ZERO
	var jogador := {"pos": [p.x, p.y, p.z], "olhar": [dele["olhar"].x, dele["olhar"].y], "camera": CameraRig.Modo.TERCEIRA, "inventario": m.salvar(), "corpo": m.salvar_corpo(),
		"barra": m.salvar_barra(), "lugares": m.salvar_lugares(), "bolso": m.salvar_bolso(), "selecionado": dele["selecionado"], "estamina": dele["estamina"], "lampiao": dele["lampiao"]}
	return {"jogador": jogador, "status": dele["status"], "sono": dele["sono"]}

func id_save() -> StringName:
	return &"visitantes"

func salvar() -> Dictionary:
	if Junto.estado == Junto.Estado.HOSPEDA:
		for id: int in Junto.corpos.amigos:
			olhar_pra(id)
	var lista := gente.keys().filter(func(n: String) -> bool: return gente[n]["pos"] != null).map(func(n: String) -> Dictionary:
		return {"numero": n, "nome": gente[n]["nome"], "jornada": gente[n]["jornada"], "premios": gente[n]["premios"]}.merged(sistemas_de(n)))
	return {"lista": lista} if not lista.is_empty() else {}

func carregar(d: Dictionary) -> void:
	gente.clear()
	for v: Dictionary in d.get("lista", []):
		var j: Dictionary = v["jogador"]
		var dele := de(v["numero"])
		var m := Inventario.do_jogador()
		m.calada = true
		m.carregar(j["inventario"], j.get("barra", []))
		m.carregar_corpo(j.get("lugares", j.get("corpo")))
		m.carregar_bolso(j.get("bolso", []))
		dele.merge({"nome": v.get("nome", ""), "mochila": m, "pos": Vector3(j["pos"][0], j["pos"][1], j["pos"][2]), "olhar": Vector2(j["olhar"][0], j["olhar"][1]), "selecionado": int(j["selecionado"]),
			"estamina": j["estamina"], "lampiao": j.get("lampiao", true), "status": v.get("status", {}), "sono": v.get("sono", {}), "jornada": Progressao.da_pessoa_conferida(v.get("jornada")), "premios": Progressao.premios_conferidos(v.get("premios"))}, true)
