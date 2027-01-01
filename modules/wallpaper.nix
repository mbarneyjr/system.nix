{ ... }:
{
  config.flake.modules.homeManager.wallpaper =
    { lib, ... }:
    {
      home.activation.setWallpaper = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run /usr/bin/osascript -e 'tell application "System Events" to tell every desktop to set picture to POSIX file "${../assets/orion-nebula.jxl}"'
      '';
    };
}
