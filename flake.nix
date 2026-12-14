{
  description = "rofi-kpxc flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      deps = with pkgs; [
        rofi
        keepassxc
        wtype
        keyutils
      ];
    in
    {
      packages.${system}.default = pkgs.stdenv.mkDerivation {
        pname = "rofi-kpxc";
        version = "git";

        nativeBuildInputs = [ pkgs.makeWrapper ];

        src = ./.;

        installPhase = ''
          mkdir -p $out/bin
          cp rofi-kpxc $out/bin

          wrapProgram $out/bin/rofi-kpxc\
            --prefix PATH : ${pkgs.lib.makeBinPath deps}
        '';
        meta.license = pkgs.lib.licenses.mit;
      };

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
            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.system}.default;
            };
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ cfg.package ];
          };
        };
    };
}
