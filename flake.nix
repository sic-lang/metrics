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
          # The names of the predefined views, from their files views/{name}.json, in alphabetical
          # order, whose first is the view that the page restores at load.
          views =
            let
              names = map (lib.removeSuffix ".json") (lib.attrNames (builtins.readDir ./views));
            in
            lib.throwIf (lib.elem "index" names) "views/index.json is the list of the views" names;
          # The page, its predefined views with their list, and the packages of Perspective that it
          # loads, to which build-site adds the records.
          site =
            let
              perspective = pkgs.callPackage ./page/perspective.nix { };
              viewFile = name: lib.nameValuePair "views/${name}.json" ./views/${name}.json;
            in
            pkgs.linkFarm "site" (
              {
                "index.css" = ./page/index.css;
                "index.html" = ./page/index.html;
                "index.js" = ./page/index.js;
                "views/index.json" = config.devkit.formats.json.generate "index.json" views;
                "@perspective-dev" = "${perspective}/@perspective-dev";
              }
              // lib.genAttrs' views viewFile
            );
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
          devkit.commands = {
            build-site = {
              command = buildSite;
              description = "Build the site from the records: build-site <records> <output>";
            };
            collect = {
              command = collect [ pkgs.gh ];
              description = "Append the new jobs to the records: collect <records>";
            };
            commit-records = {
              command = mkCommand {
                name = "commit-records";
                packages = [
                  pkgs.gh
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

          # The answers of the API that the check of the collector replays, and the records that the
          # checks compare, hold lines as long as their data.
          devkit.editorconfig.settings.sections."tests/{collector,page}/**" = {
            max_line_length = "unset";
          };

          devkit.checks = {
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
            # The site of the records of test, served on a port that the system chooses, which the
            # server prints, unbuffered, once it listens.
            page = {
              command = ''
                work=$(mktemp -d)
                server=
                trap 'if [[ -n $server ]]; then kill "$server"; fi; rm -rf "$work"' EXIT
                ${lib.getExe buildSite.run} tests/page/records "$work/site"
                python3 -u -m http.server --bind 127.0.0.1 --directory "$work/site" 0 \
                  >"$work/server.log" 2>&1 &
                server=$!
                port=
                for _ in {1..100}; do
                  if port=$(grep -oP '(?<=port )[0-9]+' "$work/server.log"); then
                    break
                  fi
                  sleep 0.1
                done
                if [[ -z $port ]]; then
                  echo "The server did not start:" >&2
                  cat "$work/server.log" >&2
                  exit 1
                fi
                SITE_URL="http://127.0.0.1:$port/" \
                  playwright test --output "$work/results" tests/page.spec.js
              '';
              packages = [
                pkgs.gnugrep
                pkgs.playwright-test
                pkgs.python3
              ];
            };
            # Each predefined view is formatted as yq writes the JSON files that devkit generates,
            # which is how the page exports a view.
            views =
              let
                indent = toString inputs.devkit.lib.indentSize;
              in
              {
                command = ''
                  status=0
                  for file in views/*.json; do
                    if ! yq -p json -o json -P --indent ${indent} "$file" | diff -u "$file" -; then
                      status=1
                    fi
                  done
                  exit "$status"
                '';
                packages = [
                  pkgs.diffutils
                  pkgs.yq-go
                ];
              };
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
