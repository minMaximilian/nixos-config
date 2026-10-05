{home}: let
  services = home.systemd.user.services;
  names = ["helium" "steam" "tidal" "vesktop"];
  check = name: let
    unit = services."autostart-${name}";
  in
    assert unit.Unit.X-SwitchMethod == "keep-old";
    assert unit.Service.RemainAfterExit;
    assert unit.Service.Type
    == (
      if name == "tidal"
      then "oneshot"
      else "exec"
    );
    assert unit.Unit.PartOf == ["graphical-session.target"];
    assert unit.Install.WantedBy == ["graphical-session.target"];
    assert builtins.length unit.Service.ExecStart == 1; true;
in
  assert home.systemd.user.startServices;
  assert builtins.attrNames home.myOptions.guiAutostart.applications == names;
    builtins.all check names
