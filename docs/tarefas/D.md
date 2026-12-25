# D – Celular

Pedido do dono em 25/12/2026. O jogo é o mesmo: muda só como se manda nele. O PC continua sendo o alvo principal, e nada aqui muda no PC, fora o painel do objetivo (D2).

## D1 Dedo na tela
Ler: CONTRATOS §Toque, §Teclas.
Teste: `tests/test_toque.gd`
Pode mexer: `scripts/ui/toque.gd`, `scripts/ui/desenho_toque.gd`, `scripts/ui/barra.gd`, `scripts/ui/dicas.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/jogador/camera_rig.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/principal.gd`
Fazer:
- Direcional na esquerda, com o fôlego em volta: passou da borda, corre.
- Um botão grande na direita que faz o que o item na mão faz, com o verbo escrito: Cortar, Minerar, Colocar, Comer, Plantar, Arar, Atacar, Bater. Segurar repete.
- Com coisa de colocar na mão aparecem Quebrar e, se for construção, Girar.
- Pular, mochila, câmera e pausa têm botão. Pegar e abrir só aparece perto da coisa.
- Dedo solto olha em volta; dois dedos aproximam. Na visão de cima, tocar no mundo escolhe o alvo.
- Tocar num item da barra escolhe; segurar larga no chão.
- Vários dedos ao mesmo tempo. Abriu um menu, tudo que estava apertado solta.
- No PC, `godot --path . -- --toque` faz o mouse virar dedo.
Na mão: ande, olhe e bata ao mesmo tempo no aparelho.
Não fazer: tela de escolher tamanho e lugar dos botões, dividir pilha na mochila.

## D2 Objetivo recolhido
Pode mexer: `scripts/ui/painel_objetivo.gd`
Fazer: o painel fica numa linha só, com o nome e quantos passos faltam. Abre sozinho por uns segundos quando algo muda, e depois recolhe. No celular, tocar abre e fecha. Vale no PC também, onde J continua mostrando tudo.

## D3 APK
Pode mexer: `project.godot`, `export_presets.cfg`, `scripts/nucleo/Salvar.gd`, `scripts/ui/menu.gd`, `scripts/ui/toque.gd`, `scripts/nucleo/principal.gd`, `scripts/mundo/luz_do_ceu.gdshaderinc`, `scripts/mundo/modelo.gdshader`, `scripts/mundo/chao.gdshader`, `scripts/mundo/relva.gdshader`, `scripts/mundo/agua.gdshader`
Fazer: gera um APK de teste com um comando, sempre deitado. Sair do app salva. O botão voltar do Android fecha a tela aberta ou pausa. No celular desenha com OpenGL, com a mesma cara do PC.
Na mão: instale, jogue 10 minutos e veja se esquenta ou engasga.
Não fazer: loja, ícone, iPhone.

## D4 Qualidade de vídeo
O dono jogou num aparelho de entrada (2201117TG) e sentiu uns 15 quadros por segundo. Medido no PC, no campo: 2.800 chamadas de desenho e 1,1 milhão de triângulos por quadro, porque o jogo desenha objeto até 400 m, com sombra em 4 divisões.
Ler: CONTRATOS §Qualidade, §Opcoes.
Teste: `tests/test_qualidade.gd`
Pode mexer: `scripts/nucleo/qualidade.gd`, `scripts/nucleo/opcoes.gd`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/desempenho.gd`, `scripts/mundo/bosque.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/relva.gdshader`, `scripts/jogador/camera_rig.gd`
Fazer:
- Três níveis nas opções: Leve, Média e Alta. Alta é o jogo como sempre foi. Sem escolher, o celular usa Leve e o PC usa Alta. Troca na hora, sem reabrir.
- Leve: 3D em resolução menor, neblina e vista mais curtas, sombra do sol numa divisão só e perto, sem sombra de canto (SSAO) nem brilho, mato e miudezas só de perto.
- Em qualquer nível: longe do jogador, árvores e pedras de um chunk são desenhadas de uma vez só, sem diferença na tela.
- Opção de mostrar os quadros por segundo.
- "Medir desempenho", com o jogo aberto: testa uma configuração por vez e mostra a tabela, pra saber no aparelho de verdade o que pesa.
Na mão: no celular, rode a medição no campo e mande a foto da tabela.
Não fazer: mudar o visual do PC, mais opções de vídeo.

## D5 Pintura barata no Leve
Medido no aparelho do dono (Adreno 610), no Leve da D4: 15 quadros por segundo. Em resolução cheia, 4; com a vista em 40 m, os mesmos 15. O peso é pintar cada pixel, não a quantidade de coisas.
Ler: CONTRATOS §Qualidade.
Teste: `tests/test_qualidade.gd`
Pode mexer: `scripts/nucleo/qualidade.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/pintura.gd`, `scripts/ui/desempenho.gd`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/modelo_leve.gdshader`, `scripts/mundo/relva.gdshader`, `scripts/mundo/relva_leve.gdshader`, `scripts/mundo/relva_corpo.gdshaderinc`, `scripts/mundo/agua_leve.gdshader`, `scripts/mundo/relva.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/malha.gd`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `referencia/chao_leve.py`
Fazer:
- No Leve, o chão usa uma imagem pronta com o mesmo desenho, em vez de sortear a textura a cada pixel. A luz do dia e a cor do bioma são contadas por vértice.
- Modelos e mato com luz por vértice e sem brilho. Água com uma ondinha só.
- Média e Alta não mudam.
Na mão: no celular, medir de novo no mesmo lugar.
Não fazer: mudar a cara do jogo.

