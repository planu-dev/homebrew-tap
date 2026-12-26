class Planu < Formula
  desc "Native MCP server for spec-driven development"
  homepage "https://planu.dev/"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.1/planu-launcher-darwin-arm64", using: :nounzip
      sha256 "547b3992c4e358c4f312a0617ce0aee53f6934bf8c458073877b341c0c847b1e"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.1/planu-launcher-darwin-amd64", using: :nounzip
      sha256 "a37038078b9fe3fa0856300a1aa58f2f21571150acbb7c08aef3b6fde620ba24"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.1/planu-launcher-linux-arm64", using: :nounzip
      sha256 "22c872d19704e21360e25d76b070ca8d71617da7bfd41d338026807977eb88a9"
    end
    on_intel do
      url "https://github.com/planu-dev/planu-releases/releases/download/v11.0.1/planu-launcher-linux-amd64", using: :nounzip
      sha256 "a8ae58f427aa12da289dcc739790f80b46d98952421ee9cf747b96c6907e7a70"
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
      if [ ! -e "$root" ]; then
        umask 077
        download=$(mktemp -d "$HOME/.planu-download.XXXXXXXX")
        trap 'rm -f "$download/planu-launcher" && rmdir "$download"' EXIT
        cp "#{opt_libexec}/planu-launcher" "$download/planu-launcher"
        chmod 700 "$download/planu-launcher"
        "$download/planu-launcher" bootstrap "$root" "#{version}" "#{digest}" >&2
        rm -f "$download/planu-launcher"
        rmdir "$download"
        trap - EXIT
      elif [ ! -e "$root/releases/active.json" ]; then
        echo "Planu is uninstalled but $root remains. Remove that directory and run planu again." >&2
        exit 1
      fi
      exec "$root/planu" "$@"
    SH
  end

  def caveats
    <<~EOS
      The first run of planu installs the signed release in ~/.planu-native.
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
