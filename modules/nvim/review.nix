{
  perSystem =
    { self', ... }:
    {
      nvim.plugins = [
        self'.packages.review-nvim-vim-plugin
      ];
    };
}
