{ config, ... }:

{
  features.core.enable = true;
  features.security.sops.enable = true;
  features.server.openssh = {
    enable = true;
    acceptEd25519Keys = true;
    authorizedKeyFiles = [ (../keys + "/${config.networking.hostName}.pub") ];
  };
  features.server.sakinaAccess.enable = true;
  features.virtualisation.docker.enable = true;
  features.services.tailscale.enable = true;
  features.user.suser.enable = true;

  boot.kernelParams = [ "console=ttyS0,115200" "console=tty1" ];

  services.qemuGuest.enable = true;

  system.autoUpgrade = {
    enable = true;
    flake = "github:Lumysia/Yggdrasil?dir=nixos";
    dates = "04:00";
    randomizedDelaySec = "30min";
    allowReboot = true;
    rebootWindow = {
      lower = "03:30";
      upper = "06:00";
    };
  };
}
