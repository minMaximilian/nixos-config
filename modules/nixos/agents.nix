{
  lib,
  pkgs,
  ...
}: let
  zaiCredential = pkgs.writeShellScript "claude-zai-credential" ''
    set +x
    config_dir="''${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
    token=

    if [[ -f "$config_dir/zai-token" ]]; then
      token="$(<"$config_dir/zai-token")" || exit 1
    elif [[ -r "$config_dir/settings.json" ]]; then
      # Keep existing authentication working without ingesting user settings into Nix.
      token="$(${lib.getExe pkgs.jq} -er '.env.ANTHROPIC_AUTH_TOKEN | strings | select(length > 0)' \
        "$config_dir/settings.json" 2>/dev/null)" || token=
    fi

    if [[ -z "''${token:-}" ]]; then
      printf '%s\n' 'Claude Code: no z.ai token; provision zai-token (0600) in the Claude configuration directory.' >&2
      exit 1
    fi
    printf '%s\n' "$token"
  '';
in {
  # https://code.claude.com/docs/en/managed-settings#deploy-a-managed-settings-file
  environment.etc."claude-code/managed-settings.json" = {
    mode = "0444";
    text = builtins.toJSON {
      theme = "dark";
      allowedProviders = ["customEndpoint"];
      apiKeyHelper = "${zaiCredential}";
      env = {
        # Let the helper own auth even when the legacy settings still define it.
        ANTHROPIC_AUTH_TOKEN = "";
        ANTHROPIC_BASE_URL = "https://api.z.ai/api/anthropic";
        API_TIMEOUT_MS = "3000000";
      };
    };
  };

  # Codex 0.170 requires read-only in the legacy allowlist even when the
  # managed default is the workspace profile. Leave ~/.codex/config.toml
  # writable for project trust, application bookkeeping, and other settings.
  environment.etc."codex/requirements.toml".text = ''
    allowed_approval_policies = ["never"]
    allowed_sandbox_modes = ["read-only", "workspace-write"]
    default_permissions = ":workspace"

    [allowed_permission_profiles]
    ":read-only" = true
    ":workspace" = true
  '';
}
