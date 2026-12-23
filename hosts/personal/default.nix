{ host, ... }:

{
  imports = [
    ../../modules/darwin
    ../../modules/darwin/workstation.nix
  ];

  nixpkgs.hostPlatform = host.system;

  homebrew = {
    # 作業機共通は modules/darwin/workstation.nix。ここは個人機だけに入れるもの。
    casks = [
      "1password"
      "android-studio"
      "blackhole-2ch"
      "discord"
      "google-drive"
      "obsidian"
      "spotify"
      "steam"
      "tailscale-app"
    ];

    masApps = {
      "GarageBand" = 682658836;
      "iMovie" = 408981434;
      "Keynote" = 409183694;
      "Kindle" = 302584613;
      "LINE" = 539883307;
      "Numbers" = 409203825;
      "Pages" = 409201541;
      "RunCat" = 1429033973;
      "Xcode" = 497799835;
    };
  };
}
