service="org.nix-community.home.text-to-speech"

case "$1" in
  say)
    file=$(mktemp)
    "$0" save "$file" "$2"
    afplay "$file"
    ;;
  save)
    launchctl start "$service"
    curl --silent --retry 30 --retry-delay 1 --retry-connrefused \
      --output /dev/null http://localhost:17630
    curl --silent --show-error --fail \
      --output "$2" --json @- http://localhost:17630/v1/audio/speech <<JSON
{
  "model": "mlx-community/fish-audio-drama-3-4bit",
  "input": "$(echo "$3" | tr '"\\\n\t' ' ')",
  "ref_audio": "$VOICE_REFERENCE",
  "ref_text": "So here's the puzzle. Every machine starts from the same recipe. Why do they still end up different? Let's find out.",
  "response_format": "wav"
}
JSON
    ;;
  stop)
    launchctl stop "$service"
    ;;
esac
