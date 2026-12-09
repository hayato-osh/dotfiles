# git 設定

git はコミットとタグに Secure Enclave の鍵で ssh 署名し、identity と署名鍵はリポ外の `~/.config/git/local.conf` から読む。local.conf が無いマシンではコミットが落ちる (意図した挙動)。

## Sub-features

- `signing` `commit.gpgsign` / `tag.gpgsign` が true、`gpg.format=ssh`、`gpg.ssh.program` が ssh-sign ラッパ
- `identity-include` `include.path` が `~/.config/git/local.conf`
- `no-identity` local.conf が無いとコミットが失敗する
- `pager` diff / log が delta を通る

## How to get to it (user POV)

- 任意のリポで `git commit` / `git log`

## Driving it with verify.sh

Preconditions:

- `$V doctor` が `ok:`

- **設定の出どころ。** `$V run git-config git config --show-origin --get-regexp '^(commit|tag|gpg|include)\.'`。どの行も `file:<sandbox>/home/.config/git/config` から来ている
- **identity 無しで落ちる。** `$V zsh git-no-identity 'cd $(mktemp -d) && git init -q && git commit --allow-empty -m t'`。`# rc=` が 0 以外で、identity か署名鍵が無い旨のエラーが出る

## Gotchas

- `include.path` などはプロファイルの実 HOME の絶対パス。プロファイルのユーザーがこのマシンと同じなら実 local.conf を読み、`no-identity` は再現しない。その場合は別ユーザーのプロファイル (`personal` など) で確かめる
