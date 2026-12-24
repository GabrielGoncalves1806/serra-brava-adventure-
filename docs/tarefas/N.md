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
