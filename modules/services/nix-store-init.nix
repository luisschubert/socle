{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.services.nix-store-init;
in
{
  options.services.nix-store-init = {
    enable = mkEnableOption "Initialize Nix store database on first boot for SD card systems";

    markerFile = mkOption {
      type = types.str;
      default = "/var/lib/nix-store-initialized";
      description = "Path to the marker file that indicates initialization has completed";
    };
  };

  config = mkIf cfg.enable {
    systemd.services.nix-store-init = {
      description = "Initialize Nix store database for runtime use";
      wantedBy = [ "multi-user.target" ];
      after = [ "local-fs.target" ];
      before = [ "nix-daemon.service" ];

      unitConfig = {
        ConditionPathExists = "!${cfg.markerFile}";
      };

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };

      script = ''
        echo "Verifying Nix store database for runtime use..."
        ${pkgs.nix}/bin/nix-store --verify --check-contents || \
        ${pkgs.nix}/bin/nix-store --verify --repair || true

        # Mark as initialized
        touch ${cfg.markerFile}
        echo "Nix store database initialized"
      '';
    };
  };
}

