{ pkgs, ... }:

# Zsh completion settings
{
  programs.zsh.completionInit = ''
    autoload -Uz compinit && compinit
    autoload -Uz bashcompinit && bashcompinit
    complete -C '${pkgs.awscli2}/bin/aws_completer' aws
    source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh
    zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
    zstyle ':completion:*' list-colors '''
  '';
}
