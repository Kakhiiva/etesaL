{
  description = "etesaL proxy and VPN client";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      inherit (nixpkgs) lib;
      etesaL = pkgs.callPackage ./nix/package.nix { };
    in
    {
      packages.${system} = {
        inherit etesaL;
        default = etesaL;
      };

      apps.${system} = {
        etesaL = {
          type = "app";
          program = lib.getExe etesaL;
          meta = etesaL.meta;
        };
        default = self.apps.${system}.etesaL;
      };

      overlays = {
        etesaL = final: _prev: {
          etesaL = final.callPackage ./nix/package.nix { };
        };
        default = self.overlays.etesaL;
      };

      nixosModules = {
        etesaL = import ./nix/module.nix;
        default = self.nixosModules.etesaL;
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
