#!/bin/bash
# Claude Code status line: context | model | effort | dir | git branch | kv cache | rate limits
input=$(cat)

dir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model=$(echo "$input" | jq -r '.model.display_name // empty')
ctx=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
five=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
week=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

name=$(basename "${dir:-$PWD}")
branch=""
if [ -n "$dir" ] && [ -d "$dir" ]; then
  branch=$(git -C "$dir" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null \
    || git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
fi

size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')
if [ -z "$size" ]; then
  mid=$(echo "$input" | jq -r '.model.id // empty')
  case "$mid" in *"[1m]"*) size=1000000 ;; *) size=200000 ;; esac
fi
if [ "$size" -ge 1000000 ] 2>/dev/null; then
  wsz="$((size / 1000000))M"
else
  wsz="$((size / 1000))k"
fi

# block BG FG TEXT -> text on a 256-color background, padded with a space each side
block() { printf '\033[1;48;5;%s;38;5;%sm %s \033[0m' "$1" "$2" "$3"; }

effort=$(echo "$input" | jq -r '.effort.level // empty')

# fmt N -> 56.9k / 1.2M
fmt() { awk -v n="$1" 'BEGIN{ if(n>=1e6) printf "%.1fM",n/1e6; else if(n>=1e3) printf "%.1fk",n/1e3; else printf "%d",n }'; }
# bar PCT -> 10-cell slide bar
bar() { local f=$(( ($1 + 5) / 10 )) full='█' empty='░' b="" i; [ $f -gt 10 ] && f=10
  for ((i=0;i<10;i++)); do if [ $i -lt $f ]; then b="${b}${full}"; else b="${b}${empty}"; fi; done; printf '%s' "$b"; }

# Order: context | model | effort | folder | branch | kv cache | 5h | 7d
pct=$(printf '%.0f' "${ctx:-0}")
cbar=$(bar "$pct")
# context block background follows usage: green < 50%, gold 50-80%, red > 80%
if [ "$pct" -gt 80 ]; then out=$(block 160 255 "ctx $cbar $pct% of $wsz")
elif [ "$pct" -ge 50 ]; then out=$(block 178 16 "ctx $cbar $pct% of $wsz")
else out=$(block 28 255 "ctx $cbar $pct% of $wsz"); fi

[ -n "$model" ] && out="$out$(block 97 255 "$model")"
[ -n "$effort" ] && out="$out$(block 130 255 "$effort")"
out="$out$(block 24 255 "$name")"
[ -n "$branch" ] && out="$out$(block 30 255 "$branch")"

# KV cache block: hit rate = cache reads / all input tokens of the last request
read -r cin ccr ccw <<<"$(echo "$input" | jq -r '.context_window.current_usage | "\(.input_tokens // 0) \(.cache_read_input_tokens // 0) \(.cache_creation_input_tokens // 0)"' 2>/dev/null)"
ctot=$(( ${cin:-0} + ${ccr:-0} + ${ccw:-0} ))
if [ "$ctot" -gt 0 ]; then
  hit=$(( ccr * 100 / ctot ))
  out="$out$(block 25 255 "kv $hit% $(fmt "$ccr" | sed 's/\.[0-9]//')")"
fi

# Token usage block: cumulative session input/output tokens
read -r tin tout <<<"$(echo "$input" | jq -r '.context_window | "\(.total_input_tokens // 0) \(.total_output_tokens // 0)"' 2>/dev/null)"
if [ "${tin:-0}" -gt 0 ] || [ "${tout:-0}" -gt 0 ]; then
  out="$out$(block 238 255 "tok $(fmt "${tin:-0}") in $(fmt "${tout:-0}") out")"
fi

[ -n "$five" ] && out="$out$(block 94 255 "5h $(printf '%.0f' "$five")%")"
[ -n "$week" ] && out="$out$(block 60 255 "7d $(printf '%.0f' "$week")%")"

printf '%s\n' "$out"
