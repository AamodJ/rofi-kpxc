{
  description = "rofi-kpxc flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    rofi-kpxc-src = {
      url = "github:AamodJ/rofi-kpxc";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      rofi-kpxc-src,
      ...
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems =
        f: nixpkgs.lib.genAttrs supportedSystems (system: f nixpkgs.legacyPackages.${system});

      buildPackage =
        { pkgs, ... }:
        let
          deps = with pkgs; [
            rofi
            keepassxc
            wtype
            keyutils
          ];
        in
        pkgs.stdenv.mkDerivation {
          pname = "rofi-kpxc";
          version = "git";

          nativeBuildInputs = [ pkgs.makeWrapper ];

          src = rofi-kpxc-src;

          installPhase = ''
            mkdir -p $out/bin
            cp rofi-kpxc $out/bin

            wrapProgram $out/bin/rofi-kpxc\
              --prefix PATH : ${pkgs.lib.makeBinPath deps}
          '';
          meta.license = pkgs.lib.licenses.mit;
        };
    in
    {
      packages = forAllSystems (pkgs: {
        default = buildPackage { inherit pkgs; };
      });
      homeManagerModule =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.rofi-kpxc;
        in
        {
          options.programs.rofi-kpxc = {
            enable = lib.mkEnableOption "Whether to enable rofi-kpxc";
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ cfg.package ];
          };
        };
    };
}
