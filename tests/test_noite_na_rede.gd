extends RefCounted
# A noite a dois: só passa com todos deitados, cada um na sua cama; escurece e amanhece nos dois, e de manhã as duas ilhas estão iguais.

const Dois := preload("res://tests/dois_jogos.gd")
const Outro := preload("res://tests/segundo_jogo.gd")
const Coisas := preload("res://tests/test_coisas_na_rede.gd")
const NOITE := 170.0

var t := Coisas.new()
var avisos := []

func _ouvir(texto: String) -> void:
	avisos.append(texto)

func _abrir() -> Principal:
	var p := t._abrir()
	Jogo.tempo = NOITE
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	avisos.clear()
	Eventos.aviso.connect(_ouvir)
	Jogo.jogador.set_physics_process(false)
	return p

func _fechar(p: Principal) -> void:
	Eventos.aviso.disconnect(_ouvir)
	Junto.cala_ms = 3000
	Junto.cai_ms = 30000
	t._fechar(p)
	if FileAccess.file_exists(Salvar.caminho):  # quem hospeda guarda a partida ao amanhecer
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))

func _cama(c: Vector3i) -> Estrutura:
	Jogo.construcao.colocar(&"cama", c, 0)
	return Jogo.construcao.em(c)

func test_os_dois_dormem() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var b := Vector3i(150, Jogo.mundo.altura(150, 128), 128)
	t._terreiro(b)
	var minha := _cama(b + Vector3i(-4, 0, 0))
	var dela := _cama(b + Vector3i(4, 0, 0))
	Jogo.construcao.colocar(&"canteiro", b + Vector3i(0, 0, 4), 0)
	Jogo.construcao.em(b + Vector3i(0, 0, 4)).plantar("batata", Jogo.tempo)
	Jogo.pomar.plantar(&"muda_arbusto", b + Vector3i(0, 0, -5))
	Jogo.pomar._pes[b + Vector3i(0, 0, -5)]["em"] = Jogo.tempo - 220.0  # cresce no meio da noite
	j._pular_pra(minha.position + Vector3(1.5, 0, 0))
	var dois := Dois.new()
	dois.passo_ms = 16  # a hora dos dois se compara no fim
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_dorme", {"nome": "Ana", "minha": t._texto(minha.celula), "dela": t._texto(dela.celula)})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("noite: ", certo)
		dois.fechar()
		_fechar(p)
		return false
	var a: Amigo = Junto.corpos.amigos.values()[0]
	Junto.mochilas.de(a.id).adicionar(&"pedra", 1)
	minha.interagir(j)
	certo.append(j.dormindo and not Jogo.sono.apagou() and avisos.has("Esperando os outros dormirem"))
	# ela tenta a minha cama, deita na dela, levanta e deita de novo
	certo.append(await dois.ate(func() -> bool: return a.dormindo))
	certo.append(await dois.ate(func() -> bool: return Jogo.sono.apagou()))
	certo.append(await dois.ate(func() -> bool: return Jogo.sono.fase == Sono.Fase.ACORDADO))
	certo.append(not j.dormindo and Relogio.dia() == 2 and not Relogio.e_noite())
	certo.append(await dois.ate(func() -> bool: return dois.pronto()))
	Junto.mochilas.de(a.id).adicionar(&"carvao_pedra", 1)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var dele: Dictionary = await dois.contou()
	var aqui := Outro._como_esta()
	var la: Dictionary = dele.get("como", {})
	certo.append(not la.is_empty() and aqui.keys().all(func(k: String) -> bool: return aqui[k] == la.get(k)) and Jogo.pomar.em(b + Vector3i(0, 0, -5)).tipo == "meia_arbusto")
	certo.append(dele.get("na_minha") == false and dele.get("avisos", []).has("Tem gente nesta cama. Cada um precisa da sua"))
	certo.append(dele.get("avisos", []).any(func(s: String) -> bool: return s.contains("deitou")) and not avisos.has("Tem gente nesta cama. Cada um precisa da sua"))
	certo.append(dele.get("escuro") == 1.0 and dele.get("claro") == 0.0 and dele.get("em_pe") == true and dele.get("dia") == 2.0 and dele.get("noite") == false)
	certo.append(dele.get("avisos", []).has("Amanheceu. Dia 2") and dele.get("sarou", 0.0) > 5.0)
	certo.append(absf(dele.get("tempo", 0.0) - Jogo.tempo) < 3.0)
	certo.append(dele.get("cama") == t._texto(dela.celula) and Jogo.sono.cama == minha.celula)
	if certo.has(false):
		dele.erase("como")
		print("noite: ", certo, " aqui ", avisos, " lá ", dele)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

