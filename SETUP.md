# 転職先の PC で行うこと

- `dot-claude/` の中身を `~/.claude/`（Windows ネイティブでは `%USERPROFILE%\.claude\`）に置く。WSL2 と Windows ネイティブの両方で使うなら両方に置く。
- `~/.claude/CLAUDE.md` が既にある場合は上書きせず、`dot-claude/CLAUDE.md` の内容を後ろに追記する。
- `claude-ai/skills/` の各スキルを claude.ai の個人アカウントにアップロードする。

## claude.ai のスキル

- `japanese-natural-writing` と `meeting-design` をアップロードする。
- `japanese-natural-writing` は `CLAUDE.md` の「文章」と `writing/` を claude.ai 用に移したもので、規則の内容は同じ。`CLAUDE.md` か `writing/` を直したら、このスキルの `SKILL.md` と `references/` にも同じ変更を入れる。
- 同期されない場合、Claude Code でも `meeting-design` を使うなら `~/.claude/skills/` にコピーする。

## 前提のインストール

- Windows ネイティブでは Git for Windows を入れる。Bash ツール、通知フック（`"shell": "bash"`）、ステータスラインが Git Bash で実行される。
- mise を入れ、jq 1.7 以上を入れる（`mise use -g jq`）。Windows ネイティブでは `winget install jdx.mise` で入れる。PATH は新しく開いたシェルから反映されるので、Claude Code を再起動する。
- BurntToast モジュールを PowerShell 7（`pwsh`）で入れる（`Install-Module BurntToast -Scope CurrentUser`）。通知フックが使う。WSL2 の通知フックも Windows 側の `pwsh.exe` を呼ぶので、Windows 側に 1 回入れれば足りる。

## プラグイン

`settings.json` の `enabledPlugins` に載せた 4 個をインストールする。WSL2 と Windows ネイティブの両方で使うなら両方で実行する。

```
claude plugin install claude-code-setup@claude-plugins-official
claude plugin install frontend-design@claude-plugins-official
claude plugin install modern-web-guidance@claude-plugins-official
claude plugin install playwright@claude-plugins-official
```

`skill-creator` は claude.ai から同期される版（`skill-creator@synced`）を使う。`skill-creator@claude-plugins-official` も入れると同じスキルが 2 つ並ぶので入れない。

次のものは転職先のクラウド、ツール、技術スタックが分かってから決める。

- AWS: `deploy-on-aws@agent-plugins-for-aws`（マーケットプレイス `awslabs/agent-plugins` の追加が必要）、`aws-core` `aws-serverless` `aws-agents`（`claude-plugins-official`）
- `notion-workspace-plugin@notion-plugin-marketplace`（`makenotion/claude-code-notion-plugin`）
- `hono@hono`（`honojs/skills`）
- `mcp-apps@claude-plugins-official`

外したもの（必要になったら入れ直す）: `superpowers`、`claude-md-management`、`chrome-devtools-mcp`、`pm-product-strategy` と `pm-product-discovery`（`phuryn/pm-skills`）、`product-strategy`（`wondelai/skills`）、`typesafe`（`typesafe-ai/skills`）。

## サンドボックス（WSL2）

`curl` と `wget` の deny を外しているので、外部への送信を確実に止める手段としてサンドボックスを使う。Windows ネイティブでは使えない。

- WSL2 で `sudo apt-get install bubblewrap socat` を実行し、`/sandbox` で有効にする。
- 許可する通信先は、転職先で使うレジストリやサービスが分かってから決める。

## スキル

- `drawio` のプレビュー手順は `lsof`、`/tmp`、`python3 -m http.server` を使う。Windows ネイティブで使う場合は手順を直す。
- `handover` の `evals/` は、スキルを直したときに `skill-creator` で評価するためのもの。

## settings.json

- `autoMode.environment` の `<社名>` `<org>` と Cloud provider(s) を記入する。記入後に `claude auto-mode critique` で確認する。
- Windows ネイティブで PowerShell ツールが使われる場合、`Bash(...)` の deny は効かないので、`psql` `mysql` `mongosh` `git reset` `git rebase` と再帰削除について `PowerShell(...)` の deny を入れてある。実機で一致することは未確認。
- `.env` の deny はファイル名の列挙にしてある（`.env.example` を読めるようにするため）。列挙にない名前（`.env.dev`、`.env.<顧客名>` など）を使うプロジェクトでは、その名前を deny に足す。
- 通知フックは `pwsh.exe` を優先し、無ければ Windows PowerShell 5.1 を呼ぶ。Windows PowerShell 5.1 では実行ポリシーで BurntToast を読み込めず、PowerShell 7 で入れたモジュールも既定では見えないため。実行ポリシーはシステム全体を変えず、呼び出しに `-ExecutionPolicy Bypass` を付けている。WSL2 と Windows ネイティブ（Git Bash 経由）の両方で実行できることを確認済み。
- `statusLine` と `subagentStatusLine` は `bash /home/yodai/.claude/*.sh` を絶対パスで呼ぶ。ユーザー名が `yodai` でない場合はパスを直す。Windows ネイティブでは `bash C:/Users/yodai/.claude/*.sh` に直す。
- 2 つのスクリプトは jq を mise の shim から呼ぶ（WSL2 は `~/.local/share/mise/shims/jq`、Windows ネイティブは `%LOCALAPPDATA%\mise\shims\jq.exe`）。`subagent-statusline.sh` は `$t.label` を使うため、jq 1.6 では構文エラーになり、何も表示されない。Windows 版 jq は改行を CRLF で出力するので、`-b` を付けて LF にしている。
- effort は持ってきていない。契約したプランの利用枠を見て `/model` と `/effort` で決める。
