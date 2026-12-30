extends RefCounted
class_name Traducao
# O pedido como ele viaja: nó não vai pela rede, vai a célula ou o número dele. O que chega de fora só vira pedido com os campos certos, cada um do tipo certo.

const CELULA := TYPE_VECTOR3I
const NOME := TYPE_STRING_NAME
# tipo -> os campos sem os quais ele não vale. Fora tipo, item e a coisa em que se mexe.
const PRECISA := {
	&"quebrar": {"celula": CELULA, "face": CELULA},
	&"colocar": {"celula": CELULA, "face": CELULA, "giro": TYPE_INT},
	&"golpear": {"celula": CELULA, "forca": TYPE_FLOAT},
	&"interagir": {},
	&"arar": {"celula": CELULA, "face": CELULA},
	&"semear": {"celula": CELULA},
	&"largar": {},
	&"ligar": {"celula": CELULA, "ate": CELULA},
	&"guardar": {"celula": CELULA, "que": NOME, "n": TYPE_INT, "no_mouse": TYPE_BOOL, "onde": NOME},
	&"retirar": {"celula": CELULA, "que": NOME, "n": TYPE_INT, "no_mouse": TYPE_BOOL, "onde": NOME},
	&"bau": {"celula": CELULA, "slot": TYPE_INT, "como": NOME},
	&"marcador": {"como": NOME, "id": TYPE_INT, "dados": TYPE_DICTIONARY},
	&"peca": {"celula": CELULA, "giro": TYPE_INT},
	&"melhorar": {"celula": CELULA},
	&"escolher": {"celula": CELULA, "que": NOME},
	&"desligar": {"celula": CELULA, "que": TYPE_STRING, "sim": TYPE_BOOL},
	&"barco": {},
	&"atirar": {"flecha": NOME, "de": TYPE_VECTOR3, "dir": TYPE_VECTOR3, "forca": TYPE_FLOAT},
	&"pescar": {"onde": TYPE_VECTOR3, "presa": NOME},
	&"portal": {"celula": CELULA, "como": NOME},
	&"fabricar": {"receita": TYPE_STRING},
	&"abrir": {"celula": CELULA},
	&"levar": {"de": TYPE_DICTIONARY, "pra": TYPE_DICTIONARY, "que": NOME, "n": TYPE_INT},
	&"organizar": {"celula": CELULA},
	&"guardar_perto": {},
	&"arrumar": {"como": NOME, "slot": TYPE_INT, "pra": TYPE_INT},
	&"comer": {},
	&"resgatar": {"que": TYPE_STRING},
	&"desmaiar": {},
}
# E os que podem vir ou não.
const PODE := {
	&"colocar": {"na_fila": TYPE_BOOL, "previu": CELULA},  # previu = onde quem visita já pôs o bloco na tela dele
	&"largar": {"do_mouse": TYPE_BOOL, "tudo": TYPE_BOOL},
	&"portal": {"pra": CELULA, "nome": TYPE_STRING, "ligar": TYPE_BOOL},
	&"levar": {"celula": CELULA},
}
const COM_COISA := [&"golpear", &"interagir", &"semear"]

# {} = isto ainda não se diz pela rede.
static func pra_rede(pedido: Dictionary) -> Dictionary:
	var tipo: StringName = pedido["tipo"]
	var d := {"tipo": tipo, "item": pedido["item"]}
	for campo: String in _campos(tipo):
		if pedido.get(campo) != null:
			d[campo] = pedido[campo]
	if tipo in COM_COISA:
		var coisa := _da_coisa(pedido["alvo"].get("objeto"), pedido.get("celula"))
		if coisa.is_empty():
			return {}
		d["coisa"] = coisa
	return d

# Do que chegou, o pedido de `quem`, com os nós daqui. {} = torto, ou a coisa não existe mais.
static func da_rede(d: Dictionary, quem: Jogador) -> Dictionary:
	var tipo: Variant = _do_tipo(d.get("tipo"), NOME)
	var item: Variant = _do_tipo(d.get("item"), NOME)
	if tipo == null or item == null or not PRECISA.has(tipo):
		return {}
	var pedido := {"tipo": tipo, "item": item, "quem": quem}
	var campos := _campos(tipo)
	for campo: String in campos:
		if not d.has(campo) and not PRECISA[tipo].has(campo):
			continue
		var valor: Variant = _do_tipo(d.get(campo), campos[campo])
		if valor == null:
			return {}
		pedido[campo] = valor
	if tipo in COM_COISA:
		var no := _a_coisa(d.get("coisa"))
		if no == null:
			return {}
		if d["coisa"][0] == "coisa":  # o alcance se mede até ela, e não até onde vier escrito
			pedido["celula"] = d["coisa"][1]
		pedido["alvo"] = {"objeto": no}
	return pedido

static func _campos(tipo: StringName) -> Dictionary:
	return PRECISA[tipo].merged(PODE.get(tipo, {}))

# null = não serve.
static func _do_tipo(valor: Variant, tipo: int) -> Variant:
	if tipo == NOME and valor is String:
		return StringName(valor)
	if typeof(valor) != tipo:
		return null
	if tipo == TYPE_FLOAT and not is_finite(valor) or tipo == TYPE_VECTOR3 and not (valor as Vector3).is_finite():
		return null
	return valor

# ["coisa", célula] = o que ocupa lugar no mundo; ["barco", qual]; ["caido", número]. Bicho ganha número na R15a, e item no chão, na R14b.
static func _da_coisa(no: Variant, celula: Variant) -> Array:
	if no is Barco:
		return ["barco", Jogo.barcos.lista.find(no)]
	if no is Caido:
		return ["caido", (no as Caido).numero]
	if no is ObjetoMundo:
		for p: Variant in [celula, no.celula]:
			if p is Vector3i and Jogo.mundo.ocupados.get(p) == no:
				return ["coisa", p]
	return []

static func _a_coisa(d: Variant) -> Node3D:
	if not (d is Array and d.size() == 2 and d[0] is String):
		return null
	if d[0] == "barco" and d[1] is int:
		return Jogo.barcos.lista[d[1]] if d[1] >= 0 and d[1] < Jogo.barcos.lista.size() else null
	if d[0] == "caido" and d[1] is int:
		return Jogo.caidos.com_o_numero(d[1])
	return Jogo.mundo.ocupados.get(d[1]) as Node3D if d[0] == "coisa" and d[1] is Vector3i else null
