{ lib, buildLinux, callPackage, runCommand, gnupatch }:

let
  sources = callPackage ./sources.nix { };
  # Configure and compile from the same prepared source (including core MM).
  src = runCommand "linux-bc250-7.3.8-source" {
    inherit (sources) kernel mastag nct vrm memory;
    nativeBuildInputs = [ gnupatch ];
  } ''
    mkdir -p "$out" series sensors
    tar xf "$kernel" --strip-components=1 -C "$out"
    tar xf "$mastag" --strip-components=3 -C series --wildcards \
      '*/patches/linux-cachyos/[0-9]*.patch'
    tar xf "$nct" --strip-components=1 -C sensors --wildcards '*/nct6687.c'
    tar xf "$vrm" --strip-components=1 -C sensors --wildcards \
      '*/bc250_vrm_core.c' '*/nct6687_smbus.[ch]'
    tar xf "$memory" --strip-components=1 -C sensors --wildcards \
      '*/bc250_memory.c' '*/bc250_smu.[ch]' '*/bc250_smu_patch.c'
    root=$PWD
    cd "$out"
    export LC_ALL=C
    patches=("$root"/series/*.patch)
    test "''${#patches[@]}" -eq 45
    for file in "''${patches[@]}"; do
      echo "Applying $(basename "$file")"
      flags=(-p1 --fuzz=0 --batch --forward --no-backup-if-mismatch)
      patch "''${flags[@]}" --dry-run < "$file"
      patch "''${flags[@]}" < "$file"
    done
    for file in nct6687.c bc250_vrm_core.c nct6687_smbus.{c,h} \
      bc250_memory.c bc250_smu.{c,h} bc250_smu_patch.c; do
      install -m644 "$root/sensors/$file" drivers/hwmon/
    done
    # Follow MastaG's opt-in policy for the sensor that patches SMU on load.
    sensor=drivers/hwmon/bc250_memory.c
    test "$(grep -Fxc 'MODULE_DEVICE_TABLE(dmi, bc250_dmi_table);' "$sensor")" = 1
    sed -i '/^MODULE_DEVICE_TABLE(dmi, bc250_dmi_table);$/d' "$sensor"
  '';
in
buildLinux {
  inherit src;
  pname = "linux-bc250";
  version = "7.3.8";
  modDirVersion = "7.3.8";
  structuredExtraConfig = with lib.kernel; {
    DRM_AMDGPU = module;
    HSA_AMD = yes;
    SENSORS_NCT6683 = no;
    SENSORS_NCT6687 = module;
    SENSORS_BC250_VRM = module;
    SENSORS_BC250_MEMORY = module;
  };
}
