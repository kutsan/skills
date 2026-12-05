{
  description = "Kutsan's agent skills";

  inputs = {
    nixpkgs = {
      url = "https://flakehub.com/f/DeterminateSystems/nixpkgs-weekly/0.1";
    };
  };

  outputs =
    { self, nixpkgs }:
    let
      forAllSystems =
        function:
        nixpkgs.lib.genAttrs [
          "aarch64-darwin"
          "aarch64-linux"
          "x86_64-linux"
        ] (system: function nixpkgs.legacyPackages.${system});
    in
    {
      lib.skills = ./skills;

      formatter = forAllSystems (
        pkgs:
        pkgs.treefmt.withConfig {
          runtimeInputs = [ pkgs.git ];
          settings = {
            tree-root-file = "flake.nix";
            walk = "git";
            on-unmatched = "info";
            formatter.nix = {
              command = pkgs.lib.getExe pkgs.nixfmt;
              includes = [ "*.nix" ];
            };
          };
        }
      );

      checks = forAllSystems (pkgs: {
        format = self.formatter.${pkgs.stdenv.hostPlatform.system}.check self;

        markdown-lint = pkgs.runCommand "check-markdown-lint" { nativeBuildInputs = [ pkgs.rumdl ]; } ''
          cd ${self}
          rumdl check --no-cache .
          touch "$out"
        '';

        nix-lint = pkgs.runCommand "check-nix-lint" { nativeBuildInputs = [ pkgs.nixf-diagnose ]; } ''
          cd ${self}
          find . -type f -name '*.nix' -print0 |
            xargs --null --no-run-if-empty nixf-diagnose --
          touch "$out"
        '';
      });
    };
}
