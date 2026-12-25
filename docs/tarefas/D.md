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
