# dotfiles

macOS 環境を **Nix Flake + nix-darwin + Home Manager** で宣言的に管理する。すべての変更は `.nix` の編集で、適用は `nh darwin switch` の 1 コマンド。

- マシン固有の値 (ホスト名 / ユーザー名) は `flake.nix` の `publicHosts` に集約する。`modules/` にリテラルを書かない
- git の identity と署名鍵だけはリポジトリに載せない (public なので)。追跡外の `~/.config/git/local.conf`
- 支給機など公開したくないホストは追跡外の `hosts.local.nix` + `hosts/<profile>/` に置く。`nh` は `path:` でリポを読むのでそのまま切り替わる (git 参照の `--flake .` からは見えない)

## セットアップ (新規 Mac)

```sh
xcode-select --install                                    # git を使えるようにする
mkdir -p ~/project/github.com/hayato-osh && cd $_
git clone https://github.com/hayato-osh/dotfiles.git && cd dotfiles
./scripts/bootstrap.sh
```

`bootstrap.sh` が Xcode CLT / Homebrew / Nix / git identity / 署名鍵 / 初回 switch までやる。冪等なので途中で落ちても再実行でよい。`--dry-run` で実行内容だけ確認できる。

- 実ホスト名が `publicHosts.<profile>.hostName` と一致しない場合は `--profile <name>` で明示する
- 手作業でしか済まないのは 2 つ — **App Store のサインイン** (してから再実行すると `masApps` が入る) と、**GUI アプリの権限許可** (初回起動時)

## server ホスト (常時稼働の自宅サーバ)

`hosts/server/` は AC 給電のまま触らない MacBook 用。ホスト名を公開しないので、エントリはリポジトリ直下の追跡外 `hosts.local.nix` に書く:

```nix
{
  server = {
    hostName = "<scutil --get LocalHostName の出力>";
    system = "aarch64-darwin";
    username = "<ユーザー名>";
    dotfilesPath = "/Users/<ユーザー名>/project/github.com/hayato-osh/dotfiles";
  };
}
```

server プロファイルの中身:

- OS — スリープ無効 (蓋を閉じても。画面は 10 分で消えてロック) / フリーズ後の自動再起動 (停電はバッテリーが受ける) / OS 更新の自動インストール無効 / アプリケーションファイアウォール (ステルスモード) / ゲストユーザー無効、オープンソース版 `tailscaled`
- 入口 — Tailscale SSH と画面共有。macOS の Remote Login (sshd) は切る
- agent 用の標準ユーザーはまだ作らない。HM と常駐は主ユーザーで動く。そのユーザーで動かす物ができたら足す
- cask — Chrome・Google Drive・Orca だけ (terminal は手動インストールの Rex)。作業機の cask (`modules/darwin/workstation.nix`) は入れない。`masApps` も無し
- CLI — 共通の home モジュールに加えて `syncthing` / `restic`
- 常駐 (launchd、ログは `~/Library/Logs/<名前>.log`) — `claude remote-control --name sub` (`claude-remote-control`) と `orca serve` (`orca-serve`)。互いに独立していて、片方が落ちてももう片方は動く。`orca serve` は公開アドレスを拒否し、LAN と Tailscale からだけ受ける
- 入口セッション用の `~/entry` (`CLAUDE.md` と、`~/project` / `~/side` に届かせる `.claude/settings.json`)。Remote Control はここで動く

HM の launchd agent はデスクトップにログインしたセッションで動く (`orca serve` も Electron を動かすのでログインが要る)。FileVault を有効にしているので自動ログインはできない。停電などの予定外の再起動のあとは FileVault の解錠画面で止まり、解錠するまで Remote Control も Orca も起動しない。解錠は実機の前でやる (画面共有は解錠前には使えない)。予定した再起動は `sudo fdesetup authrestart` (ssh 越しなら `ssh -t`) で、解錠を済ませた状態で再起動させる。ただし止まるのはログイン画面までで、agent はまだ起動しない。画面共有 (`open vnc://sub`、Tailscale 越しで届く) で 1 度ログインする。それまでは `launchctl print gui/<uid>/...` も `Domain does not support specified action` で失敗する。

宣言できず手でやるもの: FileVault の有効化と復旧キーの保管、各ログイン (`claude` / `tailscale up` / `gh auth login` / Google Drive)、プライバシー権限 (フルディスクアクセス・画面収録・アクセシビリティ。画面共有で入って 1 度だけ許可する)、ユーザーのパスワード。Apple ID は要らない (`masApps` が無い)。1Password はログインしない — CLI だけ入っていて、後で service account のトークン (`OP_SERVICE_ACCOUNT_TOKEN`) で使う。アプリもサインインも無い。

初回 switch のあとに手でやること:

- `sudo tailscale up --ssh --qr` — tailnet へのログインと Tailscale SSH の有効化 (1 度だけ)。マシンに古い登録が残っていたら先に `sudo tailscale logout`
- `cd ~/entry && claude` を 1 度起動し、trust の確認を受け入れてログインする
- 続けて `cd ~/entry && claude remote-control --name sub` を手で 1 度打ち、`Enable Remote Control? (y/n)` に y で答える。launchd からは答えられないので、済むまで agent は `Remote Control did not start` で落ち続ける。済んだら Ctrl+C で止めて `launchctl kickstart -k gui/$(id -u)/org.nix-community.home.claude-remote-control`
- Rex.app を公式 dmg で `/Applications` に入れる。作業機で `rex hosts add sub ssh://<ユーザー名>@sub` を 1 度打つと、`rex -S sub ...` で server のセッションを操作できる (Tailscale SSH 経由。server 側の Rex サーバは無ければ接続時に起動し、切断しても残る)
- 作業機の Orca を server とペアリングする。server で `orca pair --address "$(tailscale ip -4)"` を打ち、出たリンクを作業機の Orca の Settings → Remote Orca Servers → Add Server に貼る。リンクは使うまで同じ物が出る。作り直すときは `--rotate`