# Ela está acordada e a conexão emudece: quem está deitado não espera por ela. E quem cai dormindo volta em pé, do lado da cama.
func test_quem_cai_nao_prende_ninguem() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var b := Vector3i(150, Jogo.mundo.altura(150, 128), 128)
	t._terreiro(b)
	var minha := _cama(b + Vector3i(-4, 0, 0))
	var dela := _cama(b + Vector3i(4, 0, 0))
	Junto.cala_ms = 1500
	Junto.cai_ms = 20000
	var dois := Dois.new()
	var certo := [dois.hospedar()]
	dois.abrir("visita_e_deita", {"nome": "Ana", "dela": t._texto(dela.celula)})
	certo.append(await dois.ate(func() -> bool: return Junto.corpos.amigos.size() == 1))
	if certo.has(false):
		print("cai: ", certo)
		dois.fechar()
		_fechar(p)
		return false
	var a: Amigo = Junto.corpos.amigos.values()[0]
	Junto.mochilas.de(a.id).adicionar(&"pedra", 1)
	certo.append(await dois.ate(func() -> bool: return a.dormindo))
	await dois.passar(0.5)
	certo.append(not Jogo.sono.apagou())  # eu estou de pé
	Jogo.visitantes.olhar_pra(a.id)
	var onde: Vector3 = Jogo.visitantes.de(Junto.gente[a.id]["numero"])["pos"]
	certo.append(Sono._cabe(Vector3i((onde + Vector3.UP * 0.05).floor())) and onde.distance_to(dela.position) < 3.0)
	Junto.mochilas.de(a.id).adicionar(&"carvao_pedra", 1)  # agora ela levanta
	certo.append(await dois.ate(func() -> bool: return not a.dormindo))
	j._pular_pra(minha.position + Vector3(1.5, 0, 0))
	minha.interagir(j)
	await dois.passar(0.3)
	certo.append(j.dormindo and not Jogo.sono.apagou())
	dois.congelar(true)
	certo.append(await dois.ate(func() -> bool: return Jogo.sono.apagou(), 10.0) and Junto.gente.size() == 2)
	dois.congelar(false)
	if certo.has(false):
		print("cai: ", certo, avisos)
	dois.fechar()
	_fechar(p)
	return not certo.has(false)

# Enquanto espera, o mesmo botão que deita levanta, e não deita de novo. E pedido que chega atrasado não recomeça a noite.
func test_levanta_no_botao() -> bool:
	var p := _abrir()
	var j := Jogo.jogador
	var b := Vector3i(150, Jogo.mundo.altura(150, 128), 128)
	t._terreiro(b)
	var minha := _cama(b)
	var outra := _cama(b + Vector3i(4, 0, 0))
	var a := Amigo.new()
	a.montar(Jogo.mundo)
	p.add_child(a)
	a.set_process(false)
	a._pular_pra(Vector3(b) + Vector3(5.5, 0, 0.5))
	Jogo.pessoas.append(a)
	Jogo.em_rede = true
	j._pular_pra(minha.position + Vector3(1.2, 0, 0))
	minha.interagir(j)
	var certo := [j.dormindo and minha.texto_acao() == "Levantar"]
	j.alvo = {"bloco": minha.celula, "normal": Vector3i.UP, "objeto": minha}
	j.camera_rig._yaw = PI / 2.0
	j.camera_rig._pitch = -0.6
	j.set_physics_process(true)
	await Engine.get_main_loop().physics_frame
	Input.action_press("interagir")
	for k in 3:
		await Engine.get_main_loop().physics_frame
	Input.action_release("interagir")
	for k in 5:
		await Engine.get_main_loop().physics_frame
	certo.append(not j.dormindo and minha.texto_acao() == "Dormir")
	certo.append(j.alvo.get("objeto") == minha)  # senão isto não provaria nada
	a.dormindo = true
	a.leito.origin = Vector3.ZERO
	minha.interagir(j)
	certo.append(Jogo.sono.fase == Sono.Fase.DEITA)
	Jogo.sono._process(Sono.DEITA_S)
	certo.append(Jogo.sono.fase == Sono.Fase.NOITE)
	outra.interagir(a)
	certo.append(Jogo.sono.fase == Sono.Fase.NOITE)
	if certo.has(false):
		print("levanta: ", certo, j.alvo)
	_fechar(p)
	return not certo.has(false)

# Clareou com alguém ainda deitado: a noite que vem não passa sozinha no meio do dia.
func test_de_dia_ninguem_dorme() -> bool:
	var p := _abrir()
	Jogo.jogador.dormindo = true
	Jogo.tempo = 250.0
	Jogo.sono._process(0.1)
	var certo := [not Jogo.sono.apagou()]
	Jogo.tempo = NOITE
	Jogo.sono._process(0.1)
	certo.append(Jogo.sono.apagou())
	if certo.has(false):
		print("de dia: ", certo)
	_fechar(p)
	return not certo.has(false)
