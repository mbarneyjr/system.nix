{
  config.perSystem =
    { self', ... }:
    {
      apps.nvim = {
        type = "app";
        program = "${self'.packages.nvim}/bin/nvim";
      };
    };
}
