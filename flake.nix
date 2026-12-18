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
          inherit (config.devkit) mkCommand;
          # The page and the packages of Perspective that it loads, without the records.
          site = pkgs.linkFarm "site" {
            "index.html" = ./page/index.html;
            "index.js" = ./page/index.js;
            "@perspective-dev" = "${pkgs.callPackage ./page/perspective.nix { }}/@perspective-dev";
          };
          buildSite = mkCommand {
            name = "build-site";
            packages = [ pkgs.findutils ];
            text = ''
              if [[ $# -ne 2 ]]; then
                echo "usage: build-site <records> <output>" >&2
                exit 2
              fi
              records=$1
              output=$2
              mkdir -p "$output"
              if [[ -n $(ls -A "$output") ]]; then
                echo "build-site: $output is not empty" >&2
                exit 1
              fi
              cp -RL ${site}/. "$output"
              chmod -R u+w "$output"
              # The rows of every file of the jobs under the header that they share, none before the
              # first job is recorded.
              files=()
              if [[ -d $records/jobs ]]; then
                mapfile -d "" files < <(
                  find "$records/jobs" -type f -print0 | LC_ALL=C sort -z
                )
                wait "$!"
              fi
              {
                if [[ ''${#files[@]} -gt 0 ]]; then
                  header=$(head -n 1 "''${files[0]}")
                  echo "$header"
                  for file in "''${files[@]}"; do
                    if [[ $(head -n 1 "$file") != "$header" ]]; then
                      echo "build-site: the header of $file differs from that of ''${files[0]}" >&2
                      exit 1
                    fi
                    tail -n +2 "$file"
                  done
                fi
              } >"$output/jobs.csv"
              cp "$records/collections.csv" "$output/collections.csv"
            '';
          };
        in
        {
          devkit.commands.build-site = {
            command = buildSite;
            description = "Build the site from the records: build-site <records> <output>";
          };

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
