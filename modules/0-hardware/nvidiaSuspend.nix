{ self, ... }: {
  # NixOS wires the NVIDIA userspace sleep services (nvidia-suspend /
  # nvidia-resume) only to systemd-suspend.service and
  # systemd-hibernate.service.  suspend-then-hibernate is a separate unit, so
  # without this the driver's procfs suspend interface is never primed and the
  # first S3 fails with "nv_pmops_suspend returns -5".
  #
  # The driver also ships a system-sleep hook that handles the extra
  # suspend -> hibernate transition performed by
  # systemd-suspend-then-hibernate.service.
  #
  # Guarded so hosts without NVIDIA, or hosts using the newer kernel suspend
  # notifier, are completely unaffected.
  flake.nixosModules.nvidiaSuspend =
    { lib, config, ... }:
    lib.mkIf
      (
        config.hardware.nvidia.enabled
        && config.hardware.nvidia.powerManagement.enable
        && !config.hardware.nvidia.powerManagement.kernelSuspendNotifier
      )
      {
        environment.etc."systemd/system-sleep/nvidia".source =
          "${config.hardware.nvidia.package}/lib/systemd/system-sleep/nvidia";

        systemd.services.nvidia-suspend = {
          before = [ "systemd-suspend-then-hibernate.service" ];
          requiredBy = [ "systemd-suspend-then-hibernate.service" ];
        };

        systemd.services.nvidia-resume = {
          after = [ "systemd-suspend-then-hibernate.service" ];
          requiredBy = [ "systemd-suspend-then-hibernate.service" ];
        };
      };
}
