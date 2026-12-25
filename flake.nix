{
  description = "Caveman Browse — token-efficient browser automation and MCP server";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      package = { lib, buildGoModule, makeWrapper, chromium }:
        buildGoModule {
          pname = "caveman-browse";
          version = (builtins.fromJSON (builtins.readFile ./package.json)).version;
          src = lib.cleanSource self.outPath;

          vendorHash = "sha256-7PmdN3EMpcnpuzLNOGr2DaldqDin9ckasDqpXMSHwgY=";
          subPackages = [ "cmd/caveman-browse" ];
          env.CGO_ENABLED = 1;
          nativeBuildInputs = [ makeWrapper ];

          # Check all Go packages, not just the CLI entry point.
          checkPhase = ''
            runHook preCheck
            export HOME="$TMPDIR"
            go vet ./...
            go test -trimpath=false ./...
            runHook postCheck
          '';

          postInstall = ''
            install -Dm644 skills/caveman-browse/SKILL.md \
              "$out/share/agents/skills/caveman-browse/SKILL.md"
          '' + lib.optionalString (chromium != null) ''
            wrapProgram "$out/bin/caveman-browse" \
              --set-default CAVEMAN_BROWSE_CHROME "${lib.getExe chromium}"
          '';

          meta = {
            description = "Token-efficient browser automation and MCP server";
            homepage = "https://github.com/JuliusBrussee/caveman-browse";
            license = lib.licenses.asl20;
            mainProgram = "caveman-browse";
            platforms = systems;
          };
        };
    in
    {
      overlays.default = final: prev: {
        caveman-browse = final.callPackage package { };
      };

      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          caveman-browse = pkgs.callPackage package { };
        in
        {
          inherit caveman-browse;
          default = caveman-browse;
        });

      checks = forAllSystems (system: {
        caveman-browse = self.packages.${system}.caveman-browse;
      });
    };
}
