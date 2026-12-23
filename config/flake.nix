{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";


  outputs = { self, nixpkgs }: {
    packages.x86_64-linux =
      import ./packages.nix {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

    overlays.default = final: prev:
      import ./packages.nix {
        pkgs = final;
      };
  };
}
