{
  ghidra-bin,
  openjdk25,
  python3,
  writeShellScriptBin,
}: let
  python = python3.withPackages (ps: [ps.mcp ps.pyghidra]);
in
  writeShellScriptBin "ghidra-inspect-mcp" ''
    # Keep user JVM flags (notably debug listeners) out of the stdio process.
    unset PYGHIDRA_DEBUG JAVA_TOOL_OPTIONS JDK_JAVA_OPTIONS _JAVA_OPTIONS
    export GHIDRA_INSTALL_DIR="${ghidra-bin}/lib/ghidra"
    export JAVA_HOME="${openjdk25.home}"
    export PATH="$JAVA_HOME/bin:$PATH"
    exec "${python}/bin/python3" -I ${./server.py} "$@"
  ''
