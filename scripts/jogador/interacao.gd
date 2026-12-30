extends RefCounted
class_name Interacao

const ALCANCE := 3.0
const ATRASO_LARGADO := 2.0

var jogador: Jogador
var _mordendo := 0           # visitando: o número do pedido de comer que está no ar
var _mordida: StringName = &""

func _init(dono: Jogador) -> void:
	jogador = dono

# O interagível sob a mira e perto, ou null.
func alvo(quem: Jogador = null) -> Node:
	var autor := quem if quem != null else jogador
	var caido: Caido = Jogo.caidos.perto(autor) if Jogo.caidos != null else null
	if autor.barco != null:  # longe da terra a tela fica limpa
		if caido != null and caido.serve_a(autor):
			return caido
		return autor.barco if autor.barco.da_pra_descer else null
	if autor.mao() == Moinho.PA:
		var moinho := Moinho.na_mira(autor)
		if moinho != null:
			return moinho
	var no: Node3D = autor.alvo.get("objeto")
	var serve: bool = no != null and no.is_in_group("interagivel") and no.texto_acao() != "" and no.position.distance_to(autor.corpo.position) < ALCANCE + no.pra_encostar()
	var barco: Barco = Jogo.barcos.perto(autor) if Jogo.barcos != null and autor.alvo.get("bicho") == null else null
	if barco != null and (not serve or Barcos.na_frente(barco, autor.raio, no.position)):
		if caido == null or Barcos.na_frente(barco, autor.raio, caido.position) or not caido.serve_a(autor):
			return barco
		return caido
	if caido != null and (not serve or caido.na_frente(autor.raio, no.position)):
		return caido
	if serve:
		return no
	var falso := autor.alvo.get("bicho") as Mimico   # a mão acha que é baú
	if falso != null and falso.disfarcado() and falso.corpo.position.distance_to(autor.corpo.position) < ALCANCE:
		return falso.isca
	return Jogo.bichinhos.perto(autor) if Jogo.bichinhos != null else null  # por último: nunca na frente de porta nem de baú

func interagir(quem: Jogador = null) -> void:
	var autor := quem if quem != null else jogador
	var no := alvo(autor)
	if no == null and autor.barco != null:  # ele diz por que não dá pra descer
		no = autor.barco
	if no is TorreDoMoinho:  # o eixo pode estar longe da mira do braço
		no.interagir(autor)
	elif no is Barco or no is Caido or no is Bichinhos.NaMao or no is Mimico.Isca:  # não estão presos numa célula: a mira não acha
		Pedidos.aplicar({"tipo": &"interagir", "alvo": {"objeto": no}, "item": autor.mao(), "quem": autor}, _aplicar_pedido)
	elif not Jogo.mando and no is Estrutura and (no as Estrutura).so_abre_tela():  # a tela é deste aparelho
		no.interagir(autor)
	else:
		var problema := _pedir(&"interagir", autor)
		if not Jogo.mando and problema != "":
			Eventos.aviso.emit(problema)

# A pá que está na mão, no moinho em que se mira. "" = prendeu.
func prender(autor: Jogador) -> String:
	var torre := Moinho.na_mira(autor) as TorreDoMoinho
	return torre.prender(autor) if torre != null else "Mire no eixo de um moinho pra prender a pá"

func largar() -> void:
	_pedir(&"largar", jogador)

func arar() -> String:
	return _pedir(&"arar", jogador)

func semear() -> String:
	return _pedir(&"semear", jogador)

# O que está na mão se planta ou se espalha no que está na mira? Semente e adubo no canteiro; adubo também no que alguém plantou.
func da_pra_semear() -> bool:
	var item := Dados.item(jogador.mao())
	var no: Variant = jogador.alvo.get("objeto")
	if no is Estrutura:
		return no.tipo == "canteiro" and (item.has("seed") or item.has("aduba"))
	return item.has("aduba") and _plantada(no)

static func _plantada(no: Variant) -> bool:
	return no is ObjetoMundo and Jogo.pomar != null and Jogo.pomar.em(no.celula) == no

# Da mochila pra dentro da máquina, e de volta. "" ou o motivo.
# no_mouse = sai da pilha presa no mouse, ou vai pra ela. onde = o lugar da fornalha (Maquina.lugar); &"" = ela escolhe.
func guardar(e: Estrutura, que: StringName, n: int, no_mouse := false, onde: StringName = &"") -> String:
	return Pedidos.aplicar({"tipo": &"guardar", "quem": jogador, "item": jogador.mao(), "celula": e.celula, "que": que, "n": n, "no_mouse": no_mouse, "onde": onde}, _passar)

