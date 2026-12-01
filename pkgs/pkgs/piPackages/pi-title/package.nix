{
  lib,
  stdenvNoCC,
  fetchurl,
  nodejs,
  src,
}:
let
  package = lib.importJSON "${src}/extensions/title/package.json";

  # Bun's generated lock file has trailing commas on separate lines from
  # their closing brackets. This is not a general JSONC parser.
  normalizeBunLock =
    text:
    let
      lines = builtins.filter (line: line != "") (map lib.strings.trim (lib.splitString "\n" text));
      count = builtins.length lines;
    in
    lib.concatStringsSep "\n" (
      lib.imap0 (
        i: line:
        if
          i + 1 < count
          && (
            lib.hasPrefix "}" (builtins.elemAt lines (i + 1))
            || lib.hasPrefix "]" (builtins.elemAt lines (i + 1))
          )
        then
          lib.removeSuffix "," line
        else
          line
      ) lines
    );

  lock = builtins.fromJSON (normalizeBunLock (builtins.readFile "${src}/bun.lock"));
  entry = lock.packages.jsonc-parser;
  jsoncParserVersion = lib.removePrefix "jsonc-parser@" (builtins.elemAt entry 0);
  jsoncParserHash = builtins.elemAt entry 3;

  jsoncParser = fetchurl {
    url = "https://registry.npmjs.org/jsonc-parser/-/jsonc-parser-${jsoncParserVersion}.tgz";
    hash = jsoncParserHash;
  };
in
assert package.name == "pi-title";
assert builtins.attrNames (package.dependencies or { }) == [ "jsonc-parser" ];
assert (package.optionalDependencies or { }) == { };
assert builtins.isList entry && builtins.length entry == 4;
assert lib.hasPrefix "jsonc-parser@" (builtins.elemAt entry 0);
assert jsoncParserVersion != "";
assert builtins.elemAt entry 1 == "";
assert builtins.elemAt entry 2 == { };
assert lib.hasPrefix "sha512-" jsoncParserHash;
(stdenvNoCC.mkDerivation {
  inherit src;

  pname = "pi-title";
  inherit (package) version;

  nativeBuildInputs = [ nodejs ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    (
      cd extensions/title
      npm pack --offline --ignore-scripts --cache "$TMPDIR/npm-cache" --pack-destination "$TMPDIR"
    )

    mkdir -p "$out"
    tar -xzf "$TMPDIR/$pname-$version.tgz" --strip-components=1 -C "$out"

    mkdir -p "$out/node_modules/jsonc-parser"
    tar -xzf ${jsoncParser} --strip-components=1 -C "$out/node_modules/jsonc-parser"

    runHook postInstall
  '';

  doInstallCheck = true;

  installCheckPhase = ''
    runHook preInstallCheck

    ${lib.getExe' nodejs "node"} ${./install-check.mjs} "$out"

    runHook postInstallCheck
  '';

  meta = {
    description = "Automatic session titles for the Pi coding agent";
    homepage = "https://github.com/brettinternet/pi-extensions";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
  };
})
