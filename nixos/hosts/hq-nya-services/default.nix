{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/server-vm.nix
  ];

  services.tailscale.useRoutingFeatures = "server";
  services.tailscale.extraSetFlags = [ "--advertise-exit-node" ];

  time.timeZone = "Asia/Shanghai";

  systemd.services.nixos-upgrade.serviceConfig.TimeoutStartSec = "3h";

  boot.loader.grub.device = "/dev/sda";

  system.stateVersion = "25.05";
}
