#!/usr/bin/env bash
set -eu

cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work" TMPDIR="$work/tmp"
mkdir "$TMPDIR"
fonts="$HOME/.local/share/fonts"

curl() {
  if [[ "$scenario" == http && "$1" == -*f* ]]; then
    return 22
  fi
  echo '"browser_download_url": "https://example.invalid/fonts.zip"' > "$4"
}

unzip() {
  local member="Mono.ttf"
  if [[ "$scenario" == otf ]]; then member="Mono.otf"; fi
  if [[ "$scenario" == noop ]]; then member="Missing.ttf"; fi
  if [[ "$1" == -Z1 ]]; then
    if [[ "$scenario" != fontless ]]; then
      echo "$member"
    fi
    echo README.txt
    return
  fi
  if [[ "$scenario" == extraction ]]; then
    echo "Extraction failed" >&2
    return 9
  fi
  if [[ "$scenario" == noop ]]; then return 0; fi
  touch "$4/README.txt"
  if [[ "$scenario" != fontless ]]; then
    touch "$4/$member"
  fi
}

fc-cache() {
  touch "$work/cache-called"
}

# Leave previously installed fonts in place for the fontless archive.
for scenario in ttf otf fontless extraction noop http; do
  rm -f "$work/cache-called"
  status=0
  output=$(source ./install_manual.sh 2>&1) || status=$?
  [[ -z "$(find "$TMPDIR" -type f -print)" ]]
  case "$scenario" in
    ttf|otf)
      [[ $status == 0 && -f "$fonts/Mono.$scenario" ]]
      [[ -f "$work/cache-called" && "$output" == *"Fonts have been installed"* ]]
      continue
      ;;
    fontless) [[ "$output" == *"Unable to find fonts"* ]] ;;
    extraction) [[ "$output" == *"Extraction failed"* ]] ;;
    noop) [[ "$output" == *"Font was not extracted"* ]] ;;
    http) [[ "$output" == *"Unable to download"* ]] ;;
  esac
  [[ $status != 0 && "$output" != *"Fonts have been installed"* ]]
  [[ ! -e "$work/cache-called" ]]
done
