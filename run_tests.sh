#!/usr/bin/env bash
# Roda os testes sem tela. Uso: ./run_tests.sh [arquivo de teste, ex.: test_combat.gd]
# Outra instalação da Godot: GODOT=/caminho/godot ./run_tests.sh
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-/c/Program Files (x86)/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe}"
"$GODOT" --headless --path . --import >/dev/null 2>&1 # atualiza o cache de class_name
args=(-gdir=res://tests -ginclude_subdirs -gexit)
[ -n "$1" ] && args+=("-gselect=$1")
out=$(timeout 180 "$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd "${args[@]}" 2>&1)
code=$?
echo "$out"
# O GUT ignora scripts que não compilam e sai com 0: isso conta como falha.
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load script" <<<"$out"; then exit 1; fi
grep -qE "Passing Tests +[1-9]" <<<"$out" || exit 1
exit $code
