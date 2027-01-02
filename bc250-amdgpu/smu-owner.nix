{ pkgs }:

let
  kernel = pkgs.linuxPackages_7_2.kernel;
  amdgpu = pkgs.callPackage ./package.nix { inherit kernel; };
  governor = pkgs.callPackage ../cyan-skillfish-governor-smu/package.nix { };
in
assert pkgs.stdenv.hostPlatform.system == "x86_64-linux";
assert kernel.version == "7.2.9";
{
  amdgpu = amdgpu.overrideAttrs (old: {
    patches = old.patches ++ [ ./patches/0017-bc250-gfx-owner.patch ];
  });
  governor = governor.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ../cyan-skillfish-governor-smu/bc250-gfx-owner.patch ];
  });
}
