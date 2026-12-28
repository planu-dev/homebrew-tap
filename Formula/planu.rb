class Planu < Formula
  desc "Native MCP server for spec-driven development"
  homepage "https://planu.dev/"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.1.0/planu-launcher-darwin-arm64", using: :nounzip
      sha256 "77b341d2a54ced9c184edc131445ef8bb6dba13df10bf19094483729462a8ba9"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.1.0/planu-launcher-darwin-amd64", using: :nounzip
      sha256 "03239f495e48b7f8ae2ebc4cb710a3e9af51bfb5fa47914a14449fee26d9b619"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.1.0/planu-launcher-linux-arm64", using: :nounzip
      sha256 "4861f2b5999f3d1ee4d2d4fd7cf9391e1d4b9ec7cd3d785f272da5aa7c475a5c"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.1.0/planu-launcher-linux-amd64", using: :nounzip
      sha256 "c2beb2e51e0efc73c8f4bc3199358c3c3a26acb5de05347db129eb926717b103"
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
