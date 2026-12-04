{
  programs.mise = {
    enable = true;
    enableZshIntegration = true;

    globalConfig = {
      tools = {
        node = "24.22.1";
        pnpm = "12.15.0";
        "npm:@anthropic-ai/claude-code" = "latest";
        python = "latest";
      };

      settings = {
        idiomatic_version_file_enable_tools = [ "node" ];
      };
    };
  };
}
