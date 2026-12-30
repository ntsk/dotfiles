{ ... }:

{
  imports = [
    ./env/env.nix
    ./rc/directory.nix
    ./rc/completion.nix
    ./rc/history.nix
    ./rc/prompt.nix
    ./rc/buffer.nix
    ./rc/git.nix
    ./rc/docker.nix
    ./rc/k8s.nix
    ./rc/android.nix
    ./rc/ios.nix
    ./rc/mise.nix
    ./rc/clipboard.nix
    ./rc/dotfiles.nix
    ./rc/caffeinate.nix
  ];

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    defaultKeymap = "viins";
    historySubstringSearch.enable = true;
  };
}
