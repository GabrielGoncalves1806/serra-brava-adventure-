# Q – M6b (Cara de jogo)

Os sons e as músicas saem de `referencia/sons/` (sintetizados, sem licença de ninguém). Trocar um som = trocar o arquivo de mesmo nome.

## Q1 Opções
Ler: CONTRATOS §Opcoes.
Pode mexer: `scripts/nucleo/opcoes.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/pausa.gd`, `scripts/jogador/camera_rig.gd`, `scripts/nucleo/principal.gd`, `default_bus_layout.tres`
Fazer: volume geral, dos efeitos e da música; sensibilidade; inverter Y; campo de visão (da 1ª e da 3ª pessoa). Botão "Opções" na pausa. Muda na hora e fica guardado fora do save.
Na mão: mude tudo, feche o jogo e abra de novo.
Não fazer: tela cheia, qualidade gráfica, trocar teclas.

## Q2 Som
Ler: CONTRATOS §Sons.
Pode mexer: `referencia/sons/gerar.py`, `scripts/sistemas/sons.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/jogador.gd`, `scripts/itens/drop.gd`, `scripts/nucleo/principal.gd`, `assets/sons/passo_grama_1.wav`, `assets/sons/passo_grama_1.wav.import`, `assets/sons/passo_grama_2.wav`, `assets/sons/passo_grama_2.wav.import`, `assets/sons/passo_grama_3.wav`, `assets/sons/passo_grama_3.wav.import`, `assets/sons/passo_pedra_1.wav`, `assets/sons/passo_pedra_1.wav.import`, `assets/sons/passo_pedra_2.wav`, `assets/sons/passo_pedra_2.wav.import`, `assets/sons/passo_pedra_3.wav`, `assets/sons/passo_pedra_3.wav.import`, `assets/sons/passo_agua_1.wav`, `assets/sons/passo_agua_1.wav.import`, `assets/sons/passo_agua_2.wav`, `assets/sons/passo_agua_2.wav.import`, `assets/sons/passo_agua_3.wav`, `assets/sons/passo_agua_3.wav.import`, `assets/sons/golpe_madeira_1.wav`, `assets/sons/golpe_madeira_1.wav.import`, `assets/sons/golpe_madeira_2.wav`, `assets/sons/golpe_madeira_2.wav.import`, `assets/sons/golpe_madeira_3.wav`, `assets/sons/golpe_madeira_3.wav.import`, `assets/sons/golpe_pedra_1.wav`, `assets/sons/golpe_pedra_1.wav.import`, `assets/sons/golpe_pedra_2.wav`, `assets/sons/golpe_pedra_2.wav.import`, `assets/sons/golpe_pedra_3.wav`, `assets/sons/golpe_pedra_3.wav.import`, `assets/sons/golpe_metal_1.wav`, `assets/sons/golpe_metal_1.wav.import`, `assets/sons/golpe_metal_2.wav`, `assets/sons/golpe_metal_2.wav.import`, `assets/sons/golpe_terra_1.wav`, `assets/sons/golpe_terra_1.wav.import`, `assets/sons/golpe_terra_2.wav`, `assets/sons/golpe_terra_2.wav.import`, `assets/sons/golpe_bicho_1.wav`, `assets/sons/golpe_bicho_1.wav.import`, `assets/sons/golpe_bicho_2.wav`, `assets/sons/golpe_bicho_2.wav.import`, `assets/sons/quebra_madeira_1.wav`, `assets/sons/quebra_madeira_1.wav.import`, `assets/sons/quebra_pedra_1.wav`, `assets/sons/quebra_pedra_1.wav.import`, `assets/sons/quebra_terra_1.wav`, `assets/sons/quebra_terra_1.wav.import`, `assets/sons/mordida_1.wav`, `assets/sons/mordida_1.wav.import`, `assets/sons/uivo_1.wav`, `assets/sons/uivo_1.wav.import`, `assets/sons/lobo_1.wav`, `assets/sons/lobo_1.wav.import`, `assets/sons/javali_1.wav`, `assets/sons/javali_1.wav.import`, `assets/sons/coelho_1.wav`, `assets/sons/coelho_1.wav.import`, `assets/sons/cervo_1.wav`, `assets/sons/cervo_1.wav.import`, `assets/sons/pegar_1.wav`, `assets/sons/pegar_1.wav.import`, `assets/sons/colocar_1.wav`, `assets/sons/colocar_1.wav.import`, `assets/sons/comer_1.wav`, `assets/sons/comer_1.wav.import`, `assets/sons/ferido_1.wav`, `assets/sons/ferido_1.wav.import`, `assets/sons/fabricar_1.wav`, `assets/sons/fabricar_1.wav.import`, `assets/sons/objetivo_1.wav`, `assets/sons/objetivo_1.wav.import`, `assets/sons/fogo.ogg`, `assets/sons/fogo.ogg.import`, `assets/sons/agua.ogg`, `assets/sons/agua.ogg.import`, `assets/sons/noite.ogg`, `assets/sons/noite.ogg.import`
Fazer:
- Passo no ritmo da perna do boneco: grama, pedra e água.
- Golpe e quebra por material: madeira, pedra, metal (veio), terra e bicho. Ferramenta errada também soa.
- Fogo e água de perto, com direção. Grilo de noite.
- Bicho reclama quando apanha; lobo uiva quando aparece e a mordida soa.
- Pegar, colocar, comer, se ferir, fabricar e concluir objetivo.
- Quem ouve é o jogador, não a câmera: de cima não pode ficar mudo.
Na mão: jogue um dia e uma noite de fone.
Não fazer: música, som de dia, som de botão.

