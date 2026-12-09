# dotfiles 検証マップ

ユーザーが触る機能ごとの確かめ方。ドライブの前にこの索引を読み、該当する機能ファイルを手順として使う。

## 前提

- `$V launch <profile>` と `$V doctor` が `ok:` で通っている (`V` は [SKILL.md](../SKILL.md) 参照)
- この検証が launch した sandbox 以外をドライブしない

## 証拠と skip の報告

- 対話は `$V zsh`、単発は `$V run` で取り、`evidence:` の行が示すファイルを証拠として挙げる
- 届かなかった手順は、打ったコマンドと満たせなかった前提を書いて報告する。別の入口で代用して「確認済み」としない

## 機能

- [シェル起動](./shell-startup.md) — zsh の rc、sheldon の即時/遅延読み込み、エイリアス、starship、atuin、mise
- [git 設定](./git-config.md) — 署名と identity の include
- [ssh 設定](./ssh-config.md) — Secure Enclave の鍵と `config.local` の include
- [Neovim (LazyVim)](./nvim.md) — 起動とプラグインの読み込み
