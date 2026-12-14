{
  inputs.nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";

  outputs =
    { self, nixpkgs, ... }:
    let
      forAllSystems =
        function:
        nixpkgs.lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
        ] (system: function nixpkgs.legacyPackages.${system});

      mkOdinRoot =
        pkgs:
        let
          odinShare =
            if builtins.pathExists "${pkgs.odin}/share/base" then
              "${pkgs.odin}/share"
            else
              "${pkgs.odin}/share/odin";
        in
        pkgs.runCommand "odin-root-with-tyr" { } ''
          mkdir -p $out/shared
          cp -r ${odinShare}/{base,core,vendor} $out/
          ln -s ${self}/tyr $out/shared/tyr

          # Fail build immediately if any directory or symlink is missing
          test -d $out/base
          test -d $out/core
          test -d $out/vendor
          test -d $out/shared/tyr
        '';
    in
    {
      lib.mkOdinRoot = mkOdinRoot;

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            odin
            ols
          ];
          ODIN_ROOT = mkOdinRoot pkgs;
        };
      });
    };
}
