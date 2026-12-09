# Neovim (LazyVim)

`nvim` (エイリアス `vim`) が lazyvim-nix の LazyVim を起動する。プラグインは基本的に Nix store から読む。

## Sub-features

- `start` 設定がエラー無く読まれ `:Lazy` が使える
- `first-start` 空の HOME での初回起動

## How to get to it (user POV)

- `nvim` / `vim`

## Driving it with verify.sh

Preconditions:

- `$V doctor` が `ok:`

- **初回起動。** `$V run nvim-first nvim --headless '+lua print(vim.fn.exists(":Lazy"))' +qa`。末尾に `2exit=0` (`2` は `:Lazy` がコマンドとして在るという値)
- **2 回目の起動。** 同じコマンドを名前 `nvim-second` で。エラー出力が無い

## Gotchas

- 空の HOME での初回起動は、blink.cmp と friendly-snippets を GitHub から clone し、lazy.nvim が store 内の `doc/tags` を書こうとして `E5113 … E152: Cannot open … for writing` を出す (2026-12 時点、#30)。2 回目以降は出ない。新しいマシンで初回に 1 度出るのと同じ挙動。ネットワークが要る
