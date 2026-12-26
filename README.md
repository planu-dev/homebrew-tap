# Planu Homebrew tap

```sh
brew install planu-dev/tap/planu
```

The first `planu` run installs the signed release in `~/.planu-native`. Planu updates itself there, so `brew upgrade` does not change that copy.

`brew uninstall planu` does not remove it either. To remove it, run `~/.planu-native/planu-launcher uninstall` and delete `~/.planu-native`.

If Homebrew cannot link `planu`, remove the old npm package first: `npm uninstall -g @planu/cli`.

macOS and Linux, arm64 and amd64. [planu.dev](https://planu.dev/planu-11/)

To try Planu 11 while keeping the npm package, use `curl -fsSL https://planu.dev/install.sh | sh` instead.
