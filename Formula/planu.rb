class Planu < Formula
  desc "Native MCP server for spec-driven development"
  homepage "https://planu.dev/"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v12.2.0/planu-launcher-darwin-arm64", using: :nounzip
      sha256 "62ba7652b51979e52869ee3c8693e89f5a7318741beb9f514a9e09f5e60a7b9a"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v12.2.0/planu-launcher-darwin-amd64", using: :nounzip
      sha256 "215511eacdd56c0f9b2b9d583051a91a1ddc5bc0bdd95e23a304cfbbdc70390e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v12.2.0/planu-launcher-linux-arm64", using: :nounzip
      sha256 "9409891fb7d3cdf081e0dc2af1a7192f1dac2efc1c98eea571acffdfd85a6c5f"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v12.2.0/planu-launcher-linux-amd64", using: :nounzip
      sha256 "3132ecd3c8de00ca3244c69ced2a392be9b5f59c985418d4b1fee59b7dc053df"
    end
  end

  def install
    binary = Dir["planu-launcher-*"].first
    digest = Digest::SHA256.file(binary).hexdigest
    libexec.install binary => "planu-launcher"
    # The launcher needs a private directory and updates itself there.
    (bin/"planu").write <<~SH
      #!/bin/sh
      set -eu
      root="$HOME/.planu-native"
      launcher="#{opt_libexec}/planu-launcher"
      fresh=
      if [ ! -e "$root" ]; then
        umask 077
        download=$(mktemp -d "$HOME/.planu-download.XXXXXXXX")
        trap 'rm -f "$download/planu-launcher" && rmdir "$download"' EXIT
        cp "$launcher" "$download/planu-launcher"
        chmod 700 "$download/planu-launcher"
        "$download/planu-launcher" bootstrap "$root" "#{version}" "#{digest}" >&2
        rm -f "$download/planu-launcher"
        rmdir "$download"
        trap - EXIT
        fresh=1
      elif [ ! -e "$root/releases/active.json" ]; then
        echo "Planu is uninstalled but $root remains. Remove that directory and run planu again." >&2
        exit 1
      fi
      if [ "$fresh" ]; then
        [ "$(printenv PLANU_LEGACY_RETIRE)" = 0 ] || "$root/planu" legacy retire --json </dev/null >/dev/null || :
        ready=$("$root/planu" editors register --json </dev/null | tr '{' '\\n' | sed -n -E 's/.*"client":"([a-z]+)","status":"(registered|completed|unchanged)".*/\\1/p' | paste -sd, - | sed 's/,/, /g') || :
        if [ "$ready" ]; then
          echo "Planu is ready in: $ready. Restart them to load it." >&2
        else
          echo "Planu is installed. No editor entry was added; entries you wrote are kept." >&2
        fi
        if [ $# -eq 0 ] && [ -t 0 ]; then exit 0; fi
      fi
      exec "$root/planu" "$@"
    SH
  end

  def caveats
    <<~EOS
      Run "#{opt_bin}/planu" once to finish. It installs the signed release in ~/.planu-native
      and adds Planu to Claude Code, Codex, Gemini CLI and VS Code. Homebrew cannot
      write those settings itself.
      Planu updates itself there; brew upgrade does not change that copy.
      brew uninstall does not remove it either. To remove it, run
      ~/.planu-native/planu-launcher uninstall and delete ~/.planu-native.
    EOS
  end

  test do
    assert_path_exists libexec/"planu-launcher"
    system "sh", "-n", bin/"planu"
  end
end
