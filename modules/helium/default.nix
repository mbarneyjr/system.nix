{ inputs, ... }:
{
  flake.modules.homeManager.helium =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.helium-browser.homeModules.default ];

      programs.helium-browser = {
        enable = true;
        setAsDefaultBrowser = pkgs.stdenv.hostPlatform.isLinux;
        profiles.default.services.browserUpdates = false;
        profiles.default.settings.bookmark_bar.show_on_all_tabs = true;
        profiles.work.services.browserUpdates = false;
        profiles.work.settings.bookmark_bar.show_on_all_tabs = true;
        profiles.default.settings.extensions.external_uninstalls = [ "pfdpdjehhdefhccflemdljlgidemmdnp" ];
        profiles.work.settings.extensions.external_uninstalls = [ "gbbacdmgjdfajabgglpjifcedoajdimg" ];
        localState.profile.info_cache.Default.name = "Personal";
        localState.profile.info_cache.Default.is_using_default_name = false;
        localState.profile.info_cache.work.name = "Work";
        localState.profile.info_cache.work.is_using_default_name = false;
        extensions = [
          { id = "dbepggeogbaibhgnhhndojpepiihcmeb"; } # Vimium
          { id = "aeblfdkhhhdcdjpifhhbdiojplfjncoa"; } # 1Password
          { id = "hdannnflhlmdablckfkjpleikpphncik"; } # YouTube Playback Speed Control
          { id = "kgjfgplpablkjnlkjmjdecgdpfankdle"; } # Zoom Chrome Extension
          { id = "fcoeoabgfenejglbffodgkkbkcdhcgfn"; } # Claude
          { id = "gbbacdmgjdfajabgglpjifcedoajdimg"; } # Oceanic
          { id = "pfdpdjehhdefhccflemdljlgidemmdnp"; } # Solid Green theme
        ];
      };

      home.activation.heliumUserscripts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        state="${config.xdg.stateHome}/helium-userscripts"
        external="${config.programs.helium-browser.configDirectory}/External Extensions"
        mkdir -p "$state" "$external"
        if [ ! -f "$state/key.pem" ]; then
          ${lib.getExe pkgs.go-crx3} keygen "$state/key.pem"
          chmod 600 "$state/key.pem"
        fi
        if [ "$(cat "$state/source" 2>/dev/null)" != "${./userscripts}" ]; then
          version=$(( $(cat "$state/version" 2>/dev/null || echo 0) + 1 ))
          rm -rf "$state/build"
          cp -R ${./userscripts} "$state/build"
          chmod -R u+w "$state/build"
          ${lib.getExe pkgs.jq} --arg version "$version" '.version = $version' ${./userscripts}/manifest.json > "$state/build/manifest.json"
          ${lib.getExe pkgs.go-crx3} pack "$state/build" -p "$state/key.pem" -o "$state/userscripts.crx"
          id="$(${lib.getExe pkgs.go-crx3} id "$state/userscripts.crx")"
          printf '{"external_crx":"%s","external_version":"%s"}' "$state/userscripts.crx" "$version" > "$external/$id.json"
          echo "$version" > "$state/version"
          echo "${./userscripts}" > "$state/source"
        fi
      '';
    };
}
