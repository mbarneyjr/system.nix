{ inputs, ... }:
{
  config.flake.modules.homeManager.helium =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      sharedProfile = {
        services.browserUpdates = true;
        appearance.layout = "compact";
        settings.bookmark_bar.show_on_all_tabs = true;
        settings.webkit.webprefs.fonts.fixed.Zyyy = "IoskeleyMono Nerd Font Mono";
        settings.browser.theme.color_variant2 = 1;
        settings.browser.theme.is_grayscale2 = false;
        settings.extensions.theme.id = "user_color_theme_id";
        settings.extensions.pinned_extensions = [ ];
        settings.profile.using_custom_avatar = true;
      };
      sharedProfileRecord = {
        is_using_default_name = false;
        is_using_custom_avatar = true;
        custom_avatar_picture_file_name = "Custom Avatar Picture.png";
      };
    in
    {
      imports = [ inputs.helium-browser.homeModules.default ];

      programs.helium-browser = {
        enable = true;
        setAsDefaultBrowser = pkgs.stdenv.hostPlatform.isLinux;
        profiles.default = lib.recursiveUpdate sharedProfile { settings.browser.theme.user_color2 = -16622996; };
        profiles.work = lib.recursiveUpdate sharedProfile { settings.browser.theme.user_color2 = -13670845; };
        localState.profile.info_cache.Default = sharedProfileRecord // { name = "Personal"; };
        localState.profile.info_cache.work = sharedProfileRecord // { name = "Work"; };
        extensions = [
          { id = "dbepggeogbaibhgnhhndojpepiihcmeb"; } # Vimium
          { id = "aeblfdkhhhdcdjpifhhbdiojplfjncoa"; } # 1Password
          { id = "hdannnflhlmdablckfkjpleikpphncik"; } # YouTube Playback Speed Control
          { id = "kgjfgplpablkjnlkjmjdecgdpfankdle"; } # Zoom Chrome Extension
          { id = "fcoeoabgfenejglbffodgkkbkcdhcgfn"; } # Claude
        ];
      };

      targets.darwin.defaults."net.imput.helium".SUAutomaticallyUpdate = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin false;
      targets.darwin.defaults."net.imput.helium".NSUserKeyEquivalents = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        "Select Previous Tab" = "^$h";
        "Select Next Tab" = "^$l";
      };

      home.file."${config.programs.helium-browser.configDirectory}/Default/Custom Avatar Picture.png".source = ../../assets/avatar.png;
      home.file."${config.programs.helium-browser.configDirectory}/work/Custom Avatar Picture.png".source = ../../assets/avatar.png;

      home.activation.heliumUserscripts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        state="${config.xdg.stateHome}/helium-userscripts"
        external="${config.programs.helium-browser.configDirectory}/External Extensions"
        mkdir -p "$state" "$external"
        if [ ! -s "$state/key.pem" ]; then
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
