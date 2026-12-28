{
  description = "Unofficial Nix flake for the Anthropic CLI (ant)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = lib.attrNames (lib.importJSON ./sources.json).platforms;
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        anthropic-cli = pkgs.callPackage ./package.nix { };
        default = anthropic-cli;
      });

      overlays.default = final: _prev: {
        anthropic-cli = final.callPackage ./package.nix { };
      };

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.actionlint
            pkgs.curl
            pkgs.deadnix
            pkgs.jq
            pkgs.nixfmt
            pkgs.shellcheck
            pkgs.statix
          ];
        };
      });

      checks = forAllSystems (
        pkgs:
        let
          mkCheck =
            name: tools: command:
            pkgs.runCommand name { nativeBuildInputs = tools; } ''
              cd ${self}
              ${command}
              touch "$out"
            '';
        in
        {
          package = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
          formatting = mkCheck "formatting" [ pkgs.nixfmt ] "nixfmt --check *.nix";
          statix = mkCheck "statix" [ pkgs.statix ] "statix check .";
          deadnix = mkCheck "deadnix" [ pkgs.deadnix ] "deadnix --fail .";
          shellcheck = mkCheck "shellcheck" [ pkgs.shellcheck ] "shellcheck update.sh";
          actionlint = mkCheck "actionlint" [
            pkgs.actionlint
            pkgs.shellcheck
          ] "actionlint .github/workflows/*.yml";
        }
      );
    };
}
