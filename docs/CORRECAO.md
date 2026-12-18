# Plano de correção

O código até a T4.1 foi marcado como pronto sem conferência. Estes marcos consertam isso antes de seguir pro M5.
Cada item vira tarefa preparada (ver `FLUXO.md`) na hora de fazer.

## C0 Trava
`tools/checar.sh`, runner corrigido, regras novas, progresso honesto.

## C1 Faxina
- Apagar `boneco.gd`, `menu_mundo.gd` e os 5 `scripts/teste_*.gd.uid` órfãos.
- `test_corpo`: o teste que falha anda em Z mas só confere X. Corrigir o teste (modelo forte).
- Enum `Bloco` só em `mundo.gd`, igual ao contrato; hoje há outro em `gerador.gd`, e números soltos em `malha_chunk.gd`.
- `camera` e `ui_load` estão as duas no V; salvar e carregar devem ser F5 e F6.

Pronto quando: `./tools/checar.sh` fica verde.

## C2 Ver e andar
- `visao_mundo.gd`: desenhar a ilha toda (hoje só 16×16) e refazer só o chunk que mudou.
- `camera_rig.gd`: seguir o corpo, 3ª pessoa de verdade, regra única pro mouse.
- Boneco simples, do zero (T2.4).

Pronto quando: dá pra cruzar a ilha andando, nas duas câmeras.

## C3 Mexer
- `mira.gd`: refazer. Hoje anda na diagonal e devolve a última célula, sem checar se é sólida.
- Quebrar e colocar (T3.2): hoje a direção da mira sai sempre zero.
- Objetos do mundo (T3.3), drops e E (T3.4): não existem.

Pronto quando: dá pra cortar uma árvore e pegar a madeira.

## C4 Salvar
- T3.5 inteira: hoje imprime "Jogo salvo!" e não grava nada.

Pronto quando: fechar e abrir mantém blocos, posição, inventário e drops.

## C5 Fabricar
- `Inventario.mover` mistura itens de ids diferentes.
- `Craft.fabricar` ignora a estação, então receita com estação nunca sai.
- Telas e estações (T4.2 a T4.4).

Pronto quando: dá pra fabricar uma ferramenta jogando.

Depois do C5, seguir `ROADMAP.md` a partir do M5.
