{
  config.perSystem =
    { inputs', ... }:
    {
      nvim.extraPackages = [
        inputs'.aws-iam-language-server.packages.default
      ];
    };
}
