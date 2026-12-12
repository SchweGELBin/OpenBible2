#!/usr/bin/env nix-shell
#!nix-shell -p bash -i bash

WORKDIR=$(dirname "$0")
cd "$WORKDIR" || exit

for file in ../docs/README*.md; do
  [[ -f "$file" ]] || continue
  tmp=$(mktemp) || exit
  awk '
    /^<!-- Metadata / {
      path = $0
      sub(/^<!-- Metadata /, "", path)
      sub(/ -->$/, "", path)

      print
      while ((getline line < path) > 0)
        print line
      close(path)

      replacing = 1
      next
    }

    replacing && /^<!-- EOF -->$/ {
      replacing = 0
      print
      next
    }
    !replacing { print }
  ' "$file" > "$tmp" && mv "$tmp" "$file"
done
