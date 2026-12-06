{ ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "fantomc0der";
        email = "michael.w.weisz@gmail.com";
      };

      # `git difftool` opens meld (installed by modules/nixos/apps.nix).
      diff.tool = "meld";
      difftool.prompt = false;
    };
  };
}
