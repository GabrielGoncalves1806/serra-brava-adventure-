extends RefCounted
class_name Comandos
# Tudo o que a pessoa pode apertar: a lista da tela de controles, os nomes, e o botão de cada um no controle. Quem usa é o Teclas; no teclado, o padrão mora no project.godot.

const LT := 104  # os gatilhos do controle são eixos: 100 + o eixo
const RT := 105

# No teclado e no mouse, na ordem da tela.
const ASSUNTOS := [
	["Andar", ["mover_frente", "mover_tras", "mover_esquerda", "mover_direita", "pular", "correr"]],
	["Lutar", ["quebrar", "rolar", "defender"]],
	["Construir", ["colocar", "girar_peca"]],
	["Mochila", ["interagir", "inventario", "largar", "lampiao", "barra_1", "barra_2", "barra_3", "barra_4", "barra_5", "barra_6", "barra_7", "barra_8"]],
	["Câmera", ["camera"]],
	["Mapa e jornada", ["mapa", "jornada"]],
	["Partida", ["ui_save", "ui_load"]],
]
const NOMES := {
	"mover_frente": "Pra frente", "mover_tras": "Pra trás", "mover_esquerda": "Pra esquerda", "mover_direita": "Pra direita",
	"pular": "Pular e nadar", "correr": "Correr", "quebrar": "Bater, usar e puxar o arco", "rolar": "Rolar", "defender": "Defender, com o escudo",
	"colocar": "Colocar", "girar_peca": "Girar a construção", "interagir": "Pegar e mexer", "inventario": "Mochila", "largar": "Largar o item",
	"lampiao": "Lampião da cintura",
	"barra_1": "Barra, 1º lugar", "barra_2": "Barra, 2º lugar", "barra_3": "Barra, 3º lugar", "barra_4": "Barra, 4º lugar", "barra_5": "Barra, 5º lugar",
	"barra_6": "Barra, 6º lugar", "barra_7": "Barra, 7º lugar", "barra_8": "Barra, 8º lugar", "camera": "Trocar a visão", "mapa": "Mapa", "jornada": "Jornada",
	"ui_save": "Salvar", "ui_load": "Voltar ao último save",
}

# No controle um botão faz duas coisas quando elas nunca se cruzam, e há o que no teclado é a roda do mouse.
const ASSUNTOS_DO_CONTROLE := [
	["Lutar e construir", ["quebrar", "colocar", "rolar"]],
	["Andar", ["interagir", "correr"]],
	["Mochila", ["inventario", "largar", "lampiao", "item_antes", "item_depois"]],
	["Câmera", ["camera", "perto", "longe"]],
	["Mapa e jornada", ["mapa", "jornada"]],
]
const NOMES_NO_CONTROLE := {
	"colocar": "Colocar, ou defender", "rolar": "Rolar, ou girar a construção", "interagir": "Pegar e mexer, ou pular",
	"item_antes": "Item de antes, ou aba", "item_depois": "Próximo item, ou aba", "perto": "Aproximar", "longe": "Afastar",
}
const JUNTO := {"defender": "colocar", "girar_peca": "rolar", "pular": "interagir"}  # quem divide o botão com quem
const NO_CONTROLE := {
	"quebrar": RT, "colocar": LT, "rolar": JOY_BUTTON_X, "interagir": JOY_BUTTON_A, "correr": JOY_BUTTON_LEFT_STICK, "inventario": JOY_BUTTON_Y,
	"largar": JOY_BUTTON_B, "item_antes": JOY_BUTTON_LEFT_SHOULDER, "item_depois": JOY_BUTTON_RIGHT_SHOULDER, "camera": JOY_BUTTON_RIGHT_STICK,
	"perto": JOY_BUTTON_DPAD_UP, "longe": JOY_BUTTON_DPAD_DOWN, "mapa": JOY_BUTTON_DPAD_LEFT, "lampiao": JOY_BUTTON_DPAD_RIGHT, "jornada": JOY_BUTTON_BACK,
}
