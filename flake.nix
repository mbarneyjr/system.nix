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

    homebrew-anomalyco-tap.url = "github:anomalyco/homebrew-tap";
    homebrew-anomalyco-tap.flake = false;

    aws-iam-language-server.url = "github:mbarneyjr/aws-iam-language-server";
    aws-iam-language-server.inputs.nixpkgs.follows = "nixpkgs";
    aws-iam-language-server.inputs.flake-parts.follows = "flake-parts";

    cfn-nvim.url = "github:mbarneyjr/cfn.nvim/v0.0.7";
    cfn-nvim.inputs.nixpkgs.follows = "nixpkgs";
    cfn-nvim.inputs.flake-parts.follows = "flake-parts";
    cfn-nvim.inputs.import-tree.follows = "import-tree";

    lsplinks-nvim.url = "github:icholy/lsplinks.nvim";
    lsplinks-nvim.flake = false;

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

    helium-browser.url = "github:0xc000022070/helium-browser-flake";
    helium-browser.inputs.nixpkgs.follows = "nixpkgs";
    helium-browser.inputs.home-manager.follows = "home-manager";

    manim-skill.url = "github:Yusuke710/manim-skill";
    manim-skill.flake = false;
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    hex.url = "github:anomalyco/hex";
    hex.inputs.nixpkgs.follows = "nixpkgs";
    hex.inputs.home-manager.follows = "home-manager";

    pods.url = "github:superultrainc/pods";
    pods.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ (inputs.import-tree ./modules) ];
    };
}
