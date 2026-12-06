{ upstream }:
upstream.overrideAttrs (old_: {
  patches = (old_.patches or [ ]) ++ [ ./config-initialization.patch ];

  postInstallCheck = builtins.concatStringsSep "\n" [
    (old_.postInstallCheck or "")
    ''
      (
        testHome="$(mktemp -d)"
        trap 'rm -rf "$testHome"' EXIT
        export HOME="$testHome"
        export XDG_CONFIG_HOME="$HOME/.config"

        "$out/bin/mihomo-tui" --help
        test -z "$(ls -A "$HOME")"

        "$out/bin/mihomo-tui" --version
        test -z "$(ls -A "$HOME")"

        "$out/bin/mihomo-tui" --config "$HOME/custom/config.yaml" --help
        test -z "$(ls -A "$HOME")"
      )
    ''
  ];
})
