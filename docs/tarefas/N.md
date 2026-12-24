# N – Visão de cima e M5 (Viver)

Números da POC conferidos em `referencia/poc.html` (fauna: linhas 480 a 512 e 1055 a 1112).

## N1 Três visões
Decisão do dono: manter 1ª e 3ª pessoa como no Minecraft e somar a visão de cima.
Teste: `tests/test_camera.gd`
Pode mexer: `scripts/jogador/camera_rig.gd`, `scripts/jogador/jogador.gd`, `scripts/ui/barra.gd`
Fazer: V troca 1ª → 3ª → de cima. Na 3ª, o mouse gira a câmera e a mira é no centro da tela (3 a 12 m). De cima: ângulo fixo, cursor solto, 12 a 44 m, e o botão do meio só gira pros lados. Shift+scroll aproxima nas duas.
Na mão: bata, construa e plante nas três visões; feche e abra o jogo em cada uma.
Não fazer: opções de sensibilidade, árvore transparente.

## N2 Relógio
Teste: `tests/test_relogio.gd`
Pode mexer: `scripts/sistemas/relogio.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/barra.gd`
Fazer: `Relogio.dia()`, `Relogio.e_noite()` (de `noite_de` a `noite_ate`) e `Relogio.periodo()`. Na virada, emite `dia_mudou` e avisa "Amanheceu. Dia N". Na tela, "Dia 3 · Entardecer". Carregar um save não avisa nada.
Na mão: passe um dia inteiro olhando o canto da tela.
Não fazer: dormir, mudar a duração do dia.

## N3 Animais e combate
Teste: `tests/test_animais.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/status.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/lascas.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/principal.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/contorno.gd`, `scripts/ui/barra.gd`, `assets/modelos/coelho.glb`, `assets/modelos/coelho.glb.import`, `referencia/modelos/coelho.json`, `assets/modelos/cervo.glb`, `assets/modelos/cervo.glb.import`, `referencia/modelos/cervo.json`, `assets/modelos/javali.glb`, `assets/modelos/javali.glb.import`, `referencia/modelos/javali.json`
Fazer:
- Coelho (vida 2), cervo (3) e javali (7), em bando com líder. Pastam e passeiam. Coelho e cervo fogem a menos de 5,8 m e o susto passa pro bando.
- Javali ignora o jogador até apanhar. Aí investe por 12 s: 7 de dano a cada 1,4 s.
- Dano em bicho: lança 4 (alcance 3,1 m), ferramenta `1 + tier × 0,5` (2,3 m), mão 1. Metade se o fôlego acabou.
- Soltam carne: cervo 2, os outros 1.
- Nascem de 10 a 32 m do jogador, em terra, longe de fogueira. No máximo 10. Somem além de 45 m. Não entram no save.
- Tomar dano pisca a tela de vermelho.
Na mão: cace com a lança e com a mão; provoque um javali; asse a carne.
Não fazer: lobo, fome de animal, reprodução.

## N4 Lobos
Teste: `tests/test_lobos.gd`
Pode mexer: `scripts/sistemas/lobo.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/animal.gd`, `scripts/mundo/lascas.gd`, `assets/modelos/lobo.glb`, `assets/modelos/lobo.glb.import`, `referencia/modelos/lobo.json`
Fazer: só de noite, um a cada 6 s, no máximo `1 + dia` e nunca mais que 6. Vida 8. Caçam coelho e cervo a até 15 m; sem presa, vão atrás do jogador: 9 de dano a cada 1,3 s. Fogem de fogueira a 5,8 m e a contornam. De dia fogem e somem.
Pronto quando: com fogueira, lobo nunca fica a menos de 5 m dela.
Na mão: passe uma noite sem fogueira e outra do lado dela.
Não fazer: som, uivo, lobo quebrando cerca.

## N5 Desmaio com consequência
Teste: `tests/test_desmaio.gd`
Pode mexer: `scripts/jogador/jogador.gd`
Fazer: ao desmaiar, metade de cada pilha (arredondada pra baixo) cai onde o jogador estava. Ferramenta nunca cai. O que caiu fica no chão e no save até alguém buscar.
Na mão: morra pra um lobo, volte e pegue tudo.
Não fazer: tela de morte, marcador no mapa.

## N6 Tocha
Teste: `tests/test_dados.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `scripts/ui/mochila.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/sistemas/fogo.gd`, `assets/icones/tocha.png`, `assets/icones/tocha.png.import`, `assets/modelos/tocha.glb`, `assets/modelos/tocha.glb.import`, `referencia/modelos/tocha.json`
Fazer: 1 graveto e 1 cipó fazem 2 tochas, sem estação. Na mão, ilumina 11 m em volta, nas três visões.
Na mão: ande de noite com e sem ela.
Não fazer: fincar no chão, apagar com o tempo, espantar lobo.