func retirar(e: Estrutura, que: StringName, n: int, no_mouse := false, onde: StringName = &"") -> String:
	return Pedidos.aplicar({"tipo": &"retirar", "quem": jogador, "item": jogador.mao(), "celula": e.celula, "que": que, "n": n, "no_mouse": no_mouse, "onde": onde}, _passar)

# O item que segue em frente no filtro; &"" = todos. Não gasta nada.
func escolher(e: Estrutura, que: StringName) -> String:
	return Pedidos.aplicar({"tipo": &"escolher", "quem": jogador, "item": jogador.mao(), "celula": e.celula, "que": que}, func(p: Dictionary) -> String:
		(Jogo.fabrica.peca(Jogo.construcao.em(p["celula"])) as Filtro).escolhido = p["que"]
		return "")

# A chave de um grupo no quadro de força: todas daquele tipo que estão na rede dele. "" ou o motivo.
func desligar(quadro: Estrutura, tipo: String, sim: bool) -> String:
	return Pedidos.aplicar({"tipo": &"desligar", "quem": jogador, "item": jogador.mao(), "celula": quadro.celula, "que": tipo, "sim": sim}, func(p: Dictionary) -> String:
		var rede := Jogo.fabrica.energia.rede(Jogo.construcao.em(p["celula"]))
		for e: Estrutura in (rede.dentro if rede != null else []):
			if e.tipo == p["que"]:
				Jogo.fabrica.desligar(e, p["sim"])
		return "")

# Gasta um kit elétrico da mochila e deixa a fornalha elétrica pra sempre.
func melhorar(e: Estrutura) -> String:
	return Pedidos.aplicar({"tipo": &"melhorar", "quem": jogador, "item": jogador.mao(), "celula": e.celula}, _eletrificar)

func _eletrificar(pedido: Dictionary) -> String:
	var e := Jogo.construcao.em(pedido["celula"])
	var mochila: Inventario = pedido["quem"].inventario
	if e.tipo != "fornalha":
		return "Só a fornalha a lenha usa o kit"
	if not mochila.remover(Estrutura.KIT, 1):
		return "Falta o kit elétrico. Ele se faz na oficina mecânica"
	var lenha := Jogo.fabrica.eletrificar(e)
	for id: StringName in lenha:
		var sobra := mochila.adicionar(id, lenha[id])
		if sobra > 0:
			Jogo.drops.soltar(id, sobra, e.position + Vector3.UP)
	Sons.tocar("fabricar", e.position)
	return ""

# Clique num slot do baú. como: "clique", "direito", "pra_mochila" ou "pro_bau" (aí o slot é da mochila).
func mexer_no_bau(e: Estrutura, slot: int, como: StringName) -> String:
	return Pedidos.aplicar({"tipo": &"bau", "quem": jogador, "item": jogador.mao(), "celula": e.celula, "slot": slot, "como": como}, _passar)

func organizar_bau(e: Estrutura) -> String:
	return Pedidos.aplicar({"tipo": &"organizar", "quem": jogador, "item": jogador.mao(), "celula": e.celula}, func(p: Dictionary) -> String:
		(Jogo.fabrica.peca(Jogo.construcao.em(p["celula"])) as Bau).slots.organizar()
		return "")

# O que os baús de perto já têm, de volta pra eles. Devolve sempre uma frase.
func guardar_perto() -> String:
	return Pedidos.aplicar({"tipo": &"guardar_perto", "quem": jogador, "item": jogador.mao()}, Despensa.guardar)

# Abriu o baú: se era do mundo, daqui em diante a oficina pode usar o que tem nele.
func abrir_bau(e: Estrutura) -> void:
	Pedidos.aplicar({"tipo": &"abrir", "quem": jogador, "item": jogador.mao(), "celula": e.celula}, func(_p: Dictionary) -> String:
		(Jogo.fabrica.peca(e) as Bau).aberto = true
		return "")

# Fabrica com o que está na mochila e nos baús perto. "" = feito.
func fabricar(receita: Dictionary) -> String:
	return Pedidos.aplicar({"tipo": &"fabricar", "quem": jogador, "item": jogador.mao(), "receita": receita["id"]}, Despensa.fabricar)

