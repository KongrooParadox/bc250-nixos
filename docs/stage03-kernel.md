# Build the MastaG stable kernel

The standalone x86_64 package uses the flake's locked nixpkgs Linux builder,
common NixOS configuration and module development output. CachyOS tag
`cachyos-7.3.8-1` peels to the kernel commit in [sources.nix](../bc250-kernel/sources.nix).
The other four entries pin the audited MastaG snapshot and the three hwmon
sources its prepare script requires (nct6687d, VRM v1.1.0, memory v1.0.0).
Each hash covers the compressed archive bytes. Only source references enter
this repository. See the [source audit](v0.1-provenance.md).

The builder dry-runs each of the 45 numbered stable patches against the result
of the preceding patches, then applies it with GNU patch and zero fuzz. A
line-number offset is accepted only with matching context. The pinned series
had 36 offset hunks on the apply pass, from -11 to +127 lines. Patch 0043
changes core memory management and 0044 consumes the exports in AMDGPU.
As in MastaG's recipe, bc250_memory has no automatic DMI load alias.

## Reproduce on an x86_64-linux Nix builder

From the PR checkout, with flakes enabled, run in Bash:

```bash
set -euo pipefail
git rev-parse HEAD
nix flake check --no-build --no-update-lock-file
nix build --no-link --no-update-lock-file .#bc250-acpi-fix
nix eval --raw .#bc250-kernel.drvPath
nix build -L --no-link .#bc250-kernel.src
nix build -L --out-link kernel-config .#bc250-kernel.configfile
grep -Fx CONFIG_HSA_AMD=y kernel-config
for option in DRM_AMDGPU SENSORS_NCT6687 SENSORS_BC250_VRM SENSORS_BC250_MEMORY; do
  grep -Fx "CONFIG_$option=m" kernel-config
done
imageOut=$(nix build --no-link --print-out-paths --no-update-lock-file '.#bc250-kernel^out')
modulesOut=$(nix build --no-link --print-out-paths --no-update-lock-file '.#bc250-kernel^modules')
devOut=$(nix build --no-link --print-out-paths --no-update-lock-file '.#bc250-kernel^dev')
release=$(nix eval --raw .#bc250-kernel.modDirVersion)
test -s "$imageOut/bzImage"
modules=$modulesOut/lib/modules/$release
headers=$devOut/lib/modules/$release/build
test -s "$headers/Module.symvers"
for symbol in zap_special_vma_range_batched tlb_gather_mmu_alloc tlb_finish_mmu_free; do
  awk -v s="$symbol" '$2 == s { found=1 } END { exit !found }' "$headers/Module.symvers"
done
for module in amdgpu nct6687 bc250_vrm bc250_memory; do
  test "$(find -L "$modules" -name "$module.ko*" | wc -l)" -eq 1
done
nix path-info --json "$imageOut" "$modulesOut" "$devOut" | tee kernel-outputs.json
```

Keep kernel-outputs.json with the image, modules and development output paths and their NAR hashes. To check bit reproducibility, build
the same revision and lock on a second independent builder with substitution
disabled for the kernel and compare all three hashes.

## Hosted build

Apply the `build-bc250-kernel` label to a same-repository PR to build its
current head. Remove and reapply that label to test a later head. A new
opt-in cancels an overlapping build for the same branch. The Actions log
records disk space, build time on success, output paths and NAR hashes.
Once the workflow is present on the default branch, maintainers can also
select **Manual BC250 kernel build** under Actions and choose a branch.

## BC-250 acceptance record for issue #3

- In a disposable consumer configuration pinned to this checkout and its
  nixpkgs, set `boot.kernelPackages = pkgs.linuxPackagesFor inputs.bc250.packages.x86_64-linux.bc250-kernel;`.
  Use the kernel’s in-tree AMDGPU and nct6687 providers. In this disposable configuration,
  disable `hardware.bc250.features.gpuPatches.enable`, `hardware.bc250-amdgpu.enable`
  and `hardware.bc250.features.sensors.enable`; check that `boot.extraModulePackages`
  has no external AMDGPU or nct6687d provider.
  Build the system toplevel and its initial ramdisk. Inspect the initrd for the
  board's root-storage drivers and required firmware. Record both store paths.
- On the owner's scheduled board test, retain a known-good boot generation.
  Record candidate generation, kernel release, root mount and boot journal.
  Confirm PCI binding to amdgpu, working display, render node and absence of
  GPU resets during a repeated graphics workload.
- During later integrated testing, verify the virtual connector’s EDID and preferred
  mode, then capture and play back a stream from it. Record connector enumeration
  and stream playback separately from physical display results.
- Check /dev/kfd and confirm rocminfo enumerates the BC-250 GPU. Run a known
  compute workload, check its output and record any AMDGPU/KFD faults.
- Build an external module against this exact kernel development output.
  Record vermagic, load it on the test generation and verify its function.
- Boot the retained generation and confirm its previous kernel, root mount and
  working graphics. Attach the results to issue #3 before accepting the stage.
