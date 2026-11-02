#!/usr/bin/env sh

# Lists user-defined fish abbreviations (config.fish) and autoloaded
# functions that carry a --description (functions without one are treated
# as internal/hook functions, e.g. fish_prompt, and skipped).
# Output: one "type<TAB>name<TAB>text" line per entry.

grep -oP '^\s*abbr\s+\K.*' ~/.config/fish/config.fish | while IFS= read -r line; do
    name="${line%% *}"
    expansion="${line#* }"
    expansion=$(printf '%s' "$expansion" | sed -E "s/^[\"']//; s/[\"']\$//")
    printf 'abbr\t%s\t%s\n' "$name" "$expansion"
done

for f in ~/.config/fish/functions/*.fish; do
    name=$(basename "$f" .fish)
    desc=$(grep -m1 -oP "description[[:space:]]+['\"]\K[^'\"]*" "$f")
    [ -n "$desc" ] && printf 'function\t%s\t%s\n' "$name" "$desc"
done
