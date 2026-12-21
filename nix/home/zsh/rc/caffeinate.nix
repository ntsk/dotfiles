{ pkgs, lib, ... }:

{
  programs.zsh.initContent = lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
    alias cafe='caffeinate -di &'
    alias decafe='killall caffeinate'
  '';
}
