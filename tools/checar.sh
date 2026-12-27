#!/bin/bash
# Trava do projeto. Uso:
#   ./tools/checar.sh          compila tudo, roda os testes e abre o jogo
#   ./tools/checar.sh T3.1     o mesmo + confere se só mudou o que a tarefa permite
# Compara com o último commit, e é de lá que saem a tarefa e o progresso. Por isso o
# executor não commita: quem commita é o dono, depois do verde.
set -u
cd "$(dirname "$0")/.." || exit 1

GODOT="${GODOT:-godot}"
TAREFA="${1:-}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
falhas=0

ok() { echo "  ok     $1"; }
ruim() { echo "  FALHOU $1"; falhas=$((falhas + 1)); }

if ! command -v "$GODOT" >/dev/null; then
	echo "Não achei o Godot. Rode com: GODOT=/caminho/do/godot $0"
	exit 1
fi

# Roda o Godot sem janela, em passo fixo (simula 60 fps sem esperar o relógio) e com limite de tempo (laço infinito não trava a checagem).
# Erro de script reprova mesmo quando o Godot sai com código 0. Devolve 1 se reprovou.
rodar() {
	local nome="$1" limite="$2" SAIDA
	SAIDA="$(mktemp "$TMP/XXXXXX")"
	shift 2
	perl -e 'alarm shift; exec @ARGV' "$limite" "$GODOT" --headless --fixed-fps 60 --path . "$@" >"$SAIDA" 2>&1
	local codigo=$?
	if [ "$codigo" -eq 142 ]; then
		ruim "$nome: passou de ${limite}s (laço infinito?)"
	elif [ "$codigo" -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" "$SAIDA"; then
		ruim "$nome"
	else
		ok "$nome"
		return 0
	fi
	grep -E -B2 -A1 "FALHA|SCRIPT ERROR|Parse Error|Failed to load|NAO COMPILA|Testes rodados" "$SAIDA" |
		grep -v '^--$' | head -30 | sed 's/^/         /'
	return 1
}

todas_tarefas() {
	local f
	for f in $(git ls-tree --name-only HEAD docs/tarefas/); do git show "HEAD:$f"; echo; done
}

# Testes de tarefas preparadas e ainda sem [x]: são esperados vermelhos, então não são cobrados.
testes_pendentes() {
	local id teste progresso
	progresso="$(git show HEAD:docs/PROGRESSO.md)"
	todas_tarefas | awk '/^## /{id = $2} /^Teste:/{split($0, p, "`"); print id, p[2]}' |
		while read -r id teste; do
			[ "$id" = "$TAREFA" ] && continue
			echo "$progresso" | grep -qF -- "- [ ] $id " && basename "$teste"
		done
}

conferir_escopo() {
	local bloco permitidos testes mudou arquivo fora=0
	bloco="$(todas_tarefas | awk -v t="$TAREFA" '/^## /{dentro = ($2 == t)} dentro')"
	if [ -z "$bloco" ]; then
		ruim "a tarefa $TAREFA não existe em docs/tarefas/ no último commit"
		return
	fi
	permitidos="$(echo "$bloco" | grep '^Pode mexer:' | grep -o '`[^`]*`' | tr -d '`')"
	testes="$(echo "$bloco" | grep '^Teste:' | grep -o '`[^`]*`' | tr -d '`')"
	if [ -z "$permitidos" ]; then
		ruim "a tarefa $TAREFA não está preparada: falta 'Pode mexer:' (ver docs/FLUXO.md)"
		return
	fi
	for arquivo in $testes; do
		if ! git cat-file -e "HEAD:$arquivo" 2>/dev/null; then
			ruim "o teste $arquivo não está commitado; ele vem antes da implementação"
			fora=1
		fi
	done
	mudou="$( (git -c core.quotePath=false diff --name-only --no-renames HEAD
		git -c core.quotePath=false ls-files --others --exclude-standard) | sort -u)"
	if [ -z "$mudou" ]; then
		ruim "nada mudou desde o último commit (o executor commitou sozinho?)"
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
echo "  último commit: $(git log -1 --format='%h %s')"
[ -n "$TAREFA" ] && conferir_escopo
pendentes="$(testes_pendentes | tr '\n' ',')"
[ -n "$pendentes" ] && echo "  ainda não cobrados: ${pendentes%,}"
rodar "importar" 120 --import || falhas=$((falhas + 1))
# Nada aqui depende do outro, então roda junto. O teste que mede tempo vai sozinho no fim.
pids=""
rodar "compilar todos os scripts" 60 res://tools/compilar.tscn >"$TMP/1" & pids="$pids $!"
rodar "abrir o jogo" 60 --quit-after 120 >"$TMP/2" & pids="$pids $!"
for k in 0 1 2 3 4 5 6 7; do
	rodar "testes, parte $((k + 1)) de 8" "${TEMPO:-180}" res://tests/rodar_testes.tscn -- "--ignorar=$pendentes" "--parte=$k/8" >"$TMP/$((k + 3))" & pids="$pids $!"
done
for pid in $pids; do wait "$pid" || falhas=$((falhas + 1)); done
cat "$TMP"/[1-9] "$TMP/10"
rodar "testes, tempo de montar a ilha" 60 res://tests/rodar_testes.tscn -- "--ignorar=$pendentes" --so=test_visao_mundo.gd || falhas=$((falhas + 1))

echo
if [ "$falhas" -gt 0 ]; then
	echo "VERMELHO: $falhas problema(s). Não faça commit."
	exit 1
fi
echo "VERDE. Agora teste na mão antes do commit."
