{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.modules.darwin.darwin-settings =
    { config, ... }:
    {
      # enable touch id for sudo
      security.pam.services.sudo_local.enable = true;
      security.pam.services.sudo_local.touchIdAuth = true;
      security.pam.services.sudo_local.reattach = true;

      # general system settings
      system.defaults = {
        ActivityMonitor = {
          IconType = 5;
          ShowCategory = 101;
          SortColumn = "CPUUsage";
        };
        NSGlobalDomain = {
          AppleShowAllFiles = true;
          AppleShowAllExtensions = true;
          AppleEnableMouseSwipeNavigateWithScrolls = false;
          AppleEnableSwipeNavigateWithScrolls = false;
          NSNavPanelExpandedStateForSaveMode = true;
          NSNavPanelExpandedStateForSaveMode2 = true;
          AppleInterfaceStyle = "Dark";
          InitialKeyRepeat = 10;
          KeyRepeat = 1;
          "com.apple.sound.beep.feedback" = 1;
          "com.apple.trackpad.forceClick" = false;
          _HIHideMenuBar = config.services.sketchybar.enable;
        };
        SoftwareUpdate = {
          AutomaticallyInstallMacOSUpdates = true;
        };
        menuExtraClock = {
          ShowAMPM = true;
          ShowDayOfMonth = true;
          ShowDayOfWeek = true;
          ShowDate = 1;
          ShowSeconds = true;
        };
        controlcenter = {
          BatteryShowPercentage = true;
          Sound = false;
          Bluetooth = false;
          AirDrop = false;
          Display = false;
          NowPlaying = false;
        };
        dock = {
          autohide = true;
          autohide-delay = 0.0;
          autohide-time-modifier = 0.0;
          expose-group-apps = true;
          orientation = "left";
          tilesize = 32;
          mru-spaces = false;
          wvous-bl-corner = 1;
          wvous-br-corner = 1;
          wvous-tl-corner = 1;
          wvous-tr-corner = 1;
          persistent-apps = [
            "/System/Applications/System Settings.app"
            "/System/Applications/Messages.app"
            "/System/Applications/Notes.app"
            "/Applications/Nix Apps/Obsidian.app"
            "/Applications/Nix Apps/TickTick.app"
            "/Applications/Nix Apps/Slack.app"
            "/Users/${flakeConfig.user.name}/Applications/Home Manager Apps/Helium.app"
            "/Applications/Nix Apps/Ghostty.app"
            "/Applications/Nix Apps/Rex.app"
          ];
        };
        finder = {
          ShowStatusBar = true;
          ShowPathbar = true;
          ShowExternalHardDrivesOnDesktop = false;
          ShowHardDrivesOnDesktop = true;
          ShowMountedServersOnDesktop = true;
          AppleShowAllExtensions = true;
          AppleShowAllFiles = true;
          _FXShowPosixPathInTitle = true;
          _FXSortFoldersFirst = true;
          NewWindowTarget = "Other";
          NewWindowTargetPath = "file:///Users/${flakeConfig.user.name}/Downloads";
        };
        screensaver = {
          askForPassword = true;
        };
        loginwindow = {
          HideUserAvatarAndName = true;
        };
        universalaccess = {
          closeViewScrollWheelToggle = true;
          reduceMotion = false;
        };
        WindowManager = {
          EnableStandardClickToShowDesktop = false;
        };
        CustomUserPreferences = {
          NSGlobalDomain.SLSMenuBarUseBlurredAppearance = true;
          "com.apple.universalaccess".closeViewSmoothImages = true;
          "com.apple.symbolichotkeys".AppleSymbolicHotKeys = {
            "60".enabled = false;
            "263".enabled = false;
          };
          "com.utmapp.UTM".NSUserKeyEquivalents = {
            "Quit UTM" = "@~$q";
            "Close" = "@~$w";
          };
          "com.utmapp.UTM".WindowFocusAutoCapture = true;
          "com.utmapp.UTM".FullScreenAutoCapture = true;
          "com.utmapp.UTM".InvertScroll = true;
          "io.tailscale.ipn.macsys" = {
            HideDockIcon = true;
            TailscaleStartOnLogin = true;
            UnstableUpdatesEnabled = false;
            SUAutomaticallyUpdate = true;
            SUEnableAutomaticChecks = true;
            SUScheduledCheckInterval = 259200;
          };
        };
      };

      system.activationScripts.postActivation.text = ''
        /usr/bin/pmset -c sleep 0
        /usr/bin/pmset -b sleep 1
        /bin/mkdir -p /nix/.fseventsd
        /usr/bin/touch /nix/.fseventsd/ignore
        /usr/bin/sudo -u ${flakeConfig.user.name} /usr/bin/defaults -currentHost write com.apple.controlcenter WiFi -int 24
        spotlight_config=/System/Volumes/Data/.Spotlight-V100/VolumeConfiguration.plist
        if ! /usr/libexec/PlistBuddy -c "Print :Exclusions" "$spotlight_config" | /usr/bin/grep -qxF "    /Users/${flakeConfig.user.name}/dev"; then
          /usr/libexec/PlistBuddy -c "Add :Exclusions: string /Users/${flakeConfig.user.name}/dev" "$spotlight_config"
          /usr/bin/killall mds
        fi
      '';

      launchd.daemons.caffeinate.serviceConfig = {
        ProgramArguments = [
          "/usr/bin/caffeinate"
          "-s"
        ];
        RunAtLoad = true;
        KeepAlive = true;
      };

      system.keyboard = {
        enableKeyMapping = true;
        remapCapsLockToEscape = true;
      };
    };
}