## Q3 Música
Pode mexer: `referencia/sons/musica.py`, `scripts/sistemas/musica.gd`, `scripts/nucleo/principal.gd`, `assets/musica/dia_1.ogg`, `assets/musica/dia_1.ogg.import`, `assets/musica/dia_2.ogg`, `assets/musica/dia_2.ogg.import`, `assets/musica/noite_1.ogg`, `assets/musica/noite_1.ogg.import`
Fazer: duas de dia e uma de noite, calmas, com silêncio entre uma e outra. Continua na pausa.
Na mão: jogue 5 minutos e veja se cansa.
Não fazer: música de luta.

## Q4 Partidas
Ler: CONTRATOS §Autoloads, §Persistência.
Teste: `tests/test_partidas.gd`
Pode mexer: `scripts/nucleo/Salvar.gd`, `scripts/ui/pausa.gd`
Fazer: cada mundo no seu arquivo. O `save.json` de hoje continua valendo, no mesmo lugar, como mais uma partida.
Pronto quando: começar, abrir ou apagar uma partida nunca mexe em outra.
Não fazer: tela, migrar arquivo, save na nuvem.

## Q5 Menu inicial
Pode mexer: `scenes/menu.tscn`, `scripts/ui/menu.gd`, `scripts/ui/pausa.gd`, `project.godot`, `assets/menu.jpg`, `assets/menu.jpg.import`
Fazer: o jogo abre no menu: Continuar (a última jogada), Novo mundo (com nome), Partidas (jogar e apagar, com confirmação), Opções e Sair. A pausa ganha "Salvar e ir pro menu" no lugar de "Mundo novo". Não salvou: avisa antes de sair.
Na mão: abra tua partida de antes, crie outra, volte e confira as duas.
Não fazer: escolher semente, foto da partida.

## Q6 Árvore tomba
Pode mexer: `referencia/sons/gerar.py`, `scripts/mundo/arvore_caindo.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/sistemas/sons.gd`, `assets/sons/arvore_cai_1.wav`, `assets/sons/arvore_cai_1.wav.import`, `assets/sons/arvore_bate_1.wav`, `assets/sons/arvore_bate_1.wav.import`
Fazer: no último golpe a árvore cai pro lado oposto ao jogador, bate no chão e some. A madeira continua saindo na hora, pra não se perder se fechar o jogo.
Na mão: derrube uma no plano e outra virada pro morro.
Não fazer: toco, árvore machucar.

## Q7 Grama e flores
Pode mexer: `scripts/mundo/relva.gd`, `scripts/mundo/relva.gdshader`, `scripts/mundo/modelos.gd`, `scripts/nucleo/principal.gd`, `referencia/modelos/capim.json`, `referencia/modelos/flor.json`, `assets/modelos/capim.glb`, `assets/modelos/capim.glb.import`, `assets/modelos/flor.glb`, `assets/modelos/flor.glb.import`
Fazer: tufos de capim e flores no chão de grama, em manchas, balançando no vento. Sempre iguais no mesmo mundo. Somem onde cavar, construir ou fizer canteiro.
Na mão: ande pela ilha, cave e are em cima da grama.
Não fazer: colher, colisão, item novo.

## Q8 Árvore transparente
Pode mexer: `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`
Fazer: na 3ª pessoa e de cima, árvore entre a câmera e o jogador fica transparente, e volta quando sai da frente.
Na mão: ande na mata nas duas visões.
Não fazer: transparência em bloco, pedra ou construção.

## Q9 Controle
Ler: CONTRATOS §Teclas.
Pode mexer: `project.godot`, `scripts/nucleo/controle.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/menu.gd`, `scripts/ui/pausa.gd`, `scripts/ui/barra.gd`, `scripts/ui/dicas.gd`, `scripts/ui/jornada.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/camera_rig.gd`, `scripts/sistemas/construcao.gd`
Fazer: dá pra jogar inteiro no controle. Onde o mouse é solto (menus, mochila e visão de cima), o controle move o cursor e o A clica. As dicas mostram o botão de quem está jogando.
Na mão: do menu até a fogueira acesa sem encostar no teclado.
Não fazer: trocar botões, vibração, ícone de cada marca de controle.

