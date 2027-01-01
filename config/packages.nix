{ pkgs }:
let
  zig-master-bin = pkgs.callPackage ./pkgs/zig-master-bin/package.nix { };
in
{
  limusic = pkgs.callPackage ./pkgs/limusic/package.nix { };

  stig-plymouth = pkgs.callPackage ./pkgs/stig-plymouth/package.nix {
    themeName = "stig-plymouth";
    primaryHex = "#77b6e1";
    secondaryHex = "#4d6fb7";
    bgHex = "#000000";
    frames = 36;
    size = 256;
    logoFile = null;
    logoHeight = 108;
    labelText = "";
    labelFont = null;
  };

  inherit zig-master-bin;
  sable-electron = pkgs.callPackage ./pkgs/sable-electron/package.nix { };
  zls-master-bin = pkgs.callPackage ./pkgs/zls-master-bin/package.nix { inherit zig-master-bin; };
  zapfast-latest = pkgs.callPackage ./pkgs/zapfast-latest/package.nix { };
}
