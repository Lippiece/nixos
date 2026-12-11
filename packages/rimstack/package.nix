{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  coreutils,
  git,
  gnutar,
  gzip,
  nix-update-script,
  pkg-config,
  qt6,
  steam-run-free,
}: let
  qtBuildEnv = qt6.env "qt6-rimstack" [qt6.qtdeclarative];
  # Tests copy sleep to RimWorld. The multicall binary relies on argv[0],
  # so use a standalone executable.
  testCoreutils = coreutils.override {singleBinary = false;};
  externalRunner = steam-run-free.override {privateTmp = false;};
in
  rustPlatform.buildRustPackage (finalAttrs: {
    pname = "rimstack";
    version = "1.2.1";

    __structuredAttrs = true;

    src = fetchFromGitHub {
      owner = "TheForgotten69";
      repo = "RimStack";
      tag = "v${finalAttrs.version}";
      hash = "sha256-LlAtYwHUQgoVG+9PP4ghexfEvyaDqidiTsKqitFT5y4=";
    };

    cargoHash = "sha256-7XmStLxTFc+tnuhNgKa/MasIEAxUi3YVUvR5u9rNbVw=";

    patches = [
      # ./disable-desktop-install.patch
      ./steam-run.patch
    ];

    postPatch = lib.optionalString stdenv.hostPlatform.isLinux ''
      substituteInPlace \
        crates/app/src/workspace/load_order/tests.rs \
        crates/core/src/sources/maintenance.rs \
        --replace-fail '"/bin/sleep"' '"${lib.getExe' testCoreutils "sleep"}"'
    '';

    nativeBuildInputs = [
      pkg-config
      qt6.wrapQtAppsHook
    ];

    buildInputs =
      [
        qt6.qtbase
        qt6.qtdeclarative
        qt6.qtsvg
      ]
      ++ lib.optionals stdenv.hostPlatform.isLinux [qt6.qtwayland];

    doCheck = false;

    # CXX-Qt needs a shared Qt prefix. Use qmake from qtBuildEnv.
    # Set QMAKE here because the Qt setup hook overwrites it.
    preConfigure = ''
      export QMAKE=${qtBuildEnv}/bin/qmake
    '';

    env =
      {
        QT_QPA_PLATFORM = "offscreen";
      }
      // lib.optionalAttrs stdenv.hostPlatform.isDarwin {
        NIX_CFLAGS_COMPILE = "-F${qtBuildEnv}/lib";
      };

    postInstall = ''
      install -Dm644 crates/app/assets/rimstack.desktop $out/share/applications/rimstack.desktop
      install -Dm644 crates/app/assets/rimstack.svg $out/share/icons/hicolor/scalable/apps/rimstack.svg
    '';

    qtWrapperArgs =
      [
        "--prefix"
        "PATH"
        ":"
        (lib.makeBinPath [
          git
          gnutar
          gzip
        ])
      ]
      ++ lib.optionals stdenv.hostPlatform.isLinux [
        "--set"
        "RIMSTACK_LAUNCHER"
        (lib.getExe externalRunner)
      ];

    passthru.updateScript = nix-update-script {};

    meta = {
      description = "Fast mod manager for RimWorld";
      homepage = "https://github.com/TheForgotten69/RimStack";
      changelog = "https://github.com/TheForgotten69/RimStack/releases/tag/v${finalAttrs.version}";
      license = lib.licenses.gpl3Plus;
      maintainers = with lib.maintainers; [
        neolouker
        adda
      ];
      mainProgram = "rimstack";
      platforms = ["x86_64-linux"] ++ lib.platforms.darwin;
    };
  })
