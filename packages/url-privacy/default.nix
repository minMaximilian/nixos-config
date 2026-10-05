{
  writeShellApplication,
  python3,
}:
writeShellApplication {
  name = "url-privacy";
  runtimeInputs = [python3];
  text = ''
    exec ${python3}/bin/python3 ${./url_privacy.py} "$@"
  '';
}
