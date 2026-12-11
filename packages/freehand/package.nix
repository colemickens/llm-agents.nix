{
  lib,
  python3,
  fetchFromGitHub,
  fetchPypi,
  versionCheckHook,
  versionCheckHomeHook,
}:

let
  # Freehand pins anthropic>=1.13,<2 because SDK 2.x changes API-key
  # authentication (compatible endpoints still require x-api-key) and Vertex
  # defaults.
  anthropic-1 = python3.pkgs.anthropic.overridePythonAttrs (old: rec {
    version = "1.13.0";
    src = fetchPypi {
      inherit (old) pname;
      inherit version;
      hash = "sha256-rRHZu5ra/f6iYROUO83plz4qQ56+7abIn/Pj2Fuy9cE=";
    };
    doCheck = false;
  });
in
python3.pkgs.buildPythonApplication (finalAttrs: {
  pname = "freehand";
  version = "0.1.6";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "microsoft";
    repo = "FreeHand";
    tag = "v${finalAttrs.version}";
    hash = "sha256-bHKRg7i54s4xpOWMHIdHJSKW8hzW5cAtJ4647F1bAjs=";
  };

  build-system = with python3.pkgs; [
    setuptools
  ];

  dependencies = [
    anthropic-1
  ]
  ++ (with python3.pkgs; [
    pillow
    prompt-toolkit
    rich
  ]);

  optional-dependencies = {
    vertex = with python3.pkgs; [
      google-auth
      requests
    ];
  };

  pythonImportsCheck = [ "freehand" ];

  # Run fast provider/SDK tests to verify compatibility with pinned anthropic 1.x;
  # the full upstream suite takes >6m and relies on PTYs and `ps` unavailable in the sandbox.
  nativeCheckInputs = with python3.pkgs; [
    google-auth
    pytestCheckHook
    requests
  ];

  enabledTestPaths = [
    "tests/test_providers.py"
    "tests/test_azure.py"
    "tests/test_bedrock.py"
    "tests/test_vertex.py"
    "tests/test_large_attachments.py"
  ];

  # Drive a headless browser, which the sandbox lacks.
  disabledTests = [
    "test_browser_large_image"
    "test_large_image_errors_and_cancellation"
    "test_small_attachment_does_not_overtake_large_one"
  ];

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    versionCheckHook
    versionCheckHomeHook
  ];

  passthru.category = "AI Coding Agents";

  meta = {
    description = "Agent harness that leaves decisions and context management to the model";
    homepage = "https://microsoft.github.io/FreeHand/";
    changelog = "https://github.com/microsoft/FreeHand/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    maintainers = with lib.maintainers; [ colemickens ];
    mainProgram = "freehand";
    platforms = lib.platforms.unix;
  };
})
