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

    acceptEd25519Keys = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Keep accepting plain Ed25519 user keys while clients move to
        post-quantum keys.
      '';
    };

    authorizedKeyFiles = lib.mkOption {
      type = lib.types.listOf lib.types.path;
      default = [ ];
      description = "Files of public keys allowed to log in as suser.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        KexAlgorithms = postQuantumKex;
        HostKeyAlgorithms = join postQuantumSignatures;
        PubkeyAcceptedAlgorithms = join (
          postQuantumSignatures ++ lib.optional cfg.acceptEd25519Keys "ssh-ed25519"
        );
      };
    };

    users.users = lib.mkIf (cfg.authorizedKeyFiles != [ ]) {
      suser.openssh.authorizedKeys.keyFiles = cfg.authorizedKeyFiles;
    };
  };
}
