# シェル起動

新しいターミナルを開くと、zsh が rc を読み、sheldon 経由のスニペットとプラグインが即時または遅延で入り、starship のプロンプトが出る。

## Sub-features

- `zsh-rc` rc がエラー無く最後まで走り、プロンプトが出る
- `sheldon-sync` `zsh/sync/*.zsh` が即時に読まれる (中身があるのは `vite-plus.zsh` だけで、`~/.vite-plus/env` があれば source する)
- `sheldon-defer` `zsh/defer/*.zsh` と zsh-completions / zsh-syntax-highlighting が zsh-defer 経由で読まれる
- `prompt` starship のプロンプトが出る
- `keys` `defer/fzf.zsh` の `ghq-fzf` (Ctrl-]) と `fbr`、atuin の Ctrl-R、fzf の Ctrl-T / Alt-C
- `hooks` atuin / mise / direnv / zoxide が関数として入る
- `history` 履歴が HISTFILE に書かれる

## How to get to it (user POV)

- Rex で新しいターミナルを開く
- 既存のシェルで `exec zsh`
- プロンプトで Ctrl-] / Ctrl-R / Ctrl-T / Alt-C を押す、`fbr` と打つ

## Driving it with verify.sh

Preconditions:

- `$V doctor` が `ok:`

- **起動と遅延読み込み。** `$V zsh shell-startup 'alias ls g lg' 'whence -w zsh-defer _zsh_highlight prompt_starship_precmd _atuin_search mise _direnv_hook __zoxide_hook z' 'echo $HISTFILE'`。`.txt` で `ls='eza --icons'`・`g=git`・`lg=lazygit` (`defer/alias.zsh` 由来)、8 つとも `function`、HISTFILE が sandbox 下、各行 `# rc=0` を見る
- **即時読み込み (sync)。** `mkdir -p "$VERIFY_ROOT/run/home/.vite-plus" && echo 'export VERIFY_SYNC_MARKER=loaded' >"$VERIFY_ROOT/run/home/.vite-plus/env"` (`VERIFY_ROOT` 未設定なら `$TMPDIR/verify-dotfiles`) のあと `$V zsh sheldon-sync 'echo $VERIFY_SYNC_MARKER'`。`loaded` が出る。終わったら `.vite-plus` を消す
- **プロンプト。** 同じ `.txt` の各入力行の前に `❯` と、カレントディレクトリと git ブランチの行が出ている
- **sheldon キャッシュ。** `$V zsh sheldon-cache 'command cat ~/.cache/sheldon.zsh.key' 'readlink ~/.config/sheldon/plugins.toml'`。2 行の出力が同じ store path
- **キー操作。** `$V zsh keys 'whence -w ghq-fzf fbr' "bindkey '^]'" "bindkey '^R'" "bindkey '^T'" "bindkey '^[c'"`。2 つとも `function`、順に `ghq-fzf`・`atuin-search`・`fzf-file-widget`・`fzf-cd-widget`。`bindkey` は 1 行に 1 キー (引数を 2 つ渡すと割り当てになる)。キーを押して fzf を開くところは確かめない
- **履歴。** `$V zsh history 'echo verify-marker'` のあと `$V zsh history-read 'grep -c verify-marker ~/.zsh_history'`。1 以上

## Gotchas

- 最初のプロンプトが出る前に打鍵すると、zsh-defer の読み込みが止まったままになる回がある (`lg` が無い、`_zsh_highlight` が `none`)。`$V zsh` はプロンプトを待ってから打つので、手で expect を書くときも同じ順にする
- mise はカレントディレクトリから親を辿るので、実 HOME 配下のリポから打つと `mise WARN … ~/.config/mise/config.toml is not trusted` が出る。読み込まれないので結果には影響しない
- プロファイルのユーザーがこのマシンと違うと、rc が `mkdir: /Users/<user>: Permission denied` を 1 行出す。HISTFILE の親を作ろうとするためで、ラッパが直後に HISTFILE を付け替えるので以降は影響しない
- 端末に問い合わせて応答を待つコマンドは expect が答えないので止まり、30 秒で `verify: timeout waiting for prompt` になる。`cat` は bat のエイリアスで、色の問い合わせ (OSC 10/11) で止まる。中身を読むだけなら `command cat` を打つ
- `.txt` では syntax-highlighting の再描画で入力行が `pprint` のように先頭が重なって見える。打った文字列は `.txt` の `# rc=N for:` の行で確かめる
