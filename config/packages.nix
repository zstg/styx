{ pkgs }:

{
  limusic = pkgs.callPackage ./pkgs/limusic/package.nix {};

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

  sable-electron = pkgs.callPackage ./pkgs/sable-electron/package.nix {};
}
