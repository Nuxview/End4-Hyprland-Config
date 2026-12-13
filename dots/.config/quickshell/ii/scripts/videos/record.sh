#!/usr/bin/env bash

notify() {
    notify-send -a Recorder "$@" || :
}

die() {
    notify "Recording failed" "$1"
    printf '%s\n' "$1" >&2
    exit 1
}

sound=0
target=region
region=
output=
operation=start
while (($#)); do
    case "$1" in
        --sound) sound=1 ;;
        --fullscreen) target=screen ;;
        --portal) target=portal ;;
        --status) operation=status ;;
        --stop) operation=stop ;;
        --region|--output)
            [[ $# -ge 2 && -n $2 ]] || die "Missing value for $1."
            if [[ $1 == --region ]]; then region=$2; else output=$2; fi
            shift ;;
        *) die "Unknown recording option: $1." ;;
    esac
    shift
done

: "${XDG_RUNTIME_DIR:?A desktop session is required}"
session_dir="$XDG_RUNTIME_DIR/end4-recorder-${HYPRLAND_INSTANCE_SIGNATURE:-default}"
mkdir -p -- "$session_dir" || die "Could not create the recording session directory."
pid_file="$session_dir/pid"
exec 9>"$session_dir/lock" || die "Could not open the recording session lock."

if ! flock -n 9; then
    [[ $operation == status ]] && exit 0
    if read -r pid < "$pid_file" && [[ $pid =~ ^[1-9][0-9]*$ ]]; then
        kill -INT "$pid" 2>/dev/null
    fi
    exit
fi
[[ $operation == status ]] && exit 1
[[ $operation == stop ]] && exit 0

if [[ $target == portal ]]; then
    command -v gpu-screen-recorder >/dev/null || die "Install GPU Screen Recorder to capture a window or workspace."
    recorder=(gpu-screen-recorder -w portal -f 30 -k h264 -fallback-cpu-encoding yes)
    ((sound)) && recorder+=(-a default_output -ac aac)
else
    recorder=(wf-recorder --pixel-format yuv420p -t -y)
    if [[ $target == screen && -z $output ]]; then
        output=$(hyprctl monitors -j | jq -er '.[] | select(.focused) | .name') ||
            die "Could not identify the focused monitor."
    fi
    [[ -z $output ]] || recorder+=(-o "$output")
    if [[ $target == region ]]; then
        if [[ -z $region ]]; then
            region=$(slurp) || exit 0
        fi
        [[ $region =~ ^-?[0-9]+,-?[0-9]+\ [1-9][0-9]*x[1-9][0-9]*$ ]] || die "Invalid recording region."
        recorder+=(--geometry "$region")
    fi
    if ((sound)); then
        sink=$(pactl get-default-sink) && [[ -n $sink ]] || die "Could not identify the desktop audio output."
        recorder+=("--audio=$sink.monitor")
    fi
fi

config="${XDG_CONFIG_HOME:-$HOME/.config}/illogical-impulse/config.json"
save_dir=$(jq -er '.screenRecord.savePath | strings | select(length > 0)' "$config" 2>/dev/null) ||
    save_dir=$(xdg-user-dir VIDEOS 2>/dev/null)
save_dir=${save_dir:-$HOME/Videos}
mkdir -p -- "$save_dir" || die "Could not create the recording directory."
file=$(mktemp --suffix=.mp4 "$save_dir/recording_$(date '+%Y-%m-%d_%H.%M.%S')_XXXXXX") ||
    die "Could not create a recording file."

# Each recorder uses a different flag for the destination.
if [[ $target == portal ]]; then
    recorder+=(-o "$file")
else
    recorder+=(-f "$file")
fi
"${recorder[@]}" &
pid=$!
printf '%s\n' "$pid" > "$pid_file"
wait "$pid"
status=$?
rm -f -- "$pid_file"

if [[ ! -s $file ]]; then
    rm -f -- "$file"
    ((status == 0)) || die "The recorder did not produce a video. Check the recorder output."
elif ((status == 0 || status == 130 || status == 255)); then
    notify "Recording saved" "$file"
else
    die "The recorder exited with status $status. Partial recording: $file"
fi
