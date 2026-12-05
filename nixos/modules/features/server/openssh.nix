{ lib, config, ... }:

let
  cfg = config.features.server.openssh;
  join = lib.concatStringsSep ",";

  postQuantumKex = [
    "mlkem768x25519-sha256"
    "sntrup761x25519-sha512"
    "sntrup761x25519-sha512@openssh.com"
  ];
  postQuantumSignatures = [ "ssh-mldsa44-ed25519" ];
in
{
  options.features.server.openssh = {
    enable = lib.mkEnableOption "OpenSSH Server";

    authorizedKeyFiles = lib.mkOption {
      type = lib.types.listOf lib.types.path;
      default = [ ];
      description = "Files of public keys allowed to log in as suser.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.openssh = {
      enable = true;
      hostKeys = [
        {
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
          type = "mldsa44-ed25519";
        }
      ];
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        KexAlgorithms = postQuantumKex;
        HostKeyAlgorithms = join postQuantumSignatures;
        PubkeyAcceptedAlgorithms = join postQuantumSignatures;
      };
    };

    users.users = lib.mkIf (cfg.authorizedKeyFiles != [ ]) {
      suser.openssh.authorizedKeys.keyFiles = cfg.authorizedKeyFiles;
    };
  };
}
