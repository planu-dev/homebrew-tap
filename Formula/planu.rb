class Planu < Formula
  desc "Native MCP server for spec-driven development"
  homepage "https://planu.dev/"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.2/planu-launcher-darwin-arm64", using: :nounzip
      sha256 "8097cf8f75a92b49445fa1e16d38fcdf60aa401d6e46a2eb37ec91dd39dc19d4"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.2/planu-launcher-darwin-amd64", using: :nounzip
      sha256 "4b0ef5b78929c3279a59a76e494c22c14881dc4182839db80a68490f0178773a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.2/planu-launcher-linux-arm64", using: :nounzip
      sha256 "2e25938c7b3bd472cd5143b70c5a32b482a160d46d9907911cc3d171fdd99d7d"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.2/planu-launcher-linux-amd64", using: :nounzip
      sha256 "c9643990e0adeef498c401dddae88d3693e8a0ae1cf252e836d485d284d89144"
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
      elif [ "$launcher" -nt "$root/planu-launcher" ] && ! cmp -s "$launcher" "$root/planu-launcher"; then
        # An update replaces only the engine. Offline, the next run tries again.
        if "$root/planu-launcher" update >&2; then
          cp "$launcher" "$root/.launcher.new"
          chmod 700 "$root/.launcher.new"
          mv -f "$root/.launcher.new" "$root/planu-launcher"
          fresh=1
        fi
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
