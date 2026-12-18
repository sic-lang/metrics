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
          # The command collect with gh from the packages ghPackages, which the check of the
          # collector leaves empty so that its stand-in for gh comes first on PATH.
          collect =
            ghPackages:
            mkCommand {
              name = "collect";
              packages = ghPackages ++ [
                pkgs.jq
                pkgs.miller
              ];
              text = ''
                JOBS_PROGRAM=${./collector/jobs.jq}
              ''
              + builtins.readFile ./collector/collect.sh;
            };
          freshness = mkCommand {
            name = "freshness";
            packages = [ pkgs.miller ];
            text = builtins.readFile ./collector/freshness.sh;
          };
        in
        {
          devkit = {
            commands = {
              collect = {
                command = collect [ pkgs.gh ];
                description = "Append the new jobs to the records: collect <records>";
              };
              commit-records = {
                command = mkCommand {
                  name = "commit-records";
                  packages = [
                    pkgs.coreutils
                    pkgs.gh
                    pkgs.git
                    pkgs.jq
                    pkgs.miller
                  ];
                  text = builtins.readFile ./collector/commit.sh;
                };
                description = "Commit the new records: commit-records <records> <commit>";
              };
              freshness = {
                command = freshness;
                description = "Check the gap before the last collection: freshness <records>";
              };
            };
            checks = {
              collector.command = mkCommand {
                name = "check-collector";
                packages = [
                  (collect [ ]).run
                  freshness.run
                  (mkCommand {
                    name = "gh";
                    packages = [ pkgs.jq ];
                    text = builtins.readFile ./tests/gh.sh;
                  }).run
                  pkgs.jq
                  pkgs.libfaketime
                ];
                text = builtins.readFile ./tests/collector.sh;
              };
              flake.command = "nix flake check --quiet";
            };
            # The answers of the API that the check of the collector replays, and the records that
            # it compares, hold lines as long as their data.
            editorconfig.settings.sections."tests/collector/**".max_line_length = "unset";
          };
        };
    };
}
