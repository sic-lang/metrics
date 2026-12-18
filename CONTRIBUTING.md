# Contributing

These guidelines only describe what no tool checks: the conventions enforced by configuration files or by the checks of pull requests are not restated, and the messages of the checks explain how to fix failures.

## Principles

These principles guide every contribution:

- Keep every decision auditable: record its rationale once, where it belongs, such as the commit message for a change, and link to it elsewhere.
- Before adopting a new approach, check how established projects solve the same problem.
- Cite the source of every claim about other work (documentation, tools, projects) with a link on its name in the text, so that it can be checked.
- Keep everything consistent: file layout, naming, wording and terms.
  When a convention or a term changes, apply it everywhere it is used in the same change.
- Never choose a solution that increases debt of any kind: technical, documentation, consistency or process.
  The extra work a better solution requires is not a reason to settle for a worse one.
  When some debt cannot be avoided, make it explicit in an issue.
- Favor the default configuration of tools and widely established conventions; only deviate from them with a clear reason, documented where the deviation is made.

## Style

Every text of the repository follows this style:

- Write in US English: documentation, comments, commit messages, issues and pull requests.
- In Markdown files, write one sentence per line, without wrapping lines at a fixed length, so that editing a sentence only changes its own line.
  A sentence too long to read on one line is probably too long.
- Give every section of a Markdown file, whatever its level, at least one sentence of its own before its first subsection, which tells what the section holds.
- Introduce every list, table and figure with a sentence before it.
- Sort alphabetically the lists whose order has no meaning.
- Start the [README](README.md) with one short sentence saying what the repository is, and copy it verbatim as the description of the repository on GitHub.

## Pull Requests

Every change reaches `main` through a pull request, which follows these rules:

- The merge queue merges a pull request with a merge commit once its merge with `main` passes the checks, and the commits it brings are exactly the ones that were reviewed.
- Never rewrite the history of a pull request once pushed: make every change, including those asked by the review, a new commit, meaningful on its own, so that the review stays readable.
- A pull request needs no update from `main`, since the merge queue checks its merge with `main`.
  When it conflicts with `main`, merge `main` into it (`git merge --signoff origin/main`) and resolve the conflict in that merge commit.

## Development Environment

Install [Nix](https://nixos.org/), with flakes enabled, on Linux (x86_64 or aarch64) or macOS (Apple silicon).
`nix develop` provides every tool the checks use, at the versions of the nixpkgs commit pinned by [`flake.lock`](flake.lock).
With [direnv](https://direnv.net/), [`.envrc`](.envrc) loads it when entering the repository, once allowed with `direnv allow` after reading it.

[`flake.nix`](flake.nix) builds its checks and setups with the modules of [devkit](https://github.com/sic-lang/devkit), whose [skills](https://github.com/sic-lang/devkit/tree/main/skills) describe those that the modules provide.
`nix run '.#setup'` runs every setup you confirm, and `nix run '.#setup-<name>'` one of them, such as `nix run '.#setup-hooks'`, which installs the hook that rejects a commit without the sign-off of its author.

[Claude Code](https://code.claude.com/docs/en/overview) reads devkit's skills from its plugin, which each clone installs as the [`claude-code` skill](https://github.com/sic-lang/devkit/blob/main/skills/claude-code/SKILL.md) describes.

## Collection

The workflow [`collect.yml`](.github/workflows/collect.yml) runs a collection every six hours.
This command [runs it by hand](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow), from the code of `main`:

```sh
gh workflow run collect.yml -R sic-lang/metrics
```

GitHub [disables](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows) the workflow after 60 days without activity in the repository, and this command enables it again:

```sh
gh workflow enable collect.yml -R sic-lang/metrics
```

A collection records the runs that GitHub still holds and that the records lack, so a collection less than 90 days after the one before it loses no run.

## Checks

`nix run '.#check'` runs every check of the pull requests, and `nix run '.#check-<name>'` one of them, such as `nix run '.#check-reuse'`.
The check `flake` runs [`nix flake check`](https://nix.dev/manual/nix/latest/command-ref/new-cli/nix3-flake-check.html), which evaluates every output of the flake.

## Page

The page shows the records of the branch `records`, as the site that `nix run '.#build-site' -- <records> <output>` writes into the directory `<output>`, empty or new, from `<records>`, a checkout of that branch.
The command reads both paths from the root of the repository.
These commands build the site from the records of the check `page`, and serve it at <http://127.0.0.1:8000/> from the development shell:

```sh
nix run '.#build-site' -- tests/page/records site
python3 -m http.server --bind 127.0.0.1 --directory site 8000
```

A predefined view is a file `views/{name}.json` that holds the state of the workspace of the viewer, which the site lists in `views/index.json`, so that adding a view is adding its file.
To add one, build it on the page, download it with the button Export, which names the file after the view that the page restored, rename the file `{name}.json`, and commit it into `views/`.

The workflow [`pages.yml`](.github/workflows/pages.yml) builds the site from the head of `records` and deploys it on the [Pages site](https://sic-lang.github.io/metrics/) of the repository at each push to `main` and after each collection.
This command [runs it by hand](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow), from the code of `main`:

```sh
gh workflow run pages.yml -R sic-lang/metrics
```

## Signed Commits

Every branch of the repository accepts only signed commits: sign each of yours, as GitHub's documentation on [signing commits](https://docs.github.com/en/authentication/managing-commit-signature-verification/signing-commits) describes.

## Contributions of Agents

Contributors may have AI agents prepare, submit and integrate contributions on their behalf.
The person for whom the agents work answers for everything that they submit and integrate.
Signing off a commit certifies the [Developer Certificate of Origin](#developer-certificate-of-origin), not a review of the commit.

## Developer Certificate of Origin

Sign off every commit with `git commit -s`.
By signing off a commit, you certify that you have the right to submit it under the license of the repository, as described by the [Developer Certificate of Origin 1.1](https://developercertificate.org/).

Trailers end the commit message, sorted alphabetically (e.g., `Co-Authored-By`, then `Signed-off-by`): write the other trailers at the end of the message, and let `git commit -s` add the sign-off after them.
