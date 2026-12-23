{
  description = "Pulse — Linux system monitor written in Blood";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      mkPulse =
        pkgs:
        pkgs.stdenv.mkDerivation (finalAttrs: {
          pname = "pulse";
          version = "0.1.0";

          src = pkgs.fetchurl {
            url = "https://github.com/ANSHSINGH050404/Pulse/releases/download/v${finalAttrs.version}/pulse-v${finalAttrs.version}-linux-x86_64.tar.gz";
            hash = "sha256-LwYo1TVYJp+MtPuRgS2CX9X8r5PIkptfMTpsaFYNL6U=";
          };

          sourceRoot = "pulse-v${finalAttrs.version}-linux-x86_64";

          nativeBuildInputs = [ pkgs.autoPatchelfHook ];
          buildInputs = [ pkgs.stdenv.cc.libc ];

          dontConfigure = true;
          dontBuild = true;

          installPhase = ''
            runHook preInstall
            install -Dm755 pulse "$out/bin/pulse"
            install -Dm644 LICENSE "$out/share/licenses/pulse/LICENSE"
            install -Dm644 README.md "$out/share/doc/pulse/README.md"
            runHook postInstall
          '';

          meta = {
            description = "Linux system monitor written in Blood";
            homepage = "https://github.com/ANSHSINGH050404/Pulse";
            license = pkgs.lib.licenses.mit;
            mainProgram = "pulse";
            platforms = pkgs.lib.platforms.linux;
          };
        });
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          pulse = mkPulse pkgs;
        in
        {
          inherit pulse;
          default = pulse;
        }
      );

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/pulse";
        };
      });

      checks = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          pulse = self.packages.${system}.default;
        in
        {
          pulse-smoke = pkgs.runCommand "pulse-smoke" { } ''
            test "$(${pulse}/bin/pulse --version)" = "Pulse ${pulse.version}"
            ${pulse}/bin/pulse --help | grep -q "Usage: pulse"
            touch "$out"
          '';
        }
      );

      formatter = forAllSystems (system: (import nixpkgs { inherit system; }).nixfmt);
    };
}
