{
  description = "nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";
    import-tree.url = "github:vic/import-tree";

    nix-darwin.url = "github:LnL7/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    homebrew-core.url = "github:homebrew/homebrew-core";
    homebrew-core.flake = false;

    homebrew-cask.url = "github:homebrew/homebrew-cask";
    homebrew-cask.flake = false;

    aws-iam-language-server.url = "github:mbarneyjr/aws-iam-language-server";
    aws-iam-language-server.inputs.nixpkgs.follows = "nixpkgs";
    aws-iam-language-server.inputs.flake-parts.follows = "flake-parts";

    cfn-nvim.url = "github:mbarneyjr/cfn.nvim/v0.0.7";
    cfn-nvim.inputs.nixpkgs.follows = "nixpkgs";
    cfn-nvim.inputs.flake-parts.follows = "flake-parts";
    cfn-nvim.inputs.import-tree.follows = "import-tree";

    lsplinks-nvim.url = "github:icholy/lsplinks.nvim";
    lsplinks-nvim.flake = false;

    nvim-ts-context-commentstring.url = "github:JoosepAlviste/nvim-ts-context-commentstring";
    nvim-ts-context-commentstring.flake = false;

    actions-languageservices.url = "github:actions/languageservices";
    actions-languageservices.flake = false;

    rex-navigator-nvim.url = "github:baggiponte/rex-navigator.nvim";
    rex-navigator-nvim.flake = false;

    gh-review-nvim.url = "github:gh-tui-tools/gh-review.nvim";
    gh-review-nvim.flake = false;

    gcalsync.url = "github:mbarneyjr/gcalsync";
    gcalsync.inputs.nixpkgs.follows = "nixpkgs";
    gcalsync.inputs.flake-parts.follows = "flake-parts";

    pyproject-nix.url = "github:pyproject-nix/pyproject.nix";
    pyproject-nix.inputs.nixpkgs.follows = "nixpkgs";

    uv2nix.url = "github:pyproject-nix/uv2nix";
    uv2nix.inputs.nixpkgs.follows = "nixpkgs";
    uv2nix.inputs.pyproject-nix.follows = "pyproject-nix";

    pyproject-build-systems.url = "github:pyproject-nix/build-system-pkgs";
    pyproject-build-systems.inputs.nixpkgs.follows = "nixpkgs";
    pyproject-build-systems.inputs.pyproject-nix.follows = "pyproject-nix";
    pyproject-build-systems.inputs.uv2nix.follows = "uv2nix";

    dark-text.url = "github:vimjoyer/dark-text";
    dark-text.flake = false;

    helium.url = "github:amaanq/helium-flake";
    helium.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ (inputs.import-tree ./modules) ];
    };
}