# Mexer na própria mochila. como: "clique" e "direito" (num slot), "fileira" (o Shift + clique), "mover" (o de `slot` com o de `pra`),
# "devolver" (o do mouse volta pra ela, e o que não coube cai no pé) e "guardar_o_preso" (o mesmo, e o que não coube segue no mouse). "" ou o motivo.
func arrumar(como: StringName, slot := 0, pra := 0) -> String:
	if como in [&"devolver", &"guardar_o_preso"] and jogador.inventario.preso == null and not Armadura.tem_inteira(jogador.inventario):
		return ""
	return Pedidos.aplicar({"tipo": &"arrumar", "quem": jogador, "item": jogador.mao(), "como": como, "slot": slot, "pra": pra}, _arrumar)

func _arrumar(pedido: Dictionary) -> String:
	var quem: Jogador = pedido["quem"]
	var mochila := quem.inventario
	match pedido["como"]:
		&"clique", &"direito":
			return mochila.clicar(pedido["slot"], pedido["como"] == &"direito")
		&"fileira":
			return mochila.trocar_de_fileira(pedido["slot"])
		&"mover":
			return mochila.levar(pedido["slot"], mochila, pedido["pra"], Inventario.PILHA)
	var sobra := mochila.devolver_preso()
	if sobra.is_empty():
		return ""
	if pedido["como"] == &"guardar_o_preso":
		mochila.preso = sobra
		mochila.avisar()
	elif Jogo.mando:  # visitando, quem põe no chão é quem hospeda
		Jogo.drops.soltar(sobra["id"], sobra["n"], quem.corpo.position + Vector3.UP, ATRASO_LARGADO)
	return ""

# Come o que está na mão. "" ou o motivo. A fome é de quem come: visitando, ela só muda quando quem hospeda disser que tirou a comida da mochila.
func comer() -> String:
	var id := jogador.mao()
	var pode := jogador.status.pode_comer(id)
	if pode != "" or _mordendo > 0:  # ainda mastigando a de antes
		return pode
	var problema := Pedidos.aplicar({"tipo": &"comer", "quem": jogador, "item": id}, _comer)
	if problema == "" and not Jogo.mando:
		_mordendo = Junto.pedidos.ultimo
		_mordida = id
		if not Junto.pedidos.respondeu.is_connected(_mordeu):
			Junto.pedidos.respondeu.connect(_mordeu)
	return problema

func _mordeu(n: int, motivo: String) -> void:
	if n != _mordendo:
		return
	_mordendo = 0
	if motivo == "":
		_engolir(_mordida)

func _comer(pedido: Dictionary) -> String:
	var quem: Jogador = pedido["quem"]
	if quem == jogador and not quem is Amigo:
		_engolir(pedido["item"])
	quem.tirar_da_mao()
	return ""

# O prêmio de uma missão, ou de todas ("").
func resgatar(missao: String) -> String:
	return Pedidos.aplicar({"tipo": &"resgatar", "quem": jogador, "item": jogador.mao(), "que": missao}, _resgatar)

func _resgatar(pedido: Dictionary) -> String:
	return Jogo.progressao.resgatar(pedido["quem"], pedido["que"])

func _engolir(id: StringName) -> void:
	jogador.status.engolir(id)
	if Pratos.e_prato(id):
		Eventos.aviso.emit(Pratos.frase(id))
		Eventos.fez.emit("comeu_prato", 1)
	jogador.de_perto.comer()
	Sons.tocar("comer")

# No dedo: `n` do item `que` (0 = tudo) de um lugar pra outro, de uma vez. Os lugares são os do Carreto; `e` é o baú ou a máquina aberta, ou null.
func levar(e: Estrutura, de: Dictionary, pra: Dictionary, que: StringName, n: int) -> String:
	var pedido := {"tipo": &"levar", "quem": jogador, "item": jogador.mao(), "de": de, "pra": pra, "que": que, "n": n}
	if e != null:
		pedido["celula"] = e.celula
	return Pedidos.aplicar(pedido, Carreto.levar)

# Joga no chão o que está preso no mouse: tudo ou um.
func largar_do_mouse(tudo: bool) -> void:
	Pedidos.aplicar({"tipo": &"largar", "quem": jogador, "item": jogador.mao(), "do_mouse": true, "tudo": tudo}, _aplicar_pedido)

