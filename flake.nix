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
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          # The page and the packages of Perspective that it loads, without the records.
          site = pkgs.linkFarm "site" {
            "index.html" = ./page/index.html;
            "index.js" = ./page/index.js;
            "@perspective-dev" = "${pkgs.callPackage ./page/perspective.nix { }}/@perspective-dev";
          };
        in
        {
          devkit.checks = {
            flake.command = "nix flake check --quiet";
          };

          # The flake check builds, and so lints, every command, even those that no check runs, and
          # the site with the packages of Perspective, whose hashes it checks.
          checks = lib.mapAttrs (_: command: command.command.run) config.devkit.commands // {
            inherit site;
          };

          packages = { inherit site; };
        };
    };
}
