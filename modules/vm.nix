{ config, ... }:
{
  config.flake.modules.nixos.vm = {
    services.qemuGuest.enable = true;
    services.spice-vdagentd.enable = true;
    boot.initrd.kernelModules = [ "virtio_gpu" ];

    nixpkgs.overlays = [
      (_final: prev: {
        ghostty = prev.symlinkJoin {
          name = "ghostty-software-rendering";
          paths = [ prev.ghostty ];
          nativeBuildInputs = [ prev.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/ghostty --set LIBGL_ALWAYS_SOFTWARE 1
          '';
        };
      })
    ];

    home-manager.users.${config.user.name} =
      { pkgs, ... }:
      {
        systemd.user.services.gifbar.Service.Environment = "LIBGL_ALWAYS_SOFTWARE=1";

        systemd.user.services.spice-vdagent = {
          Unit = {
            Description = "SPICE guest session agent";
            PartOf = [ "graphical-session.target" ];
            After = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = "${pkgs.spice-vdagent}/bin/spice-vdagent -x";
            Restart = "on-failure";
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
        systemd.user.services.clipboard-wayland-to-x11 = {
          Unit = {
            Description = "Copy the Wayland clipboard to the X11 clipboard";
            PartOf = [ "graphical-session.target" ];
            After = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = "${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.xclip}/bin/xclip -selection clipboard -i";
            Restart = "on-failure";
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
        systemd.user.services.clipboard-x11-to-wayland = {
          Unit = {
            Description = "Copy the X11 clipboard to the Wayland clipboard";
            PartOf = [ "graphical-session.target" ];
            After = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = pkgs.writeShellScript "clipboard-x11-to-wayland" ''
              while ${pkgs.clipnotify}/bin/clipnotify -s clipboard; do
                if ! ${pkgs.diffutils}/bin/cmp -s <(${pkgs.xclip}/bin/xclip -o -selection clipboard) <(${pkgs.wl-clipboard}/bin/wl-paste --no-newline); then
                  ${pkgs.xclip}/bin/xclip -o -selection clipboard | ${pkgs.wl-clipboard}/bin/wl-copy
                fi
              done
            '';
            Restart = "on-failure";
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
      };
  };
}
