{
  lib,
  stdenv,
  buildGoModule,
  fetchFromGitHub,
  versionCheckHook,
}:

# Terminal-only magpie (upstream's `magpie-cli` release asset): the gateway,
# TUI and web UI without the desktop app, so no GTK/WebKit in the closure.
# packages/magpie builds the desktop app from the same src and vendorHash.
buildGoModule (finalAttrs: {
  pname = "magpie-cli";
  version = "0.1.7117";

  src = fetchFromGitHub {
    owner = "yetone";
    repo = "magpie";
    tag = "v${finalAttrs.version}";
    hash = "sha256-HTii7mNvwMbgbW0ejAzp0jOWGQtLUlR9A7zPp73V0Kg=";
  };

  vendorHash = "sha256-abIR7/UhljflfPlRyKOJRUlT2VRpG/ytAW1ADlv4GSU=";

  subPackages = [ "." ];

  env.CGO_ENABLED = 0;

  tags = [
    "nogui"
    "packedassets"
    "packedhelper"
  ];

  ldflags = [
    "-s"
    "-w"
    "-X=main.version=${finalAttrs.version}"
  ];

  # As upstream's release targets do: embed the web UI, data snapshots and
  # chat page packed, on macOS build with the runtime overlay that returns
  # freed heap to the OS, and embed the small program plugins start helpers as.
  preBuild = ''
    go run ./build/assetpack internal/gui/assets internal/gui/assets.zip
    go run ./build/datapack
    go run ./build/chatpack internal/gateway/chatpage/chat-demo-v0.1.1.zip internal/gateway/chatpage/chat-demo.packed.zip
  ''
  + lib.optionalString stdenv.hostPlatform.isDarwin ''
    export GOFLAGS="$GOFLAGS $(sh build/darwin/footprint-overlay.sh "$TMPDIR/overlay")"
  ''
  + ''
    CGO_ENABLED=0 go build -buildvcs=false -ldflags="-s -w" -o internal/helperexe/helper.bin ./internal/helperexe/cmd
    sha256sum internal/helperexe/helper.bin | cut -c1-64 > internal/helperexe/helper.sum
  '';

  # preBuild is inherited by the vendoring derivation, where it cannot run.
  overrideModAttrs = _: { preBuild = ""; };

  # The test suite drives real agent CLIs, the network and the user's home.
  doCheck = false;

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.category = "Utilities";

  meta = with lib; {
    description = "Local gateway that routes any coding agent to any model provider (terminal-only build)";
    homepage = "https://usemagpie.ai";
    changelog = "https://github.com/yetone/magpie/releases/tag/v${finalAttrs.version}";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ fromSource ];
    maintainers = with maintainers; [ ];
    mainProgram = "magpie";
    platforms = platforms.linux ++ platforms.darwin;
  };
})
