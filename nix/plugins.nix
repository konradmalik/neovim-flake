{
  inputs,
  pkgs,
  nvim,
}:
# notes:
# - pname matters for packadd only
# - require() is not influenced by any of the names here
let
  inherit (pkgs) lib vimUtils neovimUtils;

  getSystem = attrset: attrset.${pkgs.stdenv.hostPlatform.system};

  makePname =
    str:
    if lib.strings.hasSuffix "-nvim" str then
      builtins.replaceStrings [ "-nvim" ] [ ".nvim" ] str
    else if lib.strings.hasSuffix "-vim" str then
      builtins.replaceStrings [ "-vim" ] [ ".vim" ] str
    else
      str;

  buildPlugin =
    {
      # null means check all detected modules
      nvimRequireCheck ? null,
      nvimSkipModules ? null,
      vimCommandCheck ? null,
      # other plugins
      dependencies ? [ ],
      # general packages
      runtimeDeps ? [ ],
      # luarocks dependencies declared in the plugin's rockspec; given the lua
      # package set, return the list of packages to satisfy them.
      # Setting it builds the plugin with luarocks, else as a plain vim plugin.
      luaDeps ? null,
      # attrs (or a function) passed to overrideAttrs on the built derivation
      overrideAttrs ? { },
    }:
    input:
    let
      pname = makePname input;
      src = inputs.${input};
      version = src.shortRev;

      shared = {
        inherit
          dependencies
          nvimRequireCheck
          nvimSkipModules
          runtimeDeps
          ;
      }
      # buildNeovimPlugin puts every attr into the derivation, a null one included
      // lib.optionalAttrs (vimCommandCheck != null) { inherit vimCommandCheck; };

      buildWithLuarocks =
        let
          lua = nvim.lua;
          # rockspecs are named e.g. plenary.nvim-scm-1.rockspec, not matching our
          # git-rev version, so locate the bundled rockspec explicitly and derive
          # the luarocks version (e.g. scm-1) from its filename.
          rockspecFilename =
            let
              rockspecs = builtins.filter (lib.strings.hasSuffix ".rockspec") (
                builtins.attrNames (builtins.readDir src)
              );
            in
            if rockspecs == [ ] then
              throw "buildPlugin: no .rockspec found in source of '${pname}'; drop luaDeps for plugins without a rockspec"
            else
              builtins.head rockspecs;
          rockspecVersion = lib.removeSuffix ".rockspec" (lib.removePrefix "${pname}-" rockspecFilename);
        in
        neovimUtils.buildNeovimPlugin (
          shared
          // {
            luaAttr = lua.pkgs.buildLuarocksPackage {
              inherit
                src
                version
                pname
                rockspecFilename
                rockspecVersion
                ;
              propagatedBuildInputs = luaDeps lua.pkgs;
            };
          }
        );

      drv =
        if luaDeps == null then
          vimUtils.buildVimPlugin (shared // { inherit src version pname; })
        else
          buildWithLuarocks;
    in
    drv.overrideAttrs overrideAttrs;

  inferInputs = lib.mapAttrs (name: mk: mk name);

  libs = inferInputs {
    plenary-nvim = buildPlugin {
      luaDeps = luapkgs: [ luapkgs.luassert ];
    };
  };

  plugins =
    # already packaged for nix
    {
      inherit (getSystem inputs.incomplete-nvim.packages) incomplete-nvim;
      inherit (getSystem inputs.git-conflict-nvim.packages) git-conflict-nvim;
      inherit (getSystem inputs.sops-nvim.packages) sops-nvim;
      nvim-treesitter = (getSystem inputs.nvim-treesitter.packages).nvim-treesitter.withAllGrammars;
    }
    # packaged here
    // (inferInputs {
      SchemaStore-nvim = buildPlugin { };
      friendly-snippets = buildPlugin { };
      gitsigns-nvim = buildPlugin {
        runtimeDeps = [ pkgs.git ];
      };
      mini-icons = buildPlugin { };
      nvim-lspconfig = buildPlugin { };
      nvim-treesitter-context = buildPlugin { };
      oil-nvim = buildPlugin { };
      telescope-fzf-native-nvim = buildPlugin {
        overrideAttrs = {
          buildPhase = "make";
        };
      };
      telescope-nvim = buildPlugin {
        dependencies = [
          libs.plenary-nvim
        ];
        runtimeDeps = with pkgs; [
          fd
          ripgrep
        ];
      };
      telescope-ui-select-nvim = buildPlugin { };
      vim-fugitive = buildPlugin {
        vimCommandCheck = "G";
        runtimeDeps = [ pkgs.git ];
      };
      which-key-nvim = buildPlugin {
        nvimSkipModules = [
          "which-key.docs"
        ];
      };
    });
in
lib.attrValues plugins
