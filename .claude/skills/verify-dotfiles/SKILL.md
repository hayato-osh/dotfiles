---
name: verify-dotfiles
description: このリポの Home Manager 世代をビルドし、使い捨ての HOME で本物の zsh / git / ssh / nvim を動かして挙動を確かめる。zsh スニペット・エイリアス・sheldon・starship・git/ssh 設定・LazyVim を変えたとき、`nh darwin switch` で実機に当てる前に「ユーザーが触る形で動くか」を証拠付きで示したいときに使う。switch も実 HOME への書き込みもしない。
---

# verify-dotfiles

「アプリ」はプロファイルの Home Manager 世代。ビルドした `home-files` を使い捨ての HOME に複製し、その中で zsh を対話的に起動して打鍵する。`nh darwin switch` はしない。`defaults write`・cask・launchd の読み込みなど、switch しないと起きない挙動はここでは確かめられない。

ヘルパーは `scripts/verify.sh` 1 本。リポのどこからでも呼べる。以下 `V=.claude/skills/verify-dotfiles/scripts/verify.sh` とする。

## Launch

```sh
$V launch personal      # 引数はプロファイル名。省略時 personal
```

`path:` 参照でビルドするので追跡外の `hosts.local.nix` のホストも選べる。準備完了は `ready: profile=… user=… gen=… home=…` の行。初回は 40 秒前後、キャッシュ済みなら数秒。置き場は `${VERIFY_ROOT:-$TMPDIR/verify-dotfiles}/run/` (`gen` が GC root、`home/` が使い捨て HOME)。

`run/` があると launch は拒否する。並走させるなら `VERIFY_ROOT` を分ける。

## Doctor

```sh
$V doctor
```

sandbox の世代が今のチェックアウトから評価した世代と同じか、zsh と sheldon 設定が揃っているかを見る。`stale:` が出たら cleanup して launch し直す。`note: profile user … != …` は、ビルドしたプロファイルのユーザーがこのマシンのユーザーと違うという意味。その場合 `/Users/<profile user>/…` を指す設定 (HISTFILE、git の include、ssh の IdentityFile) は実在しないパスを指す。

## Drive

- **対話 zsh** — `$V zsh <名前> '<コマンド>' …`。引数 1 つが 1 行の入力。expect が `zsh -d -i` を起動し、最初のプロンプトと zsh-defer の遅延読み込みを待ってから 1 行ずつ打つ。各行の終了コードを `# rc=N for: …` で記録する
- **単発コマンド** — `$V run <名前> <コマンド> …`。sandbox の HOME と PATH (`gen/home-path/bin` が先頭) で 1 コマンドだけ動かす。rc は読まない。git / ssh / nvim の設定確認向け

機能ごとの手順は [`features/README.md`](features/README.md) から辿る。

## Evidence

`${VERIFY_ROOT:-$TMPDIR/verify-dotfiles}/evidence/<日時>-<名前>.log` に残る。`zsh` は端末そのままの `.log` と、エスケープを除いた `.txt` の 2 つ。証拠の基準:

- 打鍵した行とその結果を対で残す。最終状態だけの証拠は不可
- ファイルの読み書きが要る挙動は、別のコマンドで読み返した結果も残す (例 履歴なら `fc -l`、キャッシュなら `ls ~/.cache`)
- 期待と違った出力は消さずに報告する

## Cleanup

```sh
$V cleanup
```

`run/` (GC root と使い捨て HOME) だけを消す。`evidence/` は残る。消したあとに証拠ファイルが残っていることを `ls` で確かめる。プロセスは残らない (zsh は各ドライブの終わりに `exit` する)。

## 隔離の範囲

- 実 HOME には書かない。`.zshrc` だけはビルド済みの rc を source する薄いラッパに差し替えてあり、rc が実 HOME 下に固定した `HISTFILE` を sandbox に向け直す
- `zsh -d` なので `/etc/zshenv` などシステム側の rc は読まない。PATH は `gen/home-path/bin` と `/usr/bin` 系だけ。`brew shellenv` を呼ぶ `.zprofile` は login シェルでしか読まれないので通らない
- **ssh はチルダを HOME でなく passwd から解決する。** `-F $HOME/.ssh/config` を付けないと実 HOME の設定を読む
- プロファイルのユーザーがこのマシンのユーザーと同じだと、`/Users/<user>/…` の絶対パス (git の `include.path` など) は**実ファイル**を指す。読むだけのコマンドに留める
