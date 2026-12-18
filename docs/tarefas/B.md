# B – Micro tarefas

Faça só a tarefa pedida. Não crie teste, não mude outros arquivos, não faça commit.

## B1 Dia na tela
Pode mexer: `scripts/ui/barra.gd`
Fazer:
- Criar `var _dia := Label.new()` junto das outras variáveis.
- No fim de `montar`: `_dia.position = Vector2(16, 12)` e `add_child(_dia)`.
- No fim de `_process`: `_dia.text = "Dia %d" % (int(Jogo.tempo / Dados.const_("dia_segundos")) + 1)`.
Na mão: aparece "Dia 1" no canto de cima, à esquerda. Um dia dura 4 minutos.
Não fazer: relógio, ícone.

## B2 Luz da fogueira tremendo
Pode mexer: `scripts/sistemas/estrutura.gd`
Fazer:
- Trocar a variável local `luz` de `_visual` por uma da classe: `var _luz: OmniLight3D` (só a fogueira cria).
- Criar a função:

      func _process(dt: float) -> void:
      	super(dt)
      	if _luz != null:
      		_luz.light_energy = 1.0 + 0.2 * sin(Jogo.tempo * 11.0) + 0.1 * sin(Jogo.tempo * 23.0)

Na mão: fabrique e coloque uma fogueira. A luz no chão oscila.
Não fazer: fumaça, partícula, som, mudar o modelo.

## B3 Botão "Mundo novo"
Pode mexer: `scripts/ui/pausa.gd`
Fazer:
- Na lista de botões de `_ready`, entre "Continuar" e "Salvar e sair", entra "Mundo novo".
- O primeiro clique só troca o texto do botão pra "Clique de novo pra confirmar". O segundo clique faz, nesta ordem:
  `Salvar.novo(randi_range(1, 99999))`, `Jogo.pausar(false)`, `get_tree().reload_current_scene()`.
- Em `alternar`, o texto do botão volta a ser "Mundo novo".
Na mão: Esc, Mundo novo, confirmar. Nasce outra ilha, com a mochila vazia. O save antigo vira `save_anterior.json`.
Não fazer: tela inicial, escolher semente, janela de confirmação.
