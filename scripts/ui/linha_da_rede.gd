extends Label
class_name LinhaDaRede
# Mirando em poste, fonte ou máquina: o que a rede dela gera e usa, sem abrir nada.

const SEM_FIO := "Leve um fio até ele, e ele mostra a rede inteira"

var _jogador: Jogador

func _init(dono: Jogador) -> void:
	_jogador = dono
	visible = false
	add_to_group("so_jogando")
	var fundo := Estilo.caixa(Color("#2a1c12d0"), Color.TRANSPARENT, 0, 8)
	fundo.set_content_margin_all(4)
	fundo.content_margin_left = 12
	fundo.content_margin_right = 12
	add_theme_stylebox_override("normal", fundo)
	add_theme_font_size_override("font_size", 20 if Toque.usando else 16)
	Estilo.contorno(self)

# "" = não é de rede nenhuma, ou é só uma esteira.
static func de(e: Estrutura) -> String:
	if e == null or Jogo.fabrica == null or not (e.dados().has("fio") or e.dados().has("fonte")) or e.dados().get("usa") == 0:
		return ""
	var r := Jogo.fabrica.energia.rede(e)
	var m := Jogo.fabrica.peca(e) as Moinho
	if m != null and (m.pas == 0 or m.problema != ""):
		return m.problema if m.problema != "" else "Sem pás ele não gira. Prenda uma no eixo"
	if r == null and e.tipo == "quadro_forca":
		return SEM_FIO
	if e.desligada:
		return "Chave desligada no quadro de força"
	if r != null and e.tipo == "triturador":
		return "%s. Dobra %s" % [r.texto(), Triturador.por_cento(Triturador.chance_com(r))]
	return r.texto() if r != null else ""

func _process(_dt: float) -> void:
	var texto := de(_jogador.alvo.get("objeto") as Estrutura) if not Jogo.pausado else ""
	visible = texto != ""
	if texto != "" and texto != text:
		text = texto
