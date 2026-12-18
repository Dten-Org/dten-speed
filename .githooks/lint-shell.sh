#!/usr/bin/env bash
# [[ORQ-12]]
# Arquivo gerado na raiz do workspace por `scripts/gerar-hooks.mjs`.
#   lint-shell.sh [<diretorio do repositorio>]
set -euo pipefail

versao=0.12.0
sha256_linux_x64=11b3672390576d2dc9d7172d52d51a90f917100b07e0f840a1a96bcc6bc9294e

cd "${1:-$(dirname "${BASH_SOURCE[0]}")/..}"

if [ -n "${CI:-}" ]; then
  pasta=$(mktemp -d)
  trap 'rm -rf "$pasta"' EXIT
  curl -fsSL --retry 3 -o "$pasta/shellcheck.tar.gz" \
    "https://github.com/koalaman/shellcheck/releases/download/v$versao/shellcheck-v$versao.linux.x86_64.tar.gz"
  echo "$sha256_linux_x64  $pasta/shellcheck.tar.gz" | sha256sum -c - >/dev/null
  tar -xzf "$pasta/shellcheck.tar.gz" -C "$pasta" --strip-components=1
  PATH="$pasta:$PATH"
fi

command -v shellcheck >/dev/null || {
  echo "shellcheck ausente (brew install shellcheck)" >&2
  exit 2
}

arquivos=()
while IFS= read -r -d '' arquivo; do
  [ -f "$arquivo" ] || continue
  IFS= read -r primeira 2>/dev/null <"$arquivo" || true
  if [[ "${primeira:-}" =~ ^#!.*[/\ ](ba|da)?sh($|\ ) ]]; then
    arquivos+=("$arquivo")
  fi
done < <(git grep -lzIE '^#!.*sh')

if [ "${#arquivos[@]}" -eq 0 ]; then
  echo "nenhum script de shell"
  exit 0
fi
shellcheck --external-sources --source-path=SCRIPTDIR --severity=warning --format=gcc "${arquivos[@]}"
echo "ok (${#arquivos[@]} scripts)"
