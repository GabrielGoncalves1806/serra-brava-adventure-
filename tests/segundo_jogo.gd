extends Node
# O outro lado de tests/dois_jogos.gd: faz um roteiro, escreve o que viu e sai.

var ordem := {}
var viu := {"entrou": [], "saiu": [], "acabou": "", "conectou": false, "calou": []}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		ordem[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	for chave: String in ["chama_ms", "cala_ms", "cai_ms"]:
		if ordem.has(chave):
			Junto.set(chave, int(ordem[chave]))
	if ordem.has("versao"):
		Salvar.do_jogo = ordem["versao"]
	Opcoes.mudar("nome_junto", ordem.get("nome", "Amigo"))
	Junto.entrou.connect(func(id: int) -> void: viu["entrou"].append(Junto.gente[id]["nome"]))
	Junto.saiu.connect(func(_id: int, motivo: String) -> void: viu["saiu"].append(motivo))
	Junto.calou.connect(func(_id: int, sim: bool) -> void: viu["calou"].append(sim))
	Junto.conectou.connect(func() -> void: viu["conectou"] = true)
	Junto.acabou.connect(func(motivo: String) -> void: viu["acabou"] = motivo)
	await call(ordem["roteiro"])
	_contar()
	get_tree().quit()

# Escreve ao lado e troca: quem espera nunca lê pela metade.
func _contar() -> void:
	var f := FileAccess.open(ordem["saida"] + ".tmp", FileAccess.WRITE)
	f.store_string(JSON.stringify(viu))
	f.close()
	DirAccess.rename_absolute(ordem["saida"] + ".tmp", ordem["saida"])

func ate(serve: Callable, segundos := 15.0) -> bool:
	var limite := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < limite and not serve.call():
		await get_tree().process_frame
	return serve.call()

func _fica() -> float:
	return float(ordem.get("fica", "1"))

# ---- roteiros

# Entra, fica um pouco e sai pela porta.
func visita() -> void:
	Junto.entrar("127.0.0.1", int(ordem["porta"]))
	if await ate(func() -> bool: return viu["conectou"] or viu["acabou"] != ""):
		await ate(func() -> bool: return viu["acabou"] != "", _fica())
	Junto.sair()

# Tiraram ele, e ele tenta de novo.
func visita_duas_vezes() -> void:
	await visita()
	viu["primeira"] = viu["acabou"]
	viu["conectou"] = false
	viu["acabou"] = ""
	await visita()
	viu["entrou_de_novo"] = viu["conectou"]
	viu["conectou"] = true

# Abre a ilha e espera; quem manda parar é quem chamou, matando.
func hospeda() -> void:
	Junto.hospedar(int(ordem["porta"]))
	await get_tree().create_timer(_fica()).timeout
	Junto.sair()
