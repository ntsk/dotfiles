{
  description = "Home Manager and nix-darwin configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    # Workaround: wezterm fails to build on aarch64-darwin with the current
    # nixpkgs-unstable and has no cached build, so keep it on the last
    # revision that has one. Remove this input, weztermFor and weztermPkg once
    # the Flake Diff workflow reports that the upstream build is cached again.
    nixpkgs-wezterm.url = "github:nixos/nixpkgs/1e69be93f90631933f1b6cb823bc985c152d2575";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ nixpkgs, nixpkgs-wezterm, home-manager, nix-darwin, ... }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      currentUser = builtins.getEnv "USER";
      # Android CLI ships as a single prebuilt binary per platform behind a
      # mutable "latest" URL, so it cannot be meaningfully locked: the recorded
      # hash stops matching once upstream overwrites the file. Fetch it impurely
      # at eval time rather than as a flake input, so the lock file never claims
      # a reproducibility it cannot provide. No aarch64-linux binary exists.
      androidCliUrls = {
        aarch64-darwin = "https://dl.google.com/android/cli/latest/darwin_arm64/android";
        x86_64-darwin = "https://dl.google.com/android/cli/latest/darwin_x86_64/android";
        x86_64-linux = "https://dl.google.com/android/cli/latest/linux_x86_64/android";
      };
      androidCliFor = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          url = androidCliUrls.${system} or null;
        in if url == null
           then null
           else pkgs.callPackage ./pkgs/android-cli.nix {
             src = builtins.fetchurl { inherit url; };
           };
      weztermFor = system: nixpkgs-wezterm.legacyPackages.${system}.wezterm;
      mkHomeConfig = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = {
            androidCli = androidCliFor system;
            weztermPkg = weztermFor system;
          };
          modules = [ ./home/home.nix ];
        };
      mkDarwinConfig = system: username:
        nix-darwin.lib.darwinSystem {
          inherit system;
          specialArgs = { inherit username; };
          modules = [
            ./darwin/darwin.nix
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = false;
              home-manager.backupFileExtension = "backup";
              home-manager.extraSpecialArgs = {
                androidCli = androidCliFor system;
                weztermPkg = weztermFor system;
              };
              home-manager.users.${username} = { pkgs, lib, ... }: {
                imports = [ ./home/home.nix ];
                home.username = lib.mkForce username;
                home.homeDirectory = lib.mkForce "/Users/${username}";
              };
            }
          ];
        };
    in {
      packages = nixpkgs.lib.genAttrs supportedSystems (system: {
        home-manager = home-manager.packages.${system}.default;
      } // nixpkgs.lib.optionalAttrs (nixpkgs.lib.hasSuffix "-darwin" system) {
        darwin-rebuild = nix-darwin.packages.${system}.default;
      });
      homeConfigurations = {
        "x86_64-linux" = mkHomeConfig "x86_64-linux";
        "aarch64-linux" = mkHomeConfig "aarch64-linux";
        "x86_64-darwin" = mkHomeConfig "x86_64-darwin";
        "aarch64-darwin" = mkHomeConfig "aarch64-darwin";
      };
      darwinConfigurations = {
        "aarch64-darwin" = mkDarwinConfig "aarch64-darwin" currentUser;
        "x86_64-darwin" = mkDarwinConfig "x86_64-darwin" currentUser;
      };
    };
}
