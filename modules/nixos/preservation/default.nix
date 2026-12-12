{inputs, ...}: {
  imports = [inputs.preservation.nixosModules.preservation];

  preservation = {
    enable = true;
    preserveAt."/persist" = {
      commonMountOptions = ["x-gvfs-hide"];
      directories = [
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
        }
        "/var/lib/bluetooth"
        "/var/lib/lastlog"
        "/var/lib/systemd/coredump"
        "/var/lib/postgresql"
        "/var/lib/systemd/timers"
        "/var/log"
      ];
      files = [
        {
          file = "/etc/machine-id";
          inInitrd = true;
        }
      ];
    };
  };

  services.journald.settings.Journal = {
    SystemMaxUse = "1G";
    MaxRetentionSec = "30day";
  };
  systemd.coredump.settings.Coredump.MaxUse = "1G";
  systemd.services.lastlog2-import.unitConfig.RequiresMountsFor = "/var/lib/lastlog";

  security.sudo.extraConfig = ''
    # rollback results in sudo lectures after each reboot
    Defaults lecture = never
  '';
  systemd.suppressedSystemUnits = ["systemd-machine-id-commit.service"];
}
