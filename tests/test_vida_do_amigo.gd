extends RefCounted
# A vida, a fome e a dor do amigo são dele: não entram no meu save nem na minha tela.

var ARQUIVO := "user://save_do_amigo_%d.json" % OS.get_process_id()
var boneco: Pessoa

func _abrir() -> Principal:
	Salvar.caminho = ARQUIVO
	Jogo.semente = 777
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	Jogo.fauna.set_physics_process(false)
	boneco = Pessoa.new()
	boneco.montar(Jogo.mundo)
	p.add_child(boneco)
	Jogo.pessoas.append(boneco)
	return p

func _fechar(p: Principal) -> void:
	p.free()
	if FileAccess.file_exists(ARQUIVO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))
	Salvar.caminho = Salvar.antigo
	Jogo.semente = 0
	Jogo.tempo = 0.0

func test_o_save_guarda_a_minha_vida() -> bool:
	var p := _abrir()
	var meu := Jogo.jogador.status
	meu.vida = 80.0
	meu.fome = 40.0
	boneco.status.vida = 30.0
	boneco.status.fome = 5.0
	var certo := Salvar.salvar() == OK
	var salvo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))["sistemas"]
	certo = certo and salvo.has("status") and salvo["status"]["vida"] == 80.0 and salvo["status"]["fome"] == 40.0
	meu.vida = 11.0
	certo = certo and Salvar.carregar() and meu.vida == 80.0 and boneco.status.vida == 30.0
	if not certo:
		print("no save: ", salvo.get("status"), "; depois de carregar: eu ", meu.vida, ", amigo ", boneco.status.vida)
	_fechar(p)
	return certo

func test_a_dor_do_amigo_nao_pisca_a_minha_tela() -> bool:
	var p := _abrir()
	var vezes := [0]
	var contar := func(_dano: float) -> void: vezes[0] += 1
	Eventos.ferido.connect(contar)
	boneco.ferir(20.0)
	var certo: bool = vezes[0] == 0 and boneco.status.vida == 80.0
	Jogo.jogador.ferir(10.0)
	certo = certo and vezes[0] == 1 and Jogo.jogador.status.vida == 90.0
	Eventos.ferido.disconnect(contar)
	if not certo:
		print("ferido avisou ", vezes[0], " vez(es)")
	_fechar(p)
	return certo

func test_a_fome_do_amigo_nao_corre_na_minha_maquina() -> bool:
	var p := _abrir()
	Jogo.jogador.status.fome = 50.0
	boneco.status.fome = 50.0
	for i in 60:
		await Engine.get_main_loop().process_frame
	var certo := Jogo.jogador.status.fome < 50.0 and boneco.status.fome == 50.0
	if not certo:
		print("fome: eu ", Jogo.jogador.status.fome, ", amigo ", boneco.status.fome)
	_fechar(p)
	return certo
