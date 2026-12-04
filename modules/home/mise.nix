{
  programs.mise = {
    enable = true;
    enableZshIntegration = true;

    globalConfig = {
      tools = {
        node = "24.22.1";
        # mise は既定で postinstall を走らせない。どちらも postinstall で本体のバイナリを置く。
        # pnpm を aqua (GitHub Releases) から入れないのは、12.x の attestation が
        # mise の期待する workflow 署名でなく検証に落ちるため
        "npm:pnpm" = {
          version = "12.15.0";
          allow_builds = [ "pnpm" ];
        };
        "npm:@anthropic-ai/claude-code" = {
          version = "latest";
          allow_builds = [ "@anthropic-ai/claude-code" ];
        };
        python = "latest";
      };

      settings = {
        idiomatic_version_file_enable_tools = [ "node" ];
      };
    };
  };
}
