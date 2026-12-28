# anthropic-cli-nix

A small Nix flake for [`ant`](https://github.com/anthropics/anthropic-cli), Anthropic's official CLI for the Claude API. It installs the prebuilt release binary, the man page, and bash, fish and zsh completions, and updates itself daily.

> [!NOTE]
> This is an unofficial, community-maintained flake. It is not affiliated with or endorsed by Anthropic.

## Usage

Try it without installing:

```sh
nix run github:xavierandueza/anthropic-cli-nix -- --version
```

### As a flake input

`nixpkgs` is the only input, so one `follows` line keeps your lock file small.

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    anthropic-cli-nix = {
      url = "github:xavierandueza/anthropic-cli-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

Then add the package wherever you list packages, for example `environment.systemPackages` or `home.packages`:

```nix
inputs.anthropic-cli-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
```

### As an overlay

```nix
nixpkgs.overlays = [ inputs.anthropic-cli-nix.overlays.default ];
```

This adds `pkgs.anthropic-cli`, built from your own nixpkgs. The command is still called `ant`. `pkgs.ant` is left alone, because in nixpkgs that is Apache Ant. Installing both in the same environment makes their `ant` commands conflict.

## Supported platforms

- `x86_64-linux`
- `aarch64-linux`
- `aarch64-darwin`

## Updates

A daily GitHub Actions workflow looks for a newer stable release. It builds and runs the new version on all three platforms, and commits to `main` only if every one passes. If anything fails, `main` stays on the last good version.

Run `nix flake update anthropic-cli-nix` in your own flake to pick up new versions.

GitHub pauses scheduled workflows in public repositories after 60 days without activity. If that happens, re-enable the Update workflow from the Actions tab.

## Development

```sh
nix develop      # shell with the linters and update tools (or `direnv allow`)
nix fmt          # format
nix flake check  # formatting, statix, deadnix, shellcheck, actionlint, package build
./update.sh      # move sources.json to the newest release
```

The version and hashes live in `sources.json`; `update.sh` writes them.

## Licence

The packaging code in this repository is [MIT](LICENSE). The Anthropic CLI itself is distributed by Anthropic under the Apache License 2.0.
