{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  gitMinimal,
  jq,
  aws-lc,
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
  version = "0.10.3";

  src = fetchFromGitHub {
    owner = "contextbridge";
    repo = "aether";
    tag = "aether-agent-cli-v${finalAttrs.version}";
    hash = "sha256-Esb1Ezfs6orK3UwPu/WEqjdWDKiRt9SKZvby2dVOJU0=";
  };

  cargoHash = "sha256-W7UfWpUUJzXcJMkjqumAC8WbRhO9XjGPkzY0PKr5E7k=";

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

  nativeCheckInputs = [
    gitMinimal
    jq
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