agent が落ちた・止まったときは `launchctl kickstart -k gui/$(id -u)/<label>` で起動し直す。label は Remote Control が `org.nix-community.home.claude-remote-control`、Orca が `com.stablyai.orca.serve`。

Orca は `--supervise` で自前の再起動を繰り返し、15 分に 6 回落ちると諦めて止まる。諦めたことはビルドごとに `~/Library/Application Support/orca/serve-supervisor-brake.json` に記録され、同じビルドのままでは kickstart しても起動を拒否する。最新版のまま `brew upgrade` しても何も変わらない。`~/Library/Logs/orca-serve.log` で原因を見て直し、`rm ~/Library/Application\ Support/orca/serve-supervisor-brake.json` してから kickstart する。代わりに、手で 1 度 `orca serve --supervise --force` を打っても記録が消える。この場合はそのターミナルで serve が動き続けるので、Ctrl+C で止めてから kickstart する。

諦めたときのログは `orca serve service install` を打ち直すよう勧めてくるが、打たない。label が同じなので、HM が置いた `~/Library/LaunchAgents/com.stablyai.orca.serve.plist` が上書きされる。直すのは上の `rm` の手順でやる。打ってしまったときは `darwin-rebuild switch` で HM の plist に戻るはずなので、戻ったかを確かめる。

Tailscale のポリシーでは server に `tag:server` を付けている。Tailscale SSH には ssh ルールと、server の tcp:22 を通す grant の両方が要る (片方だけでは入れない)。自分の端末から server へ開けるのは 22 (ssh)・5900 (画面共有)・6768 (Orca)・22000 tcp/udp (Syncthing)、server から自分の端末へは 22000 だけ。

tailscaled (nixpkgs 版) はファイアウォールの許可リストに入れていないので、Tailscale は DERP の中継を通る。直接つなぎたいときは `sudo /usr/libexec/ApplicationFirewall/socketfilterfw --add <tailscaled のパス>` で足す。

## 構成

- `flake.nix` — ホスト定義 (`publicHosts`) と `darwinConfigurations` / `formatter` / `checks`
- `hosts/<profile>/` — そのマシンにしか入れない cask / mas
- `modules/darwin/` — システムスコープ。作業機の cask (`workstation.nix`)、`defaults write`、フォント、nix 設定
- `modules/home/` — ユーザースコープ。CLI、シェル、各ツールの dotfiles
- `home/` — `host` から username / homeDirectory を受けて `modules/home` を import するだけ
- `scripts/bootstrap.sh` — 新規 Mac のセットアップ

## 日常運用

- `nh darwin switch` — system + HM を反映。**`sudo` を付けない** (nh が自分で昇格する)
- `nh darwin switch -H <profile>` — ホスト名と `hostName` がズレている時、別プロファイルを当てたい時
- `nh darwin build` — 適用せずビルドして、前世代との差分だけ見る
- `nix fmt` — 整形。コミット前に必須
- `sudo darwin-rebuild rollback` — 1 つ前の世代に戻す (`darwin-rebuild --list-generations` で一覧)

`NH_FLAKE` がこのリポを `path:` で指しているので、どのディレクトリからでも打てて、git 未追跡のファイル (`hosts.local.nix` など) も読む。`nh` を挟まず `darwin-rebuild --flake .` を直接打つ場合だけは git 参照になるので、新規ファイルに先に `git add --intent-to-add <file>` が要る。

Home Manager 単体の切り替えコマンドは無い。この構成の HM は nix-darwin モジュール経由なので `homeConfigurations` を出力していない。

## 何をどこに足すか

- **GUI アプリ (作業機共通)** → `modules/darwin/workstation.nix` の `homebrew.casks` (server は import しない)
- **GUI アプリ (特定のマシンだけ)** → `hosts/<profile>/default.nix` の `homebrew.casks`
- **App Store アプリ** → `hosts/<profile>/default.nix` の `homebrew.masApps` (ID は `mas search <name>`)
- **CLI ツール** → `modules/home/packages.nix`
- **ランタイム / 速く追従したい CLI** → `modules/home/mise.nix` の `globalConfig.tools`
- **フォント** → `modules/darwin/default.nix` の `fonts.packages`
- **`defaults write` 系の OS 設定** → `modules/darwin/macos-defaults.nix`
- **zsh スニペット** → `modules/home/zsh/sync/*.zsh` (即時) か `defer/*.zsh` (遅延)
- **ツール固有の設定** → `modules/home/<tool>.nix`
- **マシン固有の値 / 新ホスト** → `flake.nix` の `publicHosts` + `hosts/<profile>/default.nix`
- **git の identity / 署名鍵** → リポジトリ外の `~/.config/git/local.conf`
- **ssh の per-machine 設定** → リポジトリ外の `~/.ssh/config.local` (無くてよい)

**Homebrew は GUI アプリ (`.app`) 専用。** CLI は nixpkgs か mise に置く (`1password-cli` のような CLI 専用 cask を足さない)。

---

更新・トラブルシュート・CI は [docs/maintenance.md](./docs/maintenance.md)、非自明なアーキテクチャ上の制約は [CLAUDE.md](./CLAUDE.md)。
