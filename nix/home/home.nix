{ config, pkgs, lib, weztermPkg, androidCli ? null, ... }:

let
  pinentryProgram =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "${pkgs.pinentry_mac}/bin/pinentry-mac"
    else "${pkgs.pinentry-curses}/bin/pinentry-curses";
in
{
  imports = [
    ./zsh/zsh.nix
    ./nvim/nvim.nix
  ];

  home.username = lib.mkDefault (builtins.getEnv "USER");
  home.homeDirectory = lib.mkDefault (
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/Users/${config.home.username}"
    else "/home/${config.home.username}"
  );
  home.stateVersion = "24.05";

  programs.home-manager.enable = true;

  nix = {
    package = lib.mkDefault pkgs.nix;
    settings.experimental-features = [ "nix-command" "flakes" ];
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    android-tools
    awscli2
    bundletool
    curl
    docker
    fd
    gh
    ghq
    gnupg
    google-cloud-sdk
    jq
    mise
    nerd-fonts.meslo-lg
    ripgrep
    tig
    tmux
    tree-sitter
    usage
    wget
    zsh-completions
    zsh-fzf-tab
  ] ++ [
    # Workaround: pinned via the nixpkgs-wezterm input, see nix/flake.nix
    weztermPkg
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    (writeShellScriptBin "pbcopy" ''exec ${xclip}/bin/xclip -selection clipboard "$@"'')
    (writeShellScriptBin "pbpaste" ''exec ${xclip}/bin/xclip -selection clipboard -o "$@"'')
    xclip
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    (pkgs.callPackage ../pkgs/sim-use.nix { })
  ] ++ lib.optional (androidCli != null) androidCli;

  programs.git = {
    enable = true;
    lfs.enable = true;
    signing = {
      key = "9BE9091730B3EF4B";
      signByDefault = true;
    };
    settings = {
      user = {
        name = "ntsk";
        email = "ntsk@ntsk.jp";
      };
      init.defaultBranch = "main";
      core.editor = "nvim -c 'set fenc=utf-8'";
      gpg.program = "${pkgs.gnupg}/bin/gpg";
      color.ui = "auto";
      ghq.root = "~/.ghq";
      push.autoSetupRemote = true;
      pull.rebase = true;
      fetch.prune = true;
      rerere.enabled = true;
      merge.conflictStyle = "zdiff3";
      diff.algorithm = "histogram";
    };
  };

  home.file.".gnupg/gpg-agent.conf" = {
    text = ''
      pinentry-program ${pinentryProgram}
    '';
    force = true;
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  home.file.".claude" = {
    source = lib.cleanSourceWith {
      src = ../../claude;
      filter = path: _type: path != toString ../../claude/settings.json;
    };
    recursive = true;
  };
  home.activation.claudeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    target="${config.home.homeDirectory}/.claude/settings.json"
    if [ ! -e "$target" ]; then
      run mkdir -p "$(dirname "$target")"
      run install -m 644 ${../../claude/settings.json} "$target"
    fi
  '';

  xdg.configFile = {
    "wezterm" = {
      source = ../../wezterm;
      recursive = true;
    };
    "tig/config".source = ../../tig/config;
    "tmux/tmux.conf".source = ../../tmux/tmux.conf;
  };
}
