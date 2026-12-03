{ lib, config, ... }:

let
  cfg = config.features.services.tailscale;
in
{
  options.features.services.tailscale = {
    enable = lib.mkEnableOption "Tailscale Mesh VPN";

    mtu = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      description = ''
        Tunnel MTU instead of Tailscale's 1280 default, for hosts whose QUIC
        peers need datagrams bigger than the 1252 bytes a 1280 tunnel carries.
        Keep it at least 80 below the smallest underlay MTU on the path.
      '';
    };
  };

  # Auth is done manually after first boot: sudo tailscale up --authkey <key>
  # The key is one-time; Tailscale state persists in /var/lib/tailscale afterwards.
  config = lib.mkIf cfg.enable {
    services.tailscale.enable = true;

    systemd.services.tailscaled.environment = lib.mkIf (cfg.mtu != null) {
      TS_DEBUG_MTU = toString cfg.mtu;
    };
  };
}