## Q10 A mochila no dedo: marcar, trocar, dividir e mandar
Hoje, no celular, cada toque tira o item do lugar e deixa ele pendurado, e a ficha tapa o boneco. Passa a ser marca: o item fica no lugar até o gesto terminar, e aí anda de uma vez.
- **Toque** marca na hora e mostra a ficha flutuando do lado. **Toque em outro lugar:** vazio recebe, igual junta, diferente troca. No mesmo, ou fora, desmarca.
- **Segurar** enche uma barrinha com o número subindo; soltar marca só aquela parte, que vai pro próximo toque. Parte em cima de item diferente não troca: avisa e segue marcada.
- **Dois toques** fazem o que o Shift + clique faz. **Arrastar** continua valendo, e soltar fora não faz nada.
- Todo item diz pra que serve, numa frase curta, e ela vem antes de onde ele vem.
- A ficha cobre no máximo uns dois por dois lugares. Ela nunca tapa o boneco, o item nem o dedo, escolhe onde cobre menos lugares, e um toque nela a esconde sem desmarcar.
- Vale na mochila, no corpo, no baú, na fornalha e nas máquinas. O mouse não muda. No controle, que não tem Shift, A duas vezes no mesmo item manda pro outro lado.
Ler: CONTRATOS §Inventario, §Ficha, §Pessoa e Pedidos, §EscolhaNoDedo e Carreto.
Teste: `tests/test_toque_na_mochila.gd`
Pode mexer: `scripts/ui/escolha_no_dedo.gd`, `scripts/ui/escolha_no_dedo.gd.uid`, `scripts/sistemas/carreto.gd`, `scripts/sistemas/carreto.gd.uid`, `scripts/ui/slot.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/painel_fornalha.gd`, `scripts/ui/painel_dentro.gd`, `scripts/ui/ficha_do_item.gd`, `scripts/itens/ficha.gd`, `data/itens.json`, `scripts/itens/inventario.gd`, `scripts/nucleo/pedidos.gd`, `scripts/jogador/interacao.gd`
Pronto quando: os testes passam, com a soma de tudo (mochila, corpo, mão, baú, máquina e chão) igual antes e depois de qualquer gesto; e item_no_mouse, slots_do_corpo, ficha, tela_fornalha e mochila_no_dedo seguem verdes.
Na mão: no celular, toque numa espada e depois no machado: trocam. Segure uma pilha de pedra, solte no meio e toque num lugar vazio.
Não fazer: mudar o clique do mouse, a barra, etiqueta, organizar.

## Q11 A barra com oito
A barra rápida vai de seis pra oito, no PC e no celular, nos quatro jeitos, com as teclas 7 e 8. A mochila continua com dezoito. Partida de antes abre com tudo no mesmo lugar e os dois novos vazios no fim da barra.
Ler: CONTRATOS §Inventario, §Tamanhos, §Teclas, §Toque.
Teste: `tests/test_barra_de_oito.gd`
Pode mexer: `project.godot`, `scripts/itens/inventario.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/comandos.gd`, `scripts/nucleo/teclas.gd`, `scripts/sistemas/despensa.gd`, `scripts/ui/tamanhos.gd`, `scripts/ui/lugares_toque.gd`, `scripts/ui/toque.gd`, `scripts/ui/barra.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/abas_da_jornada.gd`
Pronto quando: os testes passam; a partida dele e uma cheia, feita na versão do celular (`bfdfce7`), abrem na nova sem perder, dobrar nem mudar item de lugar; e a barra não encosta em botão nenhum, nem nos que a pessoa arrumou.
Na mão: abra tua partida: os seis de sempre estão onde estavam, e há dois lugares vazios à direita. Aperte 7 e 8.
Não fazer: lugar novo no corpo, mudar o que entra em cada lugar.

## Q12 Etiquetas, Organizar e Guardar nos baús
Todo item ganha etiquetas em português, do geral pro específico. No baú, um botão junta as pilhas e põe na ordem por tipo. Na mochila, um botão manda pros baús de perto o que eles já têm, menos a barra e o que está vestido, e diz quanto foi. No PC a tecla é a de girar a construção (R); no controle, a do próximo item (RB). A quest do ogro passa a pedir armadura.
Ler: CONTRATOS §Autoloads, §Inventario, §Despensa.
Teste: `tests/test_etiquetas.gd`, `tests/test_organizar_e_guardar.gd`
Pode mexer: `data/itens.json`, `data/etiquetas.json`, `data/objetivos.json`, `scripts/nucleo/Dados.gd`, `scripts/nucleo/pedidos.gd`, `scripts/itens/inventario.gd`, `scripts/sistemas/despensa.gd`, `scripts/jogador/interacao.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/tamanhos.gd`
Pronto quando: os testes passam, com a soma igual antes e depois; e paridade, caminhos e arrumacao seguem verdes.
Na mão: jogue pedra e madeira num baú, encha a mochila e aperte Guardar nos baús. Abra o baú e aperte Organizar.
Não fazer: filtro, receita ou oficina usando etiqueta; mostrar etiqueta na tela; organizar a mochila.

## Q13 A frase curta não entrega segredo
A frase de cada item diz pra que serve, sem dar o nome de chefe, bicho ou coisa que a pessoa talvez ainda não tenha achado. Item que já leva o nome dele pode.
Teste: `tests/test_ficha.gd`
Pode mexer: `data/itens.json`
Pronto quando: os testes passam.
Na mão: no celular, toque num cristal: a ficha dá a pista, e não a resposta.
Não fazer: mudar receita, quest ou o de onde vem.
