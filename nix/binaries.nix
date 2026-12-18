{ pkgs }:
let
  # FIXME: drop once nixpkgs fixes the dotnet 10.0.115 bootstrap on aarch64-linux
  roslyn-ls =
    (builtins.getFlake "github:nixos/nixpkgs/9215894a320ddc5c43b6bae70a5aee66b7fe061a")
    .legacyPackages.${pkgs.stdenvNoCC.hostPlatform.system}.roslyn-ls;
in
with pkgs;
[
  # formatters
  nixfmt
  prettier
  ruff
  rustfmt
  shfmt
  stylua
  taplo

  # linters
  shellcheck

  # lsps
  bash-language-server
  clang-tools
  golangci-lint-langserver
  gopls
  harper
  lua-language-server
  marksman
  nixd
  vscode-json-languageserver
  roslyn-ls
  rust-analyzer
  terraform-ls
  ty
  yaml-language-server
  zls
]
++ lib.optionals stdenvNoCC.hostPlatform.isLinux [
  # for faster filewatching in lsps
  inotify-tools
]
