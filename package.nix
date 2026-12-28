{
  lib,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
  unzip,
}:

let
  sources = lib.importJSON ./sources.json;
  inherit (sources) version;
  inherit (stdenvNoCC.hostPlatform) system;
  source =
    sources.platforms.${system} or (throw "anthropic-cli: no release binary packaged for ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "anthropic-cli";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anthropics/anthropic-cli/releases/download/v${version}/ant_${version}_${source.asset}";
    inherit (source) hash;
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    installShellFiles
    unzip
  ];

  # Stripping would invalidate the macOS code signature.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 ant "$out/bin/ant"
    installManPage man/man1/ant.1.gz
    installShellCompletion completions/ant.{bash,fish,zsh}

    runHook postInstall
  '';

  # versionCheckHook ignores the exit status and accepts substrings, so check explicitly.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    cmp ant "$out/bin/ant"

    reported="$("$out/bin/ant" --version)"
    if [[ "$reported" != "ant version $version" ]]; then
      echo "expected 'ant version $version', got '$reported'" >&2
      exit 1
    fi

    runHook postInstallCheck
  '';

  meta = {
    description = "Official CLI for the Claude API";
    homepage = "https://github.com/anthropics/anthropic-cli";
    changelog = "https://github.com/anthropics/anthropic-cli/releases/tag/v${version}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "ant";
    platforms = lib.attrNames sources.platforms;
  };
}
