{
  config,
  lib,
  pkgs,
  host,
  ...
}:

let
  # モダン CLI
  modernCli = with pkgs; [
    ast-grep
    bat
    eza
    fd
    jq
    ripgrep
  ];

  # Git / GitHub
  gitTools = with pkgs; [
    betterleaks
    ghq
    lazygit
  ];

  # JS/TS ランタイム
  nodeTools = with pkgs; [
    bun
  ];

  # SaaS / プラットフォーム CLI
  serviceCli = with pkgs; [
    _1password-cli
    stripe-cli
    supabase-cli
  ];

  # メディア処理
  mediaTools = with pkgs; [
    ffmpeg
    (tesseract.override {
      enableLanguages = [
        "eng"
        "jpn"
      ];
    })
    yt-dlp
    ytarchive
  ];

  agentTools = with pkgs; [
    herdr
  ];

  # Neovim が PATH から呼ぶ LSP / formatter / linter
  # nixfmt と statix は LazyVim の lang.nix extra が conform / nvim-lint に配線する。
  nvimTools = with pkgs; [
    lua-language-server
    nixd
    nixfmt
    statix
  ];

  # macOS 専用
  macTools = lib.optionals pkgs.stdenv.isDarwin (
    with pkgs;
    [
      mas
    ]
  );

  # 常時稼働の server だけ (同期とバックアップ)
  serverTools = lib.optionals (host.profile == "server") (
    with pkgs;
    [
      restic
      syncthing
    ]
  );
in
{
  programs.zoxide.enable = true;

  # config.yml は HM が読み取り専用で書くので、設定は gh config set でなくここで変える。
  programs.gh = {
    enable = true;
    extensions = [ pkgs.gh-stack ];
    # git の認証は osxkeychain のまま (git.nix)。ただし server は GUI ログインが
    # 無く login keychain がロックされたままで書き込めない (errSecWrPerm -61) ので、
    # gh のトークン (~/.config/gh/hosts.yml) を使う。
    gitCredentialHelper.enable = host.profile == "server";
    settings.aliases.co = "pr checkout";
  };

  programs.fzf = {
    enable = true;
    # Ctrl-R は atuin に渡す (modules/home/atuin.nix)。Ctrl-T / Alt-C は fzf のまま。
    historyWidget.zsh.command = "";
  };

  # bun install -g の実行ファイル置き場 (bun 本体は nodeTools)
  home.sessionPath = [ "$HOME/.bun/bin" ];

  home.packages =
    modernCli
    ++ gitTools
    ++ nodeTools
    ++ serviceCli
    ++ mediaTools
    ++ agentTools
    ++ nvimTools
    ++ macTools
    ++ serverTools;
}
