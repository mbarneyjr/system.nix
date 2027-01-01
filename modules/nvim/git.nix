{ inputs, ... }:
{
  config.flake.overlays.gh-review-nvim = _final: prev: {
    vimPlugins = prev.vimPlugins // {
      gh-review-nvim = prev.vimUtils.buildVimPlugin {
        pname = "gh-review.nvim";
        version = inputs.gh-review-nvim.shortRev or "unstable";
        src = inputs.gh-review-nvim;
      };
    };
  };
  config.perSystem =
    { pkgs, ... }:
    {
      nvim = {
        plugins = with pkgs.vimPlugins; [
          vim-fugitive
          vim-rhubarb
          gitsigns-nvim
          vim-flog
          gh-review-nvim
        ];
        extraPackages = [
          pkgs.git
          pkgs.gh
        ];
      };
    };
}
