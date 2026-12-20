#!/usr/bin/env bash
# Запуск из корня репозитория: bash run.sh 1
set -euo pipefail
export LC_ALL=C.UTF-8 DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
if [[ -r $HOME/.local/share/nlp-tools/env.sh ]]; then
    # shellcheck disable=SC1091
    source "$HOME/.local/share/nlp-tools/env.sh"
fi
usage() {
    echo 'Задачи 1–12 и 17–20: bash run.sh НОМЕР'
    echo 'Задачи 13–16: bash run.sh НОМЕР server или bash run.sh НОМЕР client'
    exit 2
}
[[ ${1:-} =~ ^(0?[1-9]|1[0-9]|20)$ ]] || usage
n=$((10#$1))
role=${2:-}
if (( n >= 13 && n <= 16 )); then
    [[ $# == 2 && ( $role == server || $role == client ) ]] || usage
else
    [[ $# == 1 ]] || usage
fi
root=$(cd -- "$(dirname -- "$0")" && pwd)
printf -v prefix '%02d' "$n"
dirs=("$root/$prefix"-*)
[[ ${#dirs[@]} -eq 1 && -d ${dirs[0]}/src ]] || { echo "Не найдена папка задания $prefix." >&2; exit 1; }
cd "${dirs[0]}"
printf 'Задание %s\n' "${PWD##*/}" >&2

case "$n" in
    1) gnatmake -q -gnat2012 -gnatW8 -gnata src/sleeping_barber.adb
       ./sleeping_barber 3 10 200 ;;
    2) elixir src/pipeline.exs 10 ;;
    3) kotlinc src/ScoreCheck.kt -include-runtime -d scores.jar
       java -jar scores.jar 4 85 90 76 100 0 42 98 ;;
    4) rustc --edition=2021 src/main.rs -o bridge
       ./bridge 5 5 3 100 ;;
    5) runghc src/Main.hs <<< '7 3' ;;
    6) guile --no-auto-compile --r7rs src/partitions.scm <<< '20' ;;
    7) julia src/look_and_say.jl 6 ;;
    8) swipl -q -s src/game.pl -g 'analyze(12, [1,3,4])' -t halt ;;
    9) perl src/log_report.pl server.log ;;
    10) ldc2 src/main.d -of=employees
        ./employees ;;
    11) lua src/hexdump.lua data.bin -o dump.txt ;;
    12) swift src/main.swift <<< '20' ;;
    13) exec escript "src/$role.erl" 5513 ;;
    14) if [[ $role == server ]]; then class=Server; else class=Client; fi
        scalac -encoding UTF-8 "src/$class.scala"
        exec scala "$class" 5514 ;;
    15) if [[ $role == server ]]; then
            exec groovy src/server.groovy 5515 java kotlin scala
        else
            exec groovy src/client.groovy 5515
        fi ;;
    16) if [[ $role == server ]]; then
            exec ruby src/server.rb 5516 0.2
        else
            exec ruby src/client.rb 127.0.0.1 5516
        fi ;;
    17) dotnet fsi src/vcard_to_csv.fsx && cat contacts.csv ;;
    18) ocaml src/tsv_to_md.ml && cat data.md ;;
    19) clojure src/m3u_to_pls.clj && cat playlist.pls ;;
    20) nim c -r --hints:off src/pbm_ascii.nim 2 ;;
esac
