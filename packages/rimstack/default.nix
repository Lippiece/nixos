{
  pkgs ? import <nixpkgs> {},
}: {
  rimstack = pkgs.callPackage ./package.nix {};
}
