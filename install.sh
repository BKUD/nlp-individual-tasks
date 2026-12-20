#!/usr/bin/env bash
# Ubuntu в WSL 2. Запускать обычным пользователем: bash install.sh
set -Eeuo pipefail
export LC_ALL=C.UTF-8
here=$(cd -- "$(dirname -- "$0")" && pwd)
root="$HOME/.local/share/nlp-tools"
cache="$HOME/.cache/nlp-tools"
mode=${1:-all}
fail() { printf 'Ошибка. %s\n' "$*" >&2; exit 1; }
trap 'printf "Сбой на строке %d. Исправьте причину и повторите установку.\n" "$LINENO" >&2' ERR

if [[ $mode == --help ]]; then
    echo 'bash install.sh                установка и проверка всех языков'
    echo 'bash install.sh --local-only   только пять локальных инструментов без APT'
    exit 0
fi
[[ $# -le 1 && ( $mode == all || $mode == --local-only ) ]] || fail 'Используйте bash install.sh --help'
(( EUID != 0 )) || fail 'Запустите bash install.sh без sudo. Скрипт сам вызовет sudo для APT.'
[[ $(uname -sm) == 'Linux x86_64' ]] || fail 'Нужна Ubuntu для x86-64. В Windows откройте Ubuntu через WSL 2.'

if [[ $mode == all ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    [[ $ID == ubuntu && ( $VERSION_ID == 24.04 || $VERSION_ID == 26.04 ) ]] ||
        fail 'Нужна Ubuntu 24.04 или 26.04 LTS. В PowerShell доступна команда wsl --install -d Ubuntu-24.04'
    echo 'Установка пакетов Ubuntu и инструментов для 20 языков. Рекомендуется 15 ГБ свободного места.'
    sudo apt-get update
    if ! apt-cache show gnat >/dev/null 2>&1; then
        sudo apt-get install -y --no-remove software-properties-common
        sudo add-apt-repository --yes universe
        sudo apt-get update
    fi
    packages=(
        build-essential git unzip xz-utils ca-certificates curl
        gnat elixir erlang-base erlang-dev openjdk-21-jdk-headless rustc ghc
        guile-3.0 swi-prolog-nox perl ldc lua5.4 ruby dotnet-sdk-10.0 ocaml clojure nim
        libncurses6 libsqlite3-0 libcurl4t64 libxml2-dev libedit2 libatomic1
        libicu-dev zlib1g-dev libzstd-dev libuuid1
    )
    sudo apt-get install -y --no-remove --no-install-recommends "${packages[@]}"
fi

for cmd in curl unzip tar sha256sum java; do
    command -v "$cmd" >/dev/null || fail "Не найдена команда $cmd."
done
mkdir -p "$root/bin" "$cache"
work=$(mktemp -d "$root/.install.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT

# Сначала проверяем SHA-256, только затем распаковываем архивы.
fetch() {
    local url=$1 file=$2 hash=$3
    if [[ ! -f $file ]] || ! echo "$hash  $file" | sha256sum -c --status -; then
        printf 'Загрузка %s\n' "${file##*/}"
        curl --fail --location --show-error --progress-bar --proto '=https' --proto-redir '=https' \
            --connect-timeout 30 --retry 3 "$url" -o "$file.part"
        echo "$hash  $file.part" | sha256sum -c --status - || fail "Не совпала контрольная сумма ${file##*/}."
        mv -f -- "$file.part" "$file"
    fi
}

install_archive() {
    local name=$1 url=$2 hash=$3 exe=$4
    local archive="$cache/${url##*/}" dst="$root/$name"
    if [[ -x $dst/$exe && -e $dst/.nlp-installed ]]; then
        echo "$name уже установлен."
        return
    fi
    [[ ! -e $dst ]] || fail "Проверьте содержимое $dst. Установщик не перезаписывает этот каталог."
    fetch "$url" "$archive" "$hash"
    mkdir "$work/$name"
    if [[ $archive == *.zip ]]; then
        unzip -q "$archive" -d "$work/$name"
    else
        tar -xzf "$archive" --strip-components=1 -C "$work/$name"
    fi
    [[ -x $work/$name/$exe ]] || fail "В архиве отсутствует $exe."
    touch "$work/$name/.nlp-installed"
    mv -T -- "$work/$name" "$dst"
    rm -f -- "$archive"
}

install_archive kotlin-2.1.21 \
  https://github.com/JetBrains/kotlin/releases/download/v2.1.21/kotlin-compiler-2.1.21.zip \
  1ba08a8b45da99339a0601134cc037b54cf85e9bc0edbe76dcbd27c2d684a977 kotlinc/bin/kotlinc
install_archive julia-1.10.14 \
  https://julialang-s3.julialang.org/bin/linux/x64/1.10/julia-1.10.14-linux-x86_64.tar.gz \
  6fd79bad660a4e34205da931bdd3afc6d86613a8189b76acecb26e6f06a67386 bin/julia
install_archive swift-6.2.3 \
  https://download.swift.org/swift-6.2.3-release/ubuntu2404/swift-6.2.3-RELEASE/swift-6.2.3-RELEASE-ubuntu24.04.tar.gz \
  3e0b8eaf9210131a1756e6a1a9e9103bac83609a0ae604d6f2e791053f98f115 usr/bin/swift

repo=https://repo.maven.apache.org/maven2
mkdir -p "$root/jvm"
jar() {
    local path=$1 name=$2 hash=$3
    fetch "$repo/$path/$name" "$root/jvm/$name" "$hash"
}
jar org/scala-lang/scala-compiler/2.13.16 scala-compiler-2.13.16.jar f59982714591e321ba9c087af2c8666e2f5fb92b11a0cef72c2c5e9b342152d3
jar org/scala-lang/scala-library/2.13.16 scala-library-2.13.16.jar 1ebb2b6f9e4eb4022497c19b1e1e825019c08514f962aaac197145f88ed730f1
jar org/scala-lang/scala-reflect/2.13.16 scala-reflect-2.13.16.jar fb49ccd9cac7464486ab993cda20a3c1569d8ef26f052e897577ad2a4970fb1d
jar org/apache/groovy/groovy/4.0.26 groovy-4.0.26.jar ae3196ed31fa11e8506f9c40a6b34fdaff06a8eeda78a8a6ebaeb1a2a0ad35dc

# В PATH попадут только команды для заданий. Системные файлы не заменяются.
cat > "$work/launcher" <<'LAUNCH'
#!/usr/bin/env bash
set -eu
base="$HOME/.local/share/nlp-tools"
tool=${0##*/}
case $tool in
    julia) exec "$base/julia-1.10.14/bin/julia" "$@" ;;
    swift|swiftc) exec "$base/swift-6.2.3/usr/bin/$tool" "$@" ;;
esac
jdk=/usr/lib/jvm/java-21-openjdk-amd64
if [[ -x $jdk/bin/java ]]; then
    export JAVA_HOME=$jdk
    export PATH="$jdk/bin:$PATH"
fi
lib="$base/jvm"
cp="$lib/scala-compiler-2.13.16.jar:$lib/scala-library-2.13.16.jar:$lib/scala-reflect-2.13.16.jar:."
case $tool in
    kotlin|kotlinc) exec "$base/kotlin-2.1.21/kotlinc/bin/$tool" "$@" ;;
    scala) exec java -cp "$cp" scala.tools.nsc.MainGenericRunner -usejavacp "$@" ;;
    scalac) exec java -cp "$cp" scala.tools.nsc.Main -usejavacp "$@" ;;
    groovy) exec java -cp "$lib/groovy-4.0.26.jar" groovy.ui.GroovyMain "$@" ;;
esac
LAUNCH
for tool in julia swift swiftc kotlin kotlinc scala scalac groovy; do
    install -m 755 "$work/launcher" "$root/bin/$tool"
done
cat > "$root/env.sh" <<'ENV'
case ":$PATH:" in
    *":$HOME/.local/share/nlp-tools/bin:"*) ;;
    *) export PATH="$HOME/.local/share/nlp-tools/bin:$PATH" ;;
esac
ENV
# shellcheck disable=SC2016
line='if [ -r "$HOME/.local/share/nlp-tools/env.sh" ]; then . "$HOME/.local/share/nlp-tools/env.sh"; fi'
if ! grep -Fqx "$line" "$HOME/.bashrc" 2>/dev/null; then
    printf '\n# nlp-individual-tasks\n%s\n' "$line" >> "$HOME/.bashrc"
fi
echo 'Откройте новый терминал Ubuntu или выполните source ~/.local/share/nlp-tools/env.sh'
if [[ $mode == all && -f $here/check.sh ]]; then
    bash "$here/check.sh"
else
    echo 'Для проверки выполните bash check.sh из папки со скриптами.'
fi
