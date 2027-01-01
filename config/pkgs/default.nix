{ system ? builtins.currentSystem }:

let
  pkgs = import <nixpkgs> { inherit system; };
in
{
  limusic = pkgs.callPackage ./limusic/package.nix { };
  stig-plymouth = pkgs.callPackage ./stig-plymouth/package.nix { };
  sable-electron = pkgs.callPackage ./sable-electron/package.nix { };
  zig-master-bin = pkgs.callPackage ./zig-master-bin/package.nix { };
  zls-master-bin = pkgs.callPackage ./pkgs/zls-master-bin/package.nix { inherit zig-master-bin; };
  zapfast-latest = pkgs.callPackage ./pkgs/zapfast-latest/package.nix { };
}   
