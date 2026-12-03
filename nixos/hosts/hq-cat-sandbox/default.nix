{ lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/server-vm.nix
    ../../profiles/pve-disks.nix
  ];

  virtualisation.docker.daemon.settings.no-new-privileges = lib.mkForce false;

  # QUIC peers reach this host over the tailnet with datagrams over 1252 bytes.
  features.services.tailscale.mtu = 1380;

  time.timeZone = "America/Toronto";

  system.stateVersion = "25.05";
}
