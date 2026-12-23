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
          basePkg = self.packages.${pkgs.stdenv.hostPlatform.system}.default;

          wrappedPkg =
            let
              secrets = {
                KPXC_DB = cfg.dbFile;
                KPXC_KEYFILE = cfg.keyFile;
              };

              activeSecrets = lib.filterAttrs (_: file: file != null) secrets;

              wrapperRunFlags = lib.concatStringsSep " " (
                lib.mapAttrsToList (envVar: file: ''
                  --run ${lib.escapeShellArg ''
                    if [ -r ${lib.escapeShellArg file} ]; then 
                      export ${envVar}="$(tr -d "\r\n" < ${lib.escapeShellArg file})"; 
                    fi
                  ''} \
                '') activeSecrets
              );
            in
            if activeSecrets == { } then
              basePkg
            else
              pkgs.symlinkJoin {
                name = "rofi-kpxc-wrapped";
                paths = [ basePkg ];
                buildInputs = [ pkgs.makeWrapper ];
                postBuild = ''
                  wrapProgram $out/bin/rofi-kpxc ${wrapperRunFlags}
                '';
              };
        in
        {
          options.programs.rofi-kpxc = {
            enable = lib.mkEnableOption "Whether to enable rofi-kpxc";

            dbFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing KeePassXC Database. Supports sops-nix";
            };
            keyFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing KeePassXC software key file. Supports sops-nix";
            };
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ (if cfg.dbFile != null || cfg.keyFile != null then wrappedPkg else basePkg) ];
          };
        };
    };
}
