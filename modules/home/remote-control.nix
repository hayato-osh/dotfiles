# server ホスト専用の常駐エージェント。スマホの Claude アプリから入る Remote Control と、
# Orca のヘッドレスランタイム。互いに依存させない (片方が落ちてももう片方は動く)。
{
  config,
  host,
  lib,
  ...
}:

let
  path = lib.concatStringsSep ":" [
    "/etc/profiles/per-user/${host.username}/bin"
    "/run/current-system/sw/bin"
    "/nix/var/nix/profiles/default/bin"
    "/opt/homebrew/bin"
    "/usr/bin"
    "/bin"
    "/usr/sbin"
    "/sbin"
  ];
  log = name: "${host.homeDirectory}/Library/Logs/${name}.log";
in
lib.mkIf (host.profile == "server") {
  # claude 本体は mise (mise.nix) が持つので、mise exec 経由で解決する。
  launchd.agents.claude-remote-control = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe config.programs.mise.package)
        "exec"
        "--"
        "claude"
        "remote-control"
        "--name"
        "sub"
      ];
      # ホームディレクトリの trust は保存されず、launchd からは確認を出せないので落ちる。
      WorkingDirectory = "${host.homeDirectory}/entry";
      EnvironmentVariables.PATH = path;
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = log "claude-remote-control";
      StandardErrorPath = log "claude-remote-control";
    };
  };

  # バイナリは cask (hosts/server)。公開アドレスは拒否し、LAN と Tailscale からだけ受ける。
  # Label は Orca が自前の supervisor と見なす名前 (アプリ更新中は止めて待つ、`orca serve service status` に出る)。
  # ログに平文のペアリングリンクを残さない。ペアリングは `orca pair` で出す。
  launchd.agents.orca-serve = {
    enable = true;
    config = {
      Label = "com.stablyai.orca.serve";
      ProgramArguments = [
        "/Applications/Orca.app/Contents/Resources/bin/orca"
        "serve"
        "--supervise"
        "--no-pairing"
        "--refuse-public"
      ];
      WorkingDirectory = host.homeDirectory;
      EnvironmentVariables.PATH = path;
      RunAtLoad = true;
      # --supervise が自前で再起動し、諦めたときは exit 0 する。そのときは launchd も止める。
      KeepAlive.SuccessfulExit = false;
      StandardOutPath = log "orca-serve";
      StandardErrorPath = log "orca-serve";
    };
  };

  # 入口セッション (WorkingDirectory = ~/entry) が読む指示。
  home.file."entry/CLAUDE.md".text = ''
    # 入口セッション向けの指示

    スマホから Remote Control で入る入口セッション用。Orca の worker や bot として起動されている場合は従わず、渡されたタスクだけをこなす。

    ## 仕事の進め方

    - このマシンでは `orca serve` が常駐していて、Orca の bot が調整役を務める
    - 小さな作業や調べものは、その場で直接やる
    - 大きい開発作業・並列で進めたい作業・PR の見張りは Orca に渡す。`orca orchestration` で bot か worker に頼む
    - Orca が応答しないときは待たない。タスクごとに git worktree を切って自分で進める (subagent を使ってよい)
    - 変更はブランチを push して PR を出すところまで。マージはしない

    ## リポジトリの置き場

    - 個人のリポジトリは `~/project/` 配下
    - 副業のリポジトリは `~/side/` 配下
    - この 2 つを混ぜない。片方の作業でもう片方のコード・認証情報・設定を使わない
  '';

  # 入口からリポジトリの置き場に届かせる。trust を受け入れた後にだけ効く。
  home.file."entry/.claude/settings.json".text = builtins.toJSON {
    permissions.additionalDirectories = [
      "${host.homeDirectory}/project"
      "${host.homeDirectory}/side"
    ];
  };
}
