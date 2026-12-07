#!/usr/bin/env bash
# Claude Code subagentStatusLine
#   ● Explore  ラベル…  opus 5.5·low  ▁▂▅▇▃  12.3k 6%  1m23s
# stdin: {columns, tasks:[{id, agentType, status, label, model, effort,
#          tokenCount, tokenSamples, contextWindowSize, startTime, ...}]}
# stdout: 1 行 1 JSON {"id": ..., "content": ...}
# 全行を jq 1 プロセスで処理する（refresh tick ごとに呼ばれるため）

# Windows ネイティブ（Git Bash）では mise の shim が %LOCALAPPDATA%\mise\shims\jq.exe にある
JQ="$HOME/.local/share/mise/shims/jq"
[ -x "$JQ" ] || JQ="$HOME/AppData/Local/mise/shims/jq.exe"

exec "$JQ" -bc '
  def esc(c): "\u001b[" + c + "m";
  def paint(c; s): esc(c) + s + esc("0");

  # 表示幅: CJK など U+1100 以上を全角 (2) とみなす簡易版
  def width: explode | map(if . >= 4352 then 2 else 1 end) | add // 0;
  # 表示幅 w に収まるよう切り詰め、はみ出したら … を付ける
  def fit(w):
    if w <= 0 then ""
    elif width <= w then .
    else (explode | reduce .[] as $c ({s: [], n: 0};
            if .n + (if $c >= 4352 then 2 else 1 end) <= w - 1
            then .s += [$c] | .n += (if $c >= 4352 then 2 else 1 end)
            else . end)
          | .s | implode) + "…"
    end;

  def kfmt: if . >= 1000000 then "\(. / 100000 | floor / 10)M"
            elif . >= 1000 then "\(. / 100 | floor / 10)k"
            else tostring end;

  def dur: (. / 1000 | floor) as $s
    | if $s >= 3600 then "\($s / 3600 | floor)h\($s % 3600 / 60 | floor | tostring | if length < 2 then "0" + . else . end)m"
      elif $s >= 60 then "\($s / 60 | floor)m\($s % 60 | tostring | if length < 2 then "0" + . else . end)s"
      else "\($s)s" end;

  # claude-opus-5-5 → opus 5.5 / claude-haiku-4-5-20251001 → haiku 4.5
  def short_model:
    sub("^claude-"; "") | sub("-[0-9]{8}$"; "")
    | sub("-(?<a>[0-9]+)-(?<b>[0-9]+)$"; " \(.a).\(.b)");

  # tokenSamples の「増分」を sparkline に。累計ではなく勢い（作業中か停滞か）を見せる
  def spark:
    if length < 2 then ""
    else [range(1; length) as $i | (.[$i] - .[$i - 1]) | if . < 0 then 0 else . end] as $d
      | ($d | max) as $m
      | $d | map(if $m == 0 then "▁"
                 else "▁▂▃▄▅▆▇█"[(. / $m * 7 | round):][:1] end) | join("")
    end;

  # 使用率 → 色（メインの statusLine と同じ 青→黄→橙、daltonized 配慮）
  def level(p): if p >= 75 then "1;38;5;208" elif p >= 50 then "33" else "34" end;

  (.columns // 100) as $cols
  | (now * 1000) as $now
  | .tasks[]?
  | . as $t
  | ({running: ["36", "●"], completed: ["2", "✓"], failed: ["1;38;5;208", "✗"],
      killed: ["2", "■"]}[$t.status // ""] // ["2", "○"]) as [$sc, $icon]
  | ($t.status == "running") as $live
  | ([$t.model // empty | short_model]
     + [$t.effort // empty | if type == "number" then kfmt + "tok" else . end]
     | join("·")) as $mdl
  | (if $live then ($t.tokenSamples // [] | spark) else "" end) as $sp
  | (if $t.contextWindowSize then ($t.tokenCount / $t.contextWindowSize * 100 | round) else null end) as $pct
  | (($t.tokenCount // 0 | kfmt) + (if $pct then " \($pct)%" else "" end)) as $tok
  | (if $live and $t.startTime then ($now - $t.startTime | dur) else "" end) as $el
  | ($t.agentType // $t.type // "agent") as $kind
  # 右側の固定部分（素の文字列）で幅を見積もり、残りをラベルに割り当てる
  | ([$mdl, $sp, $tok, $el] | map(select(. != ""))) as $right
  | ("\($icon) \($kind)  " | width) as $lw
  | (($right | join("  ")) | width) as $rw
  | ($t.label // $t.description // "" | gsub("[\r\n]+"; " ") | fit($cols - $lw - $rw - 4)) as $label
  | {
      id: $t.id,
      content: (
        paint($sc; $icon) + " " + paint("1"; $kind) + "  "
        + (if $live then $label else paint("2"; $label) end)
        + "  "
        + ([ (if $mdl != "" then paint("36"; $mdl) else empty end),
             (if $sp  != "" then paint("34"; $sp)  else empty end),
             (if $pct then paint(level($pct); $tok) else paint("2"; $tok) end),
             (if $el  != "" then paint("2"; $el)   else empty end)
           ] | join("  "))
      )
    }
' 2>/dev/null
