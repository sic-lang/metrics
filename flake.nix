{
  description = "Metrics of the repositories of the Sic programming language";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    devkit = {
      url = "github:sic-lang/devkit";
      inputs.flake-parts.follows = "flake-parts";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = with inputs.devkit.flakeModules; [
        checks
        claude-code
        commands
        commits
        editorconfig
        envrc
        files
        github-actions
        licenses
        nix
        setups
        shell
        yaml
      ];
      # The popular systems for which all the tools are in nixpkgs' binary cache.
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      perSystem =
        { config, pkgs, ... }:
        let
          inherit (config.devkit) mkCommand;
        in
        {
          devkit = {
            commands = {
              collect = {
                command = mkCommand {
                  name = "collect";
                  packages = [
                    pkgs.gh
                    pkgs.jq
                    pkgs.miller
                  ];
                  text = ''
                    JOBS_PROGRAM=${./collector/jobs.jq}
                  ''
                  + builtins.readFile ./collector/collect.sh;
                };
                description = "Append the new jobs to the records: collect <records>";
              };
              freshness = {
                command = mkCommand {
                  name = "freshness";
                  packages = [ pkgs.miller ];
                  text = builtins.readFile ./collector/freshness.sh;
                };
                description = "Check the gap before the last collection: freshness <records>";
              };
            };
            checks.flake.command = "nix flake check --quiet";
          };
        };
    };
}
