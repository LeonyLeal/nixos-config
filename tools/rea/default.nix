{pkgs ? (builtins.getFlake "path:${toString ../..}").inputs.nixpkgs.legacyPackages.x86_64-linux}: let
  inherit (pkgs) lib;

  # REA verifies its native bridge against this release. Keep NixOS ELF fixes.
  ghidra = pkgs.ghidra-bin.overrideAttrs (old: {
    version = "12.1.4";
    src = pkgs.fetchurl {
      url = "https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.1.4_build/ghidra_12.1.4_PUBLIC_20260921.zip";
      hash = "sha256-3axJ+QPanVusgz5cx5OVCYucM8/TJ5vl8xvQA4fS1Ns=";
    };
    nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.unzip];
  });

  jadxHeadless = pkgs.fetchurl {
    url = "https://github.com/1013503897/jadx-headless-mcp/releases/download/v0.7.1/jadx-headless-mcp-0.7.1-all.jar";
    hash = "sha256-bl6s9QC2QpK/tzxJeXwZWPbuRGRuQ+hoA5rn/rVz/3U=";
  };

  runtime = pkgs.buildNpmPackage {
    pname = "quest-rea-runtime";
    version = "6.7.0";
    src = lib.fileset.toSource {
      root = ./.;
      fileset = lib.fileset.unions [./package.json ./package-lock.json];
    };
    nodejs = pkgs.nodejs_24;
    npmDepsHash = "sha256-9O7K3wANH8FOHEtLA2NocEvxbayn016Jx8b73mzYZlQ=";
    npmFlags = ["--ignore-scripts"];
    npmInstallFlags = ["--omit=optional"];
    dontNpmBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/rea"
      cp -r node_modules "$out/lib/rea/"
      runHook postInstall
    '';
  };

  launcher = pkgs.writeShellApplication {
    name = "rea";
    runtimeInputs = with pkgs; [nodejs_24 jdk21 procps coreutils android-tools];
    text = ''
      export JAVA_HOME=${lib.escapeShellArg pkgs.jdk21.home}
      export GHIDRA_INSTALL_DIR=${lib.escapeShellArg "${ghidra}/lib/ghidra"}
      export REA_JADX_MCP_JAR=${lib.escapeShellArg (toString jadxHeadless)}
      exec node ${runtime}/lib/rea/node_modules/rea-agents/scripts/rea.mjs "$@"
    '';
  };
in
  pkgs.symlinkJoin {
    name = "quest-rea-tools-6.7.0";
    paths = [launcher ghidra pkgs.jadx];
    postBuild = ''
      mkdir -p "$out/share/rea"
      ln -s ${runtime}/lib/rea/node_modules/rea-agents/skills/reverse-engineer-anything "$out/share/rea/skill"
    '';
    meta.description = "REA with pinned Ghidra and JADX engines for Quest research";
  }
