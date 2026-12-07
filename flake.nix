{
  description = "Entorno para el blog Hugo";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in {
      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = [ pkgs.hugo pkgs.git pkgs.go ];
          shellHook = ''echo "Hugo $(hugo version | cut -d' ' -f2) listo — 'hugo server -D' para previsualizar"'';
        };
      });
    };
}