## D6 Menos detalhe longe, no Leve
Medido no aparelho do dono: com a D5 foi de 18,8 pra 24,4 quadros por segundo. Dos 41 ms de cada quadro, as árvores e pedras custam 12, o chão 7, o mato 5 e a HUD 5.
Teste: `tests/test_qualidade.gd`
Pode mexer: `scripts/nucleo/qualidade.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/pintura.gd`, `scripts/mundo/bosque.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/luz_leve.gdshaderinc`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/modelo_leve.gdshader`, `scripts/ui/barra.gd`, `scripts/ui/desempenho.gd`
Fazer:
- Longe do jogador, árvore e pedra usam uma versão com poucas faces, feita na hora a partir do modelo.
- A luz do dia sai de um mapa já filtrado: uma leitura por vértice, em vez de cinco.
- Menos mato por metro.
- O vermelho de quando apanha só é desenhado quando aparece: hoje cobre a tela inteira o tempo todo, invisível. Vale pro PC também.
Na mão: no celular, medir no mesmo lugar; andar e ver se incomoda a árvore ganhar detalhe ao chegar perto.
Não fazer: mudar Média e Alta.

## D7 Bater e olhar com o mesmo dedo, e dois modos de toque
Pedido do dono em 25/12/2026, depois de jogar no aparelho: quebrar e usar segurando o dedo enquanto mexe a tela, e um modo nas opções em que a cruz some e a mira é o lugar do toque. Os nomes, split e touch, são dele.
Ler: CONTRATOS §Toque, §Opcoes, §Mira.
Teste: `tests/test_toque_modos.gd`
Pode mexer: `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/ui/barra.gd`, `scripts/ui/dicas.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/nucleo/opcoes.gd`, `scripts/jogador/camera_rig.gd`, `scripts/jogador/jogador.gd`
Fazer:
- Nas opções, só no celular: "Toque", que alterna entre "Botões e cruz (split)", o de sempre e padrão, e "Direto na tela (touch)". Troca na hora.
- Split: arrastar o dedo que segura o botão grande ou o Quebrar gira a câmera sem soltar a ação. Tremida de dedo não gira.
- Touch: somem a cruz, o botão grande e o Quebrar. A mira é o dedo, em qualquer visão. Toque rápido usa (abrir, pegar, plantar, arar, prender fio), coloca ou ataca bicho, uma vez só. Segurar parado quebra, ou come com comida na mão; daí arrastar gira a câmera e o golpe segue o dedo. Arrastou antes disso: só olha.
- Touch sem dedo na tela: a mira volta pro centro, pro botão de pegar e abrir continuar aparecendo, e o contorno só aparece em volta do que esse botão pega.
- As dicas dos primeiros passos falam do modo em uso.
Na mão: no aparelho, nos dois modos: cortar uma árvore girando a câmera, abrir baú, colocar bloco, atacar bicho, prender fio.
Não fazer: mudar PC e controle, tela de escolher tamanho e lugar dos botões, trocar o padrão.

## D8 O sol não entra na caverna
Pedido do dono em 25/12/2026, jogando no aparelho: "as vezes parece que o sol tá iluminando de fora". Provado com foto, só com o sol aceso: longe, a sombra dele acaba (a 26 m no Leve) e a rocha acende; e no OpenGL, que é o do celular, quem faz sombra de mais de 20 m fora da vista é cortado, e com o sol baixo a parede do lado acende também, em qualquer qualidade.
Ler: CONTRATOS §Mundo, §MalhaChunk.
Teste: `tests/test_sol_na_caverna.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/bosque.gd`, `scripts/mundo/grutas.gd`, `scripts/itens/drop.gd`, `scripts/sistemas/animal.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/principal.gd`
Fazer:
- O que tem 6,5 m de rocha em cima, onde a luz ambiente já é a mínima, vai pra uma camada de desenho que o sol não toca. Vale pro chão, enfeite, veio, construção, item no chão, bicho, boneco e a mão de perto.
- Tocha, fogo, cristal e cogumelo continuam iluminando e fazendo sombra lá dentro.
- No OpenGL, a sombra do sol conta quem está até 100 m fora da vista.
Na mão: de manhã cedo, entre numa caverna sem tocha e olhe o túnel comprido.
Não fazer: mudar a luz lá fora, aumentar o alcance da sombra.

## D9 Slot do casaco e segunda mão
Pedido do dono em 25/12/2026: "um slot pro casaco e segunda mão pra tocha(slot)". A referência dele é o Minecraft.
Ler: CONTRATOS §Inventario, §Persistência.
Teste: `tests/test_slots_do_corpo.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/sistemas/frio.gd`, `scripts/ui/mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/retrato.gd`, `scripts/ui/barra.gd`, `data/receitas.json`
Fazer:
- Na mochila, do lado do boneco, dois slots com o desenho apagado do que vai ali: "Casaco" (um só) e "2ª mão" (uma pilha de tocha ou de lampião). Clicar, arrastar e as teclas 1 a 6 valem neles; o que não é dali não entra. Shift + clique no casaco veste, e num dos dois devolve pra mochila.
- Só o casaco vestido esquenta e aparece no boneco.
- Tocha ou lampião na segunda mão ilumina com qualquer coisa na outra; a tocha também segura o frio. Com um em cada mão, vale a luz do lampião. Aparece na mão esquerda, no boneco e na 1ª pessoa, e num slot pequeno do lado da barra.
- O que está neles não conta como material nem recebe o que se pega do chão. O baú continua com 24.
- Partida antiga abre com o casaco vestido e não perde item. Desmaiar larga metade da pilha da segunda mão, e o casaco fica no corpo.
Na mão: na serra, vista e tire o casaco; na caverna, minere com a tocha na segunda mão. Nos dois modos de toque.
Não fazer: outra peça de roupa, armadura, prender na parede o que está na segunda mão, outro item nela, tecla de trocar de mão.
