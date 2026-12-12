{home}: let
  services = home.systemd.user.services;
  names = builtins.filter (name: builtins.match "autostart-.*" name != null) (builtins.attrNames services);
  check = name: let
    unit = services.${name};
  in
    assert unit.Unit.X-SwitchMethod == "keep-old";
    assert unit.Service.RemainAfterExit;
    assert unit.Service.Type == "exec";
    assert unit.Unit.PartOf == ["graphical-session.target"];
    assert unit.Install.WantedBy == ["graphical-session.target"];
    assert builtins.length unit.Service.ExecStart == 1; true;
in
  assert home.systemd.user.startServices;
  assert names
  == [
    "autostart-helium"
    "autostart-sonora"
    "autostart-steam"
    "autostart-vesktop"
  ];
    builtins.all check names