func _passar(pedido: Dictionary) -> String:
	var mochila: Inventario = pedido["quem"].inventario
	var dentro: Variant = Jogo.fabrica.peca(Jogo.construcao.em(pedido["celula"]))
	if pedido["tipo"] == &"bau":
		var bau: Inventario = (dentro as Bau).slots
		match pedido["como"]:
			&"pra_mochila":
				bau.passar(pedido["slot"], mochila)
			&"pro_bau":
				mochila.passar(pedido["slot"], bau)
			_:
				return mochila.clicar(pedido["slot"], pedido["como"] == &"direito", bau)
		return ""
	var que: StringName = pedido["que"]
	var preso: Variant = mochila.preso
	var no_mouse: bool = pedido["no_mouse"]
	var onde: StringName = pedido["onde"]
	if pedido["tipo"] == &"guardar":
		var tem: int = mochila.contar(que) if not no_mouse else (preso["n"] if preso != null and preso["id"] == que else 0)
		var n := mini(pedido["n"], tem)
		var foi: int = n - (dentro.inserir(que, n, onde) if dentro is Maquina else dentro.inserir(que, n))
		if foi > 0 and no_mouse:
			mochila.gastar_preso(foi)
			mochila.avisar()
		else:
			mochila.remover(que, foi)
		return "" if foi > 0 else "Isso não vai aí, ou já está cheio"
	var n := mini(pedido["n"], (dentro.lugar(onde) if dentro is Maquina else dentro.conteudo()).get(que, 0))
	var tirar := func(quantos: int) -> int: return dentro.tirar(que, quantos, onde) if dentro is Maquina else dentro.tirar(que, quantos)
	if no_mouse:
		if preso != null:
			return "Largue o que está no mouse primeiro"
		mochila.preso = {"id": que, "n": tirar.call(mini(n, Inventario.pilha(que)))} if n > 0 else null
		mochila.avisar()
		return ""
	while n > 0 and not mochila.cabe(que, n):
		n -= 1
	mochila.adicionar(que, tirar.call(n))
	return "" if n > 0 else "Mochila cheia"

static func jogar_na_frente(quem: Jogador, id: StringName, n: int) -> void:
	if not Jogo.mando:  # quem põe no chão é quem hospeda
		return
	var frente := quem.camera_rig.direcao(Vector2(0, -1))
	var onde := quem.corpo.position + Vector3(0, 1.0, 0)
	if not quem.corpo.mundo.solido(Vector3i((onde + frente).floor())):
		onde += frente
	Jogo.drops.soltar(id, n, onde, ATRASO_LARGADO)

func _pedir(tipo: StringName, autor: Jogador) -> String:
	return Pedidos.aplicar({
		"tipo": tipo, "celula": autor.alvo.get("bloco"), "face": autor.alvo.get("normal"),
		"alvo": autor.alvo, "item": autor.mao(), "quem": autor
	}, _aplicar_pedido)

func _aplicar_pedido(pedido: Dictionary) -> String:
	var autor: Jogador = pedido["quem"]
	match pedido["tipo"]:
		&"interagir":
			var no: Node3D = pedido["alvo"].get("objeto")
			if no.is_in_group("interagivel") and no.texto_acao() != "":
				no.interagir(autor)
		&"largar":
			var id := autor.mao()
			var n := 1
			if pedido.get("do_mouse", false):
				var preso: Variant = autor.inventario.preso
				if preso == null:
					return ""
				id = preso["id"]
				n = preso["n"] if pedido["tudo"] else 1
				autor.inventario.gastar_preso(n)
				autor.inventario.avisar()
			elif id == &"" or not autor.tirar_da_mao():
				return ""
			jogar_na_frente(autor, id, n)
		&"arar":
			var chao: Vector3i = pedido["celula"]
			if autor.corpo.mundo.bloco(chao) not in [Mundo.Bloco.TERRA, Mundo.Bloco.GRAMA, Mundo.Bloco.LAMA]:
				return "Só dá pra plantar na terra"
			var p := chao + Vector3i.UP
			var problema: String = Jogo.construcao.pode_colocar(&"canteiro", p)
			if problema == "":
				Jogo.construcao.colocar(&"canteiro", p, 0)
			return problema
		&"semear":
			var aduba: bool = Dados.item(autor.mao()).has("aduba")
			var no: Variant = pedido["alvo"].get("objeto")
			if aduba and _plantada(no):
				var foi: String = Jogo.pomar.adubar(no.celula, autor.mao())
				if foi == "":
					autor.tirar_da_mao()
				return foi
			var canteiro := no as Estrutura
			if canteiro == null or canteiro.tipo != "canteiro":
				return "Não dá pra plantar aqui"
			if aduba:
				var pode := canteiro.adubar(autor.mao())
				if pode == "":
					autor.tirar_da_mao()
				return pode
			if canteiro.cultura != "":
				return "Já tem planta aqui"
			var semente: Variant = Dados.item(autor.mao()).get("seed")
			if semente == null:
				return "Precisa de semente"
			canteiro.plantar(semente, Jogo.tempo)
			autor.tirar_da_mao()
			Eventos.plantou.emit(canteiro.cultura)
	return ""
