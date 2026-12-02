{
  pkgs,
  lib,
  config,
  inputs,
  ...
}: {
  # https://devenv.sh/basics/
  env.GREET = "devenv";

  # https://devenv.sh/packages/
  packages = with pkgs; [
    git
    z3 # NOTE: for 2025/zig/src/day10.zig
  ];

  # https://devenv.sh/languages/
  languages.rust.enable = true;
  languages.zig.enable = true;
  languages.odin.enable = true;

  # https://devenv.sh/processes/
  # processes.dev.exec = "${lib.getExe pkgs.watchexec} -n -- ls -la";

  # https://devenv.sh/services/
  # services.postgres.enable = true;

  # https://devenv.sh/scripts/
  scripts.hello.exec = ''
    echo hello from $GREET
  '';

  # https://devenv.sh/basics/
  enterShell = ''
    hello         # Run scripts directly
    git --version # Use packages
  '';

  # https://devenv.sh/tasks/

  # https://devenv.sh/tests/
  # enterTest = ''
  #   cd 2025/zig/
  #   zig build test
  # '';
  enterTest = ''
    cd 2026/odin
    for day in day??.odin; do \
      odin test "$day" -file \
      || exit 1; \
    done
  '';

  # https://devenv.sh/git-hooks/
  # git-hooks.hooks.shellcheck.enable = true;

  # See full reference at https://devenv.sh/reference/options/
}
