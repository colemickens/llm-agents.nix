{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  cmake,
  git,
  makeWrapper,
  pkg-config,
  alsa-lib,
  ps,
  ripgrep,
  sqlite,
  zstd,
  versionCheckHook,
  versionCheckHomeHook,
  writableTmpDirAsHomeHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "claurst";
  version = "0.2.1";

  src = fetchFromGitHub {
    owner = "Kuberwastaken";
    repo = "claurst";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ZJWOTJyrdkzzxpIRPvbgRJh2gqEfGwPs7FQ/W3FD8aQ=";
  };

  sourceRoot = "${finalAttrs.src.name}/src-rust";

  cargoHash = "sha256-HaUQv+wAKlEmOkjq6kAZej9Ffn3lfmH6PouZPA/VN7U=";

  cargoBuildFlags = [
    "--package"
    "claurst"
  ];
  cargoTestFlags = [ "--workspace" ];

  nativeBuildInputs = [
    # btls-sys (wreq's TLS stack) compiles its bundled BoringSSL with cmake
    # and generates bindings with bindgen; its build script applies patches
    # to the BoringSSL tree with git.
    cmake
    git
    rustPlatform.bindgenHook
    makeWrapper
    # nixpkgs' cargoSetupHook makes zstd-sys and libsqlite3-sys use
    # pkg-config and the system libraries, not their vendored copies.
    pkg-config
  ];

  buildInputs = [
    sqlite
    zstd
  ]
  # Voice input (cpal).
  ++ lib.optionals stdenv.hostPlatform.isLinux [ alsa-lib ];

  dontUseCmakeConfigure = true;

  nativeCheckInputs = [
    ps
    ripgrep
    writableTmpDirAsHomeHook
  ];

  # Tests mutate process-global state such as HOME; upstream CI runs them
  # serially too.
  dontUseCargoParallelTests = true;

  # Run commands under sandbox-exec, which cannot nest in the build sandbox.
  checkFlags = lib.optionals stdenv.hostPlatform.isDarwin [
    "--skip=pty_bash::tests::foreground_does_not_hang_on_detached_grandchild"
    "--skip=pty_bash::tests::seatbelt_confines_writes_to_the_workspace"
    "--skip=pty_bash::tests::timeout_kills_the_child"
  ];

  # File search in the TUI shells out to rg.
  postInstall = ''
    wrapProgram $out/bin/claurst \
      --suffix PATH : ${lib.makeBinPath [ ripgrep ]}
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    versionCheckHook
    versionCheckHomeHook
  ];

  passthru.category = "AI Coding Agents";

  meta = {
    description = "Multi-provider terminal coding agent written in Rust";
    homepage = "https://github.com/Kuberwastaken/claurst";
    changelog = "https://github.com/Kuberwastaken/claurst/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    maintainers = with lib.maintainers; [ colemickens ];
    mainProgram = "claurst";
    platforms = lib.platforms.unix;
  };
})
