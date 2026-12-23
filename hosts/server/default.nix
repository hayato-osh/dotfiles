# 常時稼働のホームサーバ (AC 給電のまま触らない MacBook)。Tailscale 経由でだけ触る。
# ホスト名は公開しないので、エントリは追跡外の hosts.local.nix に置く (README)。
{ host, ... }:

{
  imports = [
    ../../modules/darwin
  ];

  nixpkgs.hostPlatform = host.system;

  # 作業機の cask (workstation.nix) は入れない。Apple ID に紐づく masApps も無し。
  homebrew = {
    taps = [ "stablyai/orca" ];
    casks = [
      "ghostty" # 画面共有で入ったときの非常用
      "google-chrome"
      "google-drive" # 録画 (~/Movies/soshina) の保存先
      "stablyai/orca/orca" # orca serve (modules/home/remote-control.nix)
    ];
  };

  # Tailscale SSH はオープンソース版の tailscaled でしか動かない (App Store 版 / cask は不可)。
  # ログインは初回だけ手で `sudo tailscale up --ssh`。
  services.tailscale.enable = true;

  power = {
    sleep = {
      computer = "never";
      # 画面共有で入っていないときは画面を消し、消えたらすぐロックする (screensaver)
      display = 10;
    };
    # restartAfterPowerFailure は MacBook で未サポート (activation が止まる)。停電はバッテリーが受ける
    restartAfterFreeze = true;
  };

  system.defaults = {
    # OS 更新の自動インストールで勝手に再起動させない
    SoftwareUpdate.AutomaticallyInstallMacOSUpdates = false;
    screensaver = {
      askForPassword = true;
      askForPasswordDelay = 0;
    };
    loginwindow.GuestEnabled = false;
  };

  # 署名済みアプリ (Orca、画面共有) は受信を許す。誰も画面の前にいないので許可ダイアログに頼らない。
  networking.applicationFirewall = {
    enable = true;
    enableStealthMode = true;
    allowSigned = true;
    allowSignedApp = true;
  };

  # 入口は Tailscale SSH (tailscaled が自前で受ける)。macOS の sshd は止める。
  services.openssh.enable = false;

  # 画面共有は nix-darwin にオプションが無いので launchctl で起こす (権限の付与と非常用。FileVault の解錠前には使えない)。
  # 蓋を閉じてもスリープさせない。power.sleep.computer は idle だけで、蓋閉じは別 (nix-darwin にオプション無し)。
  system.activationScripts.postActivation.text = ''
    pmset -a disablesleep 1

    if ! launchctl print system/com.apple.screensharing &> /dev/null; then
      launchctl enable system/com.apple.screensharing
      launchctl bootstrap system /System/Library/LaunchDaemons/com.apple.screensharing.plist
    fi
  '';
}
