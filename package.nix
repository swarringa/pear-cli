{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  unzip,
  autoPatchelfHook,
}:

let
  sources = lib.importJSON ./sources.json;
  inherit (sources) version;
  system = stdenvNoCC.hostPlatform.system;
  source = sources.${system} or (throw "pear: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "pear";
  inherit version;

  src = fetchurl {
    url = "https://github.com/holepunchto/pear/releases/download/v${version}/${source.asset}";
    inherit (source) hash;
  };

  nativeBuildInputs = [ unzip ] ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];

  # libgcc_s; glibc is provided by autoPatchelfHook's default search path.
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;
  # The JS bundle is embedded in the executable; leave it untouched.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 pear $out/bin/pear
    runHook postInstall
  '';

  # pear unpacks prebuilt native addons (sodium-native, rocksdb-native,
  # udx-native, ...) into $TMPDIR at runtime and dlopen()s them. Those need
  # libstdc++.so.6, which autoPatchelfHook cannot see at build time. Making
  # the executable itself depend on libstdc++ preloads the store copy, so the
  # addons' NEEDED entries resolve by soname. Runs before autoPatchelfHook
  # (postFixup), which then adds the matching RPATH entry.
  preFixup = lib.optionalString stdenvNoCC.hostPlatform.isLinux ''
    patchelf --add-needed libstdc++.so.6 $out/bin/pear
  '';

  meta = {
    description = "CLI for the Pear peer-to-peer runtime by Holepunch";
    longDescription = ''
      Prebuilt `pear` binary from the official GitHub releases.

      Note: pear's sidecar has a built-in self-updater that downloads new
      builds into ~/.config/pear and tries to swap them over its own
      executable. Inside the read-only Nix store this swap fails (harmlessly);
      upgrade by bumping sources.json instead (see update.sh).
    '';
    homepage = "https://docs.pears.com";
    changelog = "https://github.com/holepunchto/pear/releases/tag/v${version}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "pear";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
  };
}
