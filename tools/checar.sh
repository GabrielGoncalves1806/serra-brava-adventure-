#!/bin/bash
# Trava do projeto. Uso:
#   ./tools/checar.sh          compila tudo, roda os testes e abre o jogo
#   ./tools/checar.sh T3.1     o mesmo + confere se a branch só mexeu no que a tarefa permite
# BASE (padrão: main) é de onde saem a tarefa e os testes: mudar isso na branch não adianta.
set -u
cd "$(dirname "$0")/.." || exit 1

GODOT="${GODOT:-godot}"
BASE="${BASE:-main}"
TAREFA="${1:-}"
SAIDA="$(mktemp)"
trap 'rm -f "$SAIDA"' EXIT
falhas=0

ok() { echo "  ok     $1"; }
ruim() { echo "  FALHOU $1"; falhas=$((falhas + 1)); }

if ! command -v "$GODOT" >/dev/null; then
	echo "Não achei o Godot. Rode com: GODOT=/caminho/do/godot $0"
	exit 1
fi

# Roda o Godot sem janela, com limite de tempo (laço infinito não trava a checagem).
# Erro de script reprova mesmo quando o Godot sai com código 0.
rodar() {
	local nome="$1" limite="$2"
	shift 2
	perl -e 'alarm shift; exec @ARGV' "$limite" "$GODOT" --headless --path . "$@" >"$SAIDA" 2>&1
	local codigo=$?
	if [ "$codigo" -eq 142 ]; then
		ruim "$nome: passou de ${limite}s (laço infinito?)"
	elif [ "$codigo" -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$SAIDA"; then
		ruim "$nome"
	else
		ok "$nome"
		return
	fi
	grep -E -A1 "FALHA|SCRIPT ERROR|Parse Error|Failed to load|NAO COMPILA|Testes rodados" "$SAIDA" |
		grep -v '^--$' | head -30 | sed 's/^/         /'
}

conferir_escopo() {
	local bloco permitidos testes mudou arquivo fora=0
	if [ "$(git branch --show-current)" = "$BASE" ]; then
		ruim "você está na $BASE; a tarefa precisa de branch própria (git checkout -b tarefa/$TAREFA)"
		return
	fi
	bloco="$(for f in $(git ls-tree --name-only "$BASE" docs/tarefas/); do git show "$BASE:$f"; echo; done |
		awk -v t="$TAREFA" '/^## /{dentro = ($2 == t)} dentro')"
	if [ -z "$bloco" ]; then
		ruim "a tarefa $TAREFA não existe em docs/tarefas/ na $BASE"
		return
	fi
	permitidos="$(echo "$bloco" | grep '^Pode mexer:' | grep -o '`[^`]*`' | tr -d '`')"
	testes="$(echo "$bloco" | grep '^Teste:' | grep -o '`[^`]*`' | tr -d '`')"
	if [ -z "$permitidos" ] || [ -z "$testes" ]; then
		ruim "a tarefa $TAREFA não está preparada: falta 'Teste:' ou 'Pode mexer:' (ver docs/FLUXO.md)"
		return
	fi
	for arquivo in $testes; do
		if ! git cat-file -e "$BASE:$arquivo" 2>/dev/null; then
			ruim "o teste $arquivo não existe na $BASE; ele vem antes da implementação"
			fora=1
		fi
	done
	mudou="$( (git -c core.quotePath=false diff --name-only --no-renames "$(git merge-base "$BASE" HEAD)"
		git -c core.quotePath=false ls-files --others --exclude-standard) | sort -u)"
	if [ -z "$mudou" ]; then
		ruim "nenhum arquivo mudou em relação à $BASE"
		return
	fi
	while IFS= read -r arquivo; do
		if ! echo "$permitidos" | grep -qxF -- "$arquivo"; then
			ruim "mexeu fora da tarefa: $arquivo"
			fora=1
		fi
	done <<<"$mudou"
	[ "$fora" -eq 0 ] && ok "só mexeu no permitido"
}

echo "Checando${TAREFA:+ $TAREFA}..."
[ -n "$TAREFA" ] && conferir_escopo
rodar "importar" 120 --import
rodar "compilar todos os scripts" 60 res://tools/compilar.tscn
rodar "testes" 120 res://tests/rodar_testes.tscn
rodar "abrir o jogo" 60 --quit-after 120

echo
if [ "$falhas" -gt 0 ]; then
	echo "VERMELHO: $falhas problema(s). Não faça merge."
	exit 1
fi
echo "VERDE. Agora teste na mão antes do merge."
