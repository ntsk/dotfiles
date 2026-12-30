{ pkgs, lib, ... }:

# iOS Simulator helper functions
# xcrun simctl requires Xcode installation
{
  programs.zsh.initContent = lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
    function _sim-list-devices() {
      xcrun simctl list devices available -j | jq -r --arg state "$1" '
        .devices | to_entries[]
        | (.key | sub(".*SimRuntime\\."; "")) as $runtime
        | .value[]
        | select($state == "" or .state == $state)
        | [.name, $runtime, .udid] | @tsv'
    }

    function _sim-select-device() {
      local devices=$(_sim-list-devices Booted)
      if [ -z "$devices" ]; then
        return 1
      elif [ $(echo "$devices" | wc -l) -eq 1 ]; then
        echo "$devices" | cut -f 3
      else
        echo "$devices" | fzf | cut -f 3
      fi
    }

    function _sim-select-app() {
      xcrun simctl listapps $1 | plutil -convert json -o - - \
        | jq -r 'to_entries[] | select(.value.ApplicationType == "User") | .key' | fzf
    }

    # Obtain a screenshot from a simulator
    function sim-screen() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi
      xcrun simctl io ''${device} screenshot ~/Desktop/''${1:-screen.png}
    }

    # Install selected app
    function sim-install() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi
      local app=$(find ./ -name "*.app" -type d | fzf)
      if [ -z "$app" ]; then
        echo "No app selected."
        return 1
      fi
      local bundle_id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "''${app}/Info.plist")
      xcrun simctl install ''${device} "''${app}" && xcrun simctl launch ''${device} ''${bundle_id}
    }

    # Uninstall selected app
    function sim-uninstall() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi
      local bundle_id=$(_sim-select-app ''${device})
      if [ -z "$bundle_id" ]; then
        echo "No app selected."
        return 1
      fi
      xcrun simctl uninstall ''${device} ''${bundle_id}
    }

    # Open selected app
    function sim-open() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi
      local bundle_id=$(_sim-select-app ''${device})
      if [ -z "$bundle_id" ]; then
        echo "No app selected."
        return 1
      fi
      xcrun simctl launch ''${device} ''${bundle_id}
    }

    # Open URL
    function sim-link() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi
      xcrun simctl openurl ''${device} $1
    }

    # Switch light/dark appearance
    function sim-appearance() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi
      local appearance=$(xcrun simctl ui ''${device} appearance)
      if [ "$appearance" = "dark" ]; then
        xcrun simctl ui ''${device} appearance light
        echo "Light appearance"
      else
        xcrun simctl ui ''${device} appearance dark
        echo "Dark appearance"
      fi
    }

    # Record a video of the simulator display
    function sim-record() {
      local device=$(_sim-select-device)
      if [ -z "$device" ]; then
        echo "No booted simulator found."
        return 1
      fi

      local file_name=record-$(date '+%y%m%d%H%M%S')
      local your_path=~/Desktop

      xcrun simctl io ''${device} recordVideo --codec h264 ''${your_path}/''${file_name}.mp4 &
      local pid=$!

      printf "Recording, finish? [y]"
      while read isFinished; do
        case "$isFinished" in
          "y" | "Y") break ;;
          *) printf "Incorrect value." ;;
        esac
      done

      kill -INT $pid
      wait $pid

      printf "Finished the recording process : $pid\nSaved to ''${your_path}/''${file_name}.mp4\n"

      echo "Converts to GIF? [y]"
      read convertGif
      case $convertGif in
        "y" | "Y") ffmpeg -i ''${your_path}/''${file_name}.mp4 -an -r 15 -pix_fmt rgb24 -f gif ''${your_path}/''${file_name}.gif ;;
        *) ;;
      esac
    }

    # Select a simulator with fzf and boot it
    function sim-start() {
      local device=$(_sim-list-devices Shutdown | fzf | cut -f 3)
      if [ -z "$device" ]; then
        echo "No simulator selected."
        return 1
      fi
      xcrun simctl boot ''${device} || return 1
      open -a Simulator 2>/dev/null || open -a DeviceHub
    }

    # Select a booted simulator with fzf and shut it down
    function sim-stop() {
      local device=$(_sim-list-devices Booted | fzf | cut -f 3)
      if [ -z "$device" ]; then
        echo "No simulator selected."
        return 1
      fi
      xcrun simctl shutdown ''${device}
    }
  '';
}
