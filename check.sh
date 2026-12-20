#!/usr/bin/env bash
# Самостоятельная проверка инструментов. Установка и права sudo не нужны.
set -eu
export LC_ALL=C.UTF-8 DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
if [[ -r $HOME/.local/share/nlp-tools/env.sh ]]; then
    # shellcheck disable=SC1091
    source "$HOME/.local/share/nlp-tools/env.sh"
fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
total=0
passed=0
declare -a failed=()

# Каждый тест запускается отдельно. Отказ одного языка не прерывает остальные.
probe() {
    local name=$1 tools=$2 command=$3 tool
    total=$((total + 1))
    printf '%02d  %-12s ' "$total" "$name"
    for tool in $tools; do
        if ! command -v "$tool" >/dev/null; then
            echo "НЕТ КОМАНДЫ  $tool"
            failed+=("$name")
            return
        fi
    done
    if timeout -k 5s 120s bash -eo pipefail -c "$command" >out.log 2>err.log &&
        [[ $(tr -d '\r' < out.log) == 42 ]]; then
        echo 'OK'
        passed=$((passed + 1))
    else
        echo 'ОШИБКА  Ожидался результат 42. Лимит времени 120 секунд.'
        head -n 8 err.log
        head -n 3 out.log
        failed+=("$name")
    fi
}

cat > demo.adb <<'EOF'
with Ada.Text_IO;
procedure Demo is
begin
   Ada.Text_IO.Put_Line ("42");
end Demo;
EOF
probe Ada gnatmake 'gnatmake -q -gnat2012 -gnatW8 demo.adb && ./demo'

echo 'IO.puts(Enum.sum(1..41//40))' > demo.exs
probe Elixir elixir 'elixir demo.exs'

echo 'fun main() { println(6 * 7) }' > Demo.kt
probe Kotlin 'kotlinc java' 'kotlinc Demo.kt -include-runtime -d demo.jar && java -jar demo.jar'

echo 'fn main() { println!("{}", 6 * 7); }' > demo.rs
probe Rust rustc 'rustc --edition=2021 demo.rs -o demo-rs && ./demo-rs'

echo 'main = print (6 * 7)' > Demo.hs
probe Haskell runghc 'runghc Demo.hs'

echo '(import (scheme base) (scheme write)) (display (* 6 7)) (newline)' > demo.scm
probe Scheme guile 'guile --no-auto-compile --r7rs demo.scm'

echo 'println(6 * 7)' > demo.jl
probe Julia julia 'julia --startup-file=no demo.jl'

echo ':- table answer/1.
answer(N) :- N is 6*7.' > demo.pl
probe Prolog swipl 'swipl -q -s demo.pl -g "answer(N),writeln(N)" -t halt'

echo 'use Encode; print 6 * 7;' > demo.perl
probe Perl perl 'perl demo.perl'

echo 'import std.stdio; void main() { writeln(6 * 7); }' > demo.d
probe D ldc2 'ldc2 demo.d -of=demo-d && ./demo-d'

echo 'print(6 * 7)' > demo.lua
probe Lua lua 'lua demo.lua'

echo 'import Foundation
print(String(6 * 7).trimmingCharacters(in: .whitespaces))' > demo.swift
probe Swift swift 'swift demo.swift'

echo '%% -*- erlang -*-
-module(test).
-export([main/1]).
main(_) -> io:format("~B~n", [6 * 7]).' > test.erl
probe Erlang escript 'escript test.erl'

echo 'object Test { def main(args: Array[String]): Unit = println(6 * 7) }' > Test.scala
probe Scala 'scalac scala' 'scalac Test.scala && scala Test'

echo 'println(6 * 7)' > demo.groovy
probe Groovy groovy 'groovy demo.groovy'

echo 'require "socket"; puts 6 * 7' > demo.rb
probe Ruby ruby 'ruby demo.rb'

echo 'printfn "%d" (6 * 7)' > demo.fsx
probe 'F#' dotnet 'dotnet fsi --exec demo.fsx </dev/null'

echo 'let () = In_channel.with_open_bin "demo.ml" (fun _ -> print_int (6 * 7))' > demo.ml
probe OCaml ocaml 'ocaml demo.ml'

echo '(require (quote clojure.string)) (println (* 6 7))' > demo.clj
probe Clojure clojure 'clojure demo.clj'

echo 'import std/strutils
echo parseInt("6") * 7' > demo.nim
probe Nim nim 'nim c -r --nimcache:nimcache --hints:off -o:demo-nim demo.nim'

printf '\nПройдено %d из %d проверок.\n' "$passed" "$total"
if (( passed != total )); then
    echo "Проверьте инструменты для языков: ${failed[*]}"
    exit 1
fi
echo 'Все 20 тестовых программ успешно запущены.'
