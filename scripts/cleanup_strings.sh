#!/usr/bin/env nix-shell
#!nix-shell -p bash -i bash

WORKDIR=$(dirname "$0")
RESPATH=../shared/src/commonMain/composeResources

cd "$WORKDIR" || exit

for file in "$RESPATH"/values*/strings.xml; do
  [[ -f "$file" ]] || continue
  strings=$(grep -E '^    <string name="[^"]+">.+</string>$' "$file")
  non_translatable=''
  if [[ "$file" == "$RESPATH/values/strings.xml" ]]; then
    non_translatable=$(grep -E '^    <string name="[^"]+" translatable="false">.+</string>$' "$file")
  fi
  {
    echo '<?xml version="1.0" encoding="utf-8"?>'
    echo '<resources>'
    sort -t '"' -k2,2 <<< "$strings"
    [[ -n "$non_translatable" ]] && sort -t '"' -k2,2 <<< "$non_translatable"
    echo '</resources>'
  } > "$file"
done
