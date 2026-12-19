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

## B4 Dia e noite
Pode mexer: `scripts/nucleo/principal.gd`
Fazer:
- As variáveis locais `sol` e `ambiente` de `_luz` viram da classe: `var _sol: DirectionalLight3D` e `var _ambiente: Environment`.
- Criar a constante `const CEU_NOITE := Color("#0d1526")` e a função:

      func _process(_dt: float) -> void:
      	var dia: float = Dados.const_("dia_segundos")
      	var f := fmod(Jogo.tempo, dia) / dia  # 0 = manhã, 0.65 = anoitece, 1 = manhã de novo
      	var claro := 1.0 - smoothstep(0.60, 0.68, f) + smoothstep(0.94, 0.99, f)
      	var giro := f / 0.65 if f < 0.65 else (1.0 if f < 0.8 else 0.0)
      	_sol.rotation.x = lerpf(-0.5, -2.6, giro)
      	_sol.light_energy = lerpf(0.05, 0.95, claro)
      	_ambiente.ambient_light_energy = lerpf(0.2, 0.55, claro)
      	_ambiente.background_color = CEU_NOITE.lerp(CEU, claro)
      	_ambiente.fog_light_color = _ambiente.background_color

Na mão: com uns 2 minutos e meio de dia o céu escurece, e clareia perto dos 4. De noite ainda dá pra enxergar o chão.
Não fazer: lua, estrelas, lobos.

## B5 Conta de vida e fome
Teste: `tests/test_status.gd`
Pode mexer: `scripts/sistemas/status.gd`
Fazer: criar o arquivo, com `extends Node` e `class_name Status`.
- `var vida := 100.0` e `var fome := 100.0` (100 = de bucho cheio). Os dois ficam sempre entre 0 e 100.
- `func passar(dt: float) -> void`: a fome cai `Dados.const_("fome_por_s")` por segundo. Se a fome estiver em 0, a vida cai `Dados.const_("dano_sem_comida_s")` por segundo. Se a fome estiver acima de 50, a vida sobe 0.6 por segundo.
- `_process(dt)` só chama `passar(dt)`.
- `func comer(id: StringName) -> String`: soma fome e vida pela tabela e devolve "". Se o id não está na tabela, devolve "Isso não é comida". Se fome e vida estão as duas acima de 95, devolve "Tá de bucho cheio". Nesses dois casos não muda nada.

  | id | fome | vida |
  |---|---|---|
  | assada | 45 | 20 |
  | milho | 30 | 7 |
  | batata | 24 | 5 |
  | cenoura | 18 | 4 |
  | fruta | 12 | 3 |
  | carne | 15 | -8 |

- Salvar: em `_ready`, `add_to_group("persistente")`. `id_save()` devolve `&"status"`, `salvar()` devolve `{"vida": vida, "fome": fome}`, e `carregar(d)` lê com `d.get("vida", 100.0)` e `d.get("fome", 100.0)`.
Na mão: nada muda no jogo ainda.
Não fazer: morrer, barra na tela, mexer no jogador.

## B6 Barras de vida e fome
Só faça se `scripts/sistemas/status.gd` existir.
Pode mexer: `scripts/jogador/jogador.gd`, `scripts/ui/barra.gd`
Fazer:
- `jogador.gd`: criar `var status := Status.new()` e pôr `status` na lista de nós que `montar` adiciona com `add_child`.
- `barra.gd`: duas `ProgressBar`, uma pra vida e uma pra fome, no canto de cima à esquerda, em `Vector2(16, 44)` e `Vector2(16, 66)`. Cada uma com tamanho 180×16, `show_percentage = false` e `mouse_filter = Control.MOUSE_FILTER_IGNORE`. Vida com `modulate = Color("#ff6b6b")`, fome com `modulate = Color("#ffb347")`.
- No `_process` de `barra.gd`, `value` de cada uma recebe `jogador.status.vida` e `jogador.status.fome`.
Cuidado: já existe `_vida` em `barra.gd`, que é a vida do bloco. Use `_barra_vida` e `_barra_fome`.
Na mão: as duas barras aparecem cheias e a de fome desce devagar (esvazia em uns 7 minutos e meio).
Não fazer: morrer, ícone, número.

## B7 Comer
Só faça se `jogador.gd` já tiver `status`.
Pode mexer: `scripts/jogador/jogador.gd`
Fazer: em `_agir`, antes do `if` que testa `"quebrar"`, criar este, e o `if` do `"quebrar"` vira `elif`:

      if _espera_golpe <= 0 and Input.is_action_pressed("quebrar") and Dados.item(mao()).has("food"):
      	_espera_golpe = 0.9
      	problema = status.comer(mao())
      	if problema == "":
      		tirar_da_mao()

Na mão: pegue frutas num arbusto com E, espere a fome baixar um pouco, selecione a fruta e clique. A barra sobe e some 1 fruta. Cheio, aparece "Tá de bucho cheio" e não gasta.
Não fazer: animação, som, comer pela mochila.
