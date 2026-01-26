{
  description = "Gluing host OpenGL drivers to a Nix-built binary";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    { self
    , nixpkgs
    , treefmt-nix
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      eachSystem = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      treefmtEval = eachSystem (pkgs: treefmt-nix.lib.evalModule pkgs {
        projectRootFile = "flake.nix";
        programs.nixpkgs-fmt.enable = true;
        programs.black.enable = true;
      });
    in
    {
      packages = eachSystem (pkgs: {
        default = import ./. { inherit pkgs; };
      });

      defaultPackage = eachSystem (pkgs: self.packages.${pkgs.system}.default);

      devShell = eachSystem (pkgs:
        pkgs.callPackage ./shell.nix { }
      );

      overlays.default = final: _: {
        nix-gl-host = final.callPackage ./default.nix { };
      };

      formatter = eachSystem (pkgs: treefmtEval.${pkgs.system}.config.build.wrapper);

      checks = eachSystem (pkgs:
        self.packages.${pkgs.system} // {
          formatting = treefmtEval.${pkgs.system}.config.build.check self;
        }
      );
    };
}
