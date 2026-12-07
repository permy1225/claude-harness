#!/usr/bin/env bash
# Claude Code statusLine:
#   dir branch │ model · effort │ ctx bar │ +added -removed │ 5h usage
# stdin に Claude Code のセッション JSON が渡される。

# mise で入れた jq を絶対パスで呼ぶ。`command -v` は WSL だと
# PATH 上の /mnt/c/... を探索して ~100ms かかるので使わない
# Windows ネイティブ（Git Bash）では mise の shim が %LOCALAPPDATA%\mise\shims\jq.exe にある
JQ="$HOME/.local/share/mise/shims/jq"
[ -x "$JQ" ] || JQ="$HOME/AppData/Local/mise/shims/jq.exe"

RESET=$'\033[0m'
BOLD_BLUE=$'\033[1;34m'
CYAN=$'\033[36m'
MAGENTA=$'\033[35m'
DIM=$'\033[2m'
BLUE=$'\033[34m'
YELLOW=$'\033[33m'
ORANGE=$'\033[1;38;5;208m'
SEP=" ${DIM}│${RESET} "
BAR_WIDTH=10

# jq は 1 回だけ呼び、必要な値を US (\x1f) 区切りでまとめて取り出す。
# タブは IFS の「空白類」扱いで連続すると 1 つに潰れ、空フィールドで値がずれるため使わない
IFS=$'\x1f' read -r cwd model effort pct added removed rl5 rl5_reset < <(
  "$JQ" -rb '[
    (.workspace.current_dir // .cwd // ""),
    (.model.display_name // ""),
    (.effort.level // ""),
    (.context_window.used_percentage // ""),
    (.cost.total_lines_added // ""),
    (.cost.total_lines_removed // ""),
    (.rate_limits.five_hour.used_percentage // ""),
    (.rate_limits.five_hour.resets_at // "")
  ] | map(tostring) | join("\u001f")' 2>/dev/null
)
[ -z "$cwd" ] && cwd=$PWD
# Windows ネイティブでは cwd が C:\... で渡されるので、~ に短縮できるよう POSIX パスに直す
[[ $cwd == [A-Za-z]:* ]] && command -v cygpath >/dev/null && cwd=$(cygpath -u "$cwd")

# 使用率 (0-100) → 色。dark-daltonized テーマに合わせ、赤/緑ではなく 青→黄→橙
level_color() {
  if   (( $1 >= 75 )); then printf '%s' "$ORANGE"
  elif (( $1 >= 50 )); then printf '%s' "$YELLOW"
  else                      printf '%s' "$BLUE"
  fi
}

# --- ディレクトリ（$HOME は ~ に短縮） ---
dir=$cwd
[[ $dir == "$HOME" || $dir == "$HOME"/* ]] && dir="~${dir#"$HOME"}"
out="${BOLD_BLUE}${dir}${RESET}"

# --- git ブランチ（追跡ファイルに変更があれば *） ---
# untracked を数えると ~ のような巨大ディレクトリで遅いので除外し、timeout も付ける
if branch=$(timeout 0.5 git -C "$cwd" branch --show-current 2>/dev/null) && [ -n "$branch" ]; then
  if [ -n "$(timeout 0.5 git -C "$cwd" status --porcelain --untracked-files=no 2>/dev/null)" ]; then
    branch+="*"
  fi
  out+=" ${MAGENTA}${branch}${RESET}"
fi

# --- モデル + effort ---
# effort.level は low/medium/high/xhigh/max。effort 非対応モデルではフィールド自体が無い
if [ -n "$model" ]; then
  out+="${SEP}${CYAN}${model}${RESET}"
  [ -n "$effort" ] && out+=" ${DIM}·${RESET} ${CYAN}${effort}${RESET}"
fi

# --- コンテキスト使用率バー ---
if [ -n "$pct" ]; then
  p=$(printf '%.0f' "$pct")
  (( p < 0 )) && p=0
  (( p > 100 )) && p=100
  filled=$(( (p * BAR_WIDTH + 50) / 100 ))
  # GNU tr はバイト単位で置換するため、マルチバイト文字の █ は使えない。ループで組み立てる
  bar=""
  for ((i = 0; i < BAR_WIDTH; i++)); do
    (( i < filled )) && bar+="█" || bar+="░"
  done
  out+="${SEP}$(level_color "$p")${bar} ${p}%${RESET}"
else
  out+="${SEP}${DIM}ctx --${RESET}"
fi

# --- 変更行数（どちらも 0 なら出さない） ---
if [[ -n $added && -n $removed ]] && (( added + removed > 0 )); then
  out+="${SEP}${BLUE}+${added}${RESET} ${YELLOW}-${removed}${RESET}"
fi

# --- 5 時間枠の使用率（Pro/Max のみ。初回応答までは無い） ---
# 50% を超えたらリセットまでの残り時間も出す。EPOCHSECONDS は bash 組み込みなので date を呼ばない
if [ -n "$rl5" ]; then
  r=$(printf '%.0f' "$rl5")
  seg="$(level_color "$r")5h ${r}%"
  if (( r >= 50 )) && [ -n "$rl5_reset" ]; then
    left=$(( ${rl5_reset%.*} - EPOCHSECONDS ))
    if (( left > 0 )); then
      seg+=" ${DIM}↻$(( left / 3600 ))h$(printf '%02d' $(( left % 3600 / 60 )))m"
    fi
  fi
  out+="${SEP}${seg}${RESET}"
fi

printf '%s' "$out"
