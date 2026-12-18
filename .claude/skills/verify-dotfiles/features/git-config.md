# git 設定

git はコミットとタグに Secure Enclave の鍵で ssh 署名し、identity と署名鍵はリポ外の `~/.config/git/local.conf` から読む。local.conf が無いマシンではコミットが落ちる (意図した挙動)。

## Sub-features

- `signing` `commit.gpgsign` / `tag.gpgsign` が true、`gpg.format=ssh`、`gpg.ssh.program` が ssh-sign ラッパ
- `identity-include` `include.path` が `~/.config/git/local.conf`
- `no-identity` local.conf が無いとコミットが失敗する
- `pager` diff / log / show / blame が delta を通る。`core.pager` ではなく `pager.<cmd>` で配線されるので `git var GIT_PAGER` は `less` のまま

## How to get to it (user POV)

- 任意のリポで `git commit` / `git log`

## Driving it with verify.sh

Preconditions:

- `$V doctor` が `ok:`

- **設定の出どころ。** `$V run git-config git config --show-origin --get-regexp '^(commit|tag|gpg|include)\.'`。どの行も `file:<sandbox>/home/.config/git/config` から来ている
- **identity 無しで落ちる。** `$V zsh git-no-identity 'cd $(mktemp -d) && git init -q && git commit --allow-empty -m t'`。`# rc=128` で `fatal: either user.signingkey or gpg.ssh.defaultKeyCommand needs to be configured` が出る。identity は git が username と hostname から推測して埋めるので、止めているのは署名鍵の欠如
- **delta の配線。** `$V run git-pager git config --get-regexp '^(pager|interactive)\.'`。`pager.diff` / `log` / `show` / `blame` と `interactive.difffilter` が store の delta を指す

## Gotchas

- `$V zsh` で `git log` / `git diff` などページャを通るコマンドを打つと delta (less) が入力を待ち、30 秒で `verify: timeout waiting for prompt` になる。`git --no-pager log` のように打つ
- `include.path` などはプロファイルの実 HOME の絶対パス。プロファイルのユーザーがこのマシンと同じなら実 local.conf を読み、`no-identity` は再現しない。その場合は別ユーザーのプロファイル (`personal` など) で確かめる
