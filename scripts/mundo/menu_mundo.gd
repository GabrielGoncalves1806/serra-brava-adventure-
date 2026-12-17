extends Control

class_name MenuMundo

var semente: int = 12345
var campo: LineEdit = null

func _ready() -> void:
    set_focus_mode(Control.FOCUS_ALL)
    var fundo := Control.new()
    fundo.size = Vector2(600, 400)
    add_child(fundo)
    var vbox := VBoxContainer.new()
    fundo.add_child(vbox)
    var label := Label.new()
    label.text = "Selecao de mundo"
    vbox.add_child(label)
    campo = LineEdit.new()
    campo.text = str(semente)
    vbox.add_child(campo)
    var botao := Button.new()
    botao.text = "Jogar"
    botao.pressed.connect(_on_botao_jogar_pressed)
    vbox.add_child(botao)

func _on_botao_jogar_pressed() -> void:
    var txt: String = campo.text
    if txt != "":
        var valor: int = txt.to_int()
        if valor > 0:
            semente = valor
    var jogo: Node = get_node("/root/Jogo")
    jogo.set("semente", semente)
    get_tree().change_scene_to_file("res://scenes/principal.tscn")
