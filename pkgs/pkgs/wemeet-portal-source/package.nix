{
  lib,
  stdenv,
  dbus,
  pkg-config,
  patchelf,
  writeShellScript,
}:
let
  loaderName = builtins.unsafeDiscardStringContext (
    builtins.baseNameOf stdenv.cc.bintools.dynamicLinker
  );
  checkScript = writeShellScript "wemeet-portal-source-check" (
    ''
      loaderName=${lib.escapeShellArg loaderName}
    ''
    + builtins.readFile ./wemeet-portal-source-check.sh
  );
in
stdenv.mkDerivation {
  pname = "wemeet-portal-source";
  version = "0.1.0";

  dontUnpack = true;
  doCheck = true;

  nativeBuildInputs = [
    pkg-config
    patchelf
  ];
  buildInputs = [ dbus ];

  buildPhase = ''
    runHook preBuild

    $CC -std=gnu11 -O2 -Wall -Wextra -shared -fPIC \
      $(pkg-config --cflags dbus-1) \
      -o libwemeet-portal-source.so ${./wemeet-portal-source.c} \
      -ldl -pthread

    $CC -std=gnu11 -O2 -Wall -Wextra \
      $(pkg-config --cflags dbus-1) \
      -o wemeet-portal-source-test ${./wemeet-portal-source-test.c} \
      $(pkg-config --libs dbus-1)

    runHook postBuild
  '';

  checkPhase = ''
    runHook preCheck

    env -u LD_PRELOAD ./wemeet-portal-source-test 1
    LD_PRELOAD=./libwemeet-portal-source.so ./wemeet-portal-source-test 3

    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 libwemeet-portal-source.so \
      "$out/lib/libwemeet-portal-source.so"

    install -Dm755 wemeet-portal-source-test \
      "$out/libexec/wemeet-portal-source-test"

    install -Dm755 ${checkScript} \
      "$out/bin/wemeet-portal-source-check"

    runHook postInstall
  '';

  postFixup = ''
    patchelf --remove-rpath "$out/lib/libwemeet-portal-source.so"
    patchelf --remove-rpath "$out/libexec/wemeet-portal-source-test"
  '';

  meta = {
    description = "Enable window sources in WeMeet ScreenCast Portal requests";
    platforms = lib.platforms.linux;
    mainProgram = "wemeet-portal-source-check";
  };
}
