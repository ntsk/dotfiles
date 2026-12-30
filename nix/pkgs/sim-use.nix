{ stdenv, lib, fetchurl }:

stdenv.mkDerivation rec {
  pname = "sim-use";
  version = "0.16.1";

  src = fetchurl {
    url = "https://github.com/lycorp-jp/sim-use/releases/download/v${version}/sim-use-v${version}.tar.gz";
    hash = "sha256-dmmpMptvaK7k0v8D1JLBhERhI3M65wCePiRuaqRiAi0=";
  };

  sourceRoot = ".";

  # The release binary is notarized; leave it and its resource bundles untouched
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -R sim-use SimUse_SimUse.bundle SimUse_AndroidBackend.bundle $out/libexec/
    cat > $out/bin/sim-use <<EOF
    #!/bin/bash
    exec "$out/libexec/sim-use" "\$@"
    EOF
    chmod +x $out/bin/sim-use
    runHook postInstall
  '';

  meta = {
    description = "CLI that lets AI agents see and operate iOS Simulators and Android devices";
    homepage = "https://github.com/lycorp-jp/sim-use";
    license = lib.licenses.asl20;
    mainProgram = "sim-use";
    platforms = [ "aarch64-darwin" "x86_64-darwin" ];
  };
}
