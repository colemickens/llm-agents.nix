{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  gitMinimal,
  jq,
  aws-lc,
  cacert,
  dbus,
  versionCheckHook,
}:

let
  # Upstream and its companion crates (clankerdiff-*, foxfire-*, rouge-*)
  # target Rust 1.100 and use library/language features stabilized in 1.100.
  # Until nixpkgs ships rustc >= 1.100, opt those crates into the feature gates
  # with RUSTC_BOOTSTRAP=1.
  needsRust1100Compat = lib.versionOlder rustPlatform.rust.rustc.version "1.100";
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "aether";
  version = "0.10.22";

  src = fetchFromGitHub {
    owner = "contextbridge";
    repo = "aether";
    tag = "aether-agent-cli-v${finalAttrs.version}";
    hash = "sha256-6cdxFkavJvcwMSLaSaiSPfVhPWfXvus37AFizF7lRJ4=";
  };

  cargoHash = "sha256-MhAiCdm2Nbw6TOxlHuxNC+0W3gsZd/mtLagRtDNEun8=";

  postPatch = lib.optionalString needsRust1100Compat ''
    vendorDir="$NIX_BUILD_TOP/$(stripHash "$cargoDeps")/source-registry-0"
    crates=(crates/*)
    while IFS= read -r manifest; do
      crates+=("$(dirname "$manifest")")
    done < <(grep -rlE '^rust-version = "1\.100' "$vendorDir" --include=Cargo.toml)

    for crate in "''${crates[@]}"; do
      for entry in "$crate/src/lib.rs" "$crate/src/main.rs"; do
        if [[ -f "$entry" ]]; then
          sed -i '1i #![feature(trim_prefix_suffix, never_type, vec_from_fn, bool_toggle, drop_guard)]' "$entry"
        fi
      done
    done
  '';

  cargoBuildFlags = [
    "--package"
    "aether-agent-cli"
  ]
  ++ lib.optionals needsRust1100Compat [ "--ignore-rust-version" ];
  cargoTestFlags = finalAttrs.cargoBuildFlags;

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    aws-lc
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ dbus ];

  env = {
    AWS_LC_SYS_USE_SYSTEM = "1";
  }
  // lib.optionalAttrs needsRust1100Compat {
    RUSTC_BOOTSTRAP = 1;
  };

  # The LLM provider HTTP client loads native root certificates at construction,
  # and the sandbox has none, so most integration tests panic without a bundle.
  nativeCheckInputs = [
    cacert
    gitMinimal
    jq
  ];

  # Websocket tests assert that a port they just released refuses connections;
  # in parallel, another test's server can rebind it.
  dontUseCargoParallelTests = true;

  checkFlags = [
    # writes a script with a #!/bin/bash shebang, which the sandbox lacks
    "--skip=mcp_command::coding_bash_composes_real_cli_with_jq_pipes_redirects_and_scripts"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.category = "AI Coding Agents";

  meta = {
    description = "Open source AI coding agent with TUI, headless, and ACP server modes";
    homepage = "https://aether-agent.io";
    changelog = "https://github.com/contextbridge/aether/releases/tag/aether-agent-cli-v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    maintainers = with lib.maintainers; [ colemickens ];
    mainProgram = "aether";
    platforms = lib.platforms.unix;
  };
})
