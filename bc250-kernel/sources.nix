{ fetchurl }:
let
  archive = repo: rev: hash: fetchurl {
    name = "${builtins.baseNameOf repo}-${rev}.tar.gz";
    url = "https://codeload.github.com/${repo}/tar.gz/${rev}";
    inherit hash;
  };
in
{
  kernel = archive "CachyOS/linux" "6cbeb8c5e34e49a3b4c59e9c9e80cc45d7e0d5a7"
    "sha256-hHcS6qvxO/jkhyK0hBs8eU47yoTV3PbumR/FRULW254=";
  mastag = archive "MastaG/linux-cachyos-bc250" "d79f79f72fa3ad7f7a129bf20400541f6df23a30"
    "sha256-XIPiTVIxaHpefBGFcD8HJEaBLFWafLqW828FANet0Mk=";
  nct = archive "Fred78290/nct6687d" "834ff3a184ee29c505976fd783ce4cd01ec85a51"
    "sha256-ilvQJaD/u+gLrvOcYfSFWcnWXwmc9xOZT4nh+t8wCLM=";
  vrm = archive "Hexxeh/bc250-vrm-dkms" "67aea0d9416eec93ec058af3ff519e81af283950"
    "sha256-ZCvbVvLKm0nxp1CRVuWnW/mNzUGv9Zutw0f9+O0SRyg=";
  memory = archive "Hexxeh/bc250-memory-dkms" "de4740c9b60b93c36f3ff6c85789e4aea3cefe31"
    "sha256-/smkH4DkL1TI5cXZ++232IVJHKuY+iAQElx4TH3v1WQ=";
}
