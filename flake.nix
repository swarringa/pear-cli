{
  description = "Pear CLI (Holepunch P2P runtime) packaged for Nix";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      overlays.default = final: _prev: { pear = final.callPackage ./package.nix { }; };

      packages = forAllSystems (pkgs: rec {
        pear = pkgs.callPackage ./package.nix { };
        default = pear;
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = nixpkgs.lib.getExe self.packages.${pkgs.system}.pear;
        };
      });

      checks = forAllSystems (pkgs: {
        pear = pkgs.runCommand "pear-smoke-test" { nativeBuildInputs = [ self.packages.${pkgs.system}.pear ]; } ''
          export HOME=$TMPDIR
          pear --help > help.txt 2>&1 || { cat help.txt; exit 1; }
          grep -qi pear help.txt
          touch $out
        '';
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            self.packages.${pkgs.system}.pear
            pkgs.curl
            pkgs.jq
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-rfc-style);
    };
}
