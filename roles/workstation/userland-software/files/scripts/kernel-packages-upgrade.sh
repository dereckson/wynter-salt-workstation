#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: kernel-packages-upgrade SERIES [options]

Examples:
  kernel-packages-upgrade 7.3
  kernel-packages-upgrade 7.3.10
  kernel-packages-upgrade 7.3 --no-install
  kernel-packages-upgrade 7.3 --all-rpms

Options:
  --dir DIR       Destination base directory (default: current directory)
  --no-install    Download only, do not run dnf install
  --all-rpms      Install every downloaded RPM (manual "./*" behaviour)
  -h, --help      Show help

Environment:
  KERNEL_LIST_LIMIT   Maximum number of builds to show (default: 200)
EOF
}

SERIES=""
BASE_DIR="$PWD"
DO_INSTALL=1
ALL_RPMS=0
LIMIT="${KERNEL_LIST_LIMIT:-200}"
ARCH="$(uname -m)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      if [[ $# -lt 2 ]]; then
        echo "--dir requires a directory argument" >&2
        exit 1
      fi
      BASE_DIR="$2"
      shift 2
      ;;

    --no-install)
      DO_INSTALL=0
      shift
      ;;

    --all-rpms)
      ALL_RPMS=1
      shift
      ;;

    -h|--help)
      usage
      exit 0
      ;;

    -*)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;

    *)
      if [[ -n $SERIES ]]; then
        echo "Only one kernel series argument is allowed." >&2
        exit 1
      fi
      SERIES="$1"
      shift
      ;;
  esac
done

if [[ -z $SERIES ]]; then
  usage >&2
  exit 1
fi

for cmd in koji whiptail awk sort; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing dependency: $cmd" >&2

    case "$cmd" in
      whiptail)
        echo "Install it with: sudo dnf install newt" >&2
        ;;
      koji)
        echo "Install it with: sudo dnf install koji" >&2
        ;;
    esac

    exit 1
  fi
done

# Accept:
#   7.3
#   kernel-7.3
#   7.3.10
#   7.3.*
#   kernel-7.3.*
#   kernel-7.3.10-300.fc45
SERIES="${SERIES#kernel-}"

if [[ $SERIES == *'*'* ]]; then
  PATTERN="kernel-${SERIES}"
elif [[ $SERIES =~ ^([0-9]+\.[0-9]+)(\..*)?$ ]]; then
  major_minor="${BASH_REMATCH[1]}"
  rest="${BASH_REMATCH[2]:-}"

  if [[ -n $rest ]]; then
    # Exact minor version, e.g. 7.3.10
    PATTERN="kernel-${SERIES}*"
  else
    # Series, e.g. 7.3
    PATTERN="kernel-${major_minor}.*"
  fi
else
  PATTERN="kernel-${SERIES}*"
fi

echo "Looking for completed kernel builds matching: $PATTERN" >&2

mapfile -t builds < <(
  koji list-builds --package=kernel --pattern="$PATTERN" --state=COMPLETE |
    awk '$1 ~ /^kernel-/ {print $1}' |
    LC_ALL=C sort -Vr
)

if [[ ${#builds[@]} -eq 0 ]]; then
  echo "No completed kernel builds found for pattern: $PATTERN" >&2
  exit 1
fi

if (( ${#builds[@]} > LIMIT )); then
  echo "Limiting list to newest $LIMIT builds." >&2
  builds=("${builds[@]:0:LIMIT}")
fi

menu=()
i=1
for nvr in "${builds[@]}"; do
  menu+=("$i" "$nvr")
  ((++i))
done

choice="$(
  whiptail --title "Koji kernel builds" \
           --backtitle "Pattern: $PATTERN" \
           --menu "Select a kernel build" \
           25 110 15 \
           "${menu[@]}" \
           3>&1 1>&2 2>&3
)" || exit 1

if [[ -z $choice ]]; then
  echo "Cancelled." >&2
  exit 1
fi

SELECTED="${builds[choice - 1]}"

# Creates, for example:
#   ./kernel-7.3.10-300.fc45
DEST_DIR="$BASE_DIR/kernel-${SELECTED#kernel-}"

mkdir -p "$DEST_DIR"

if [[ -n $(ls -A "$DEST_DIR") ]]; then
  if ! whiptail --yesno \
       "Destination $DEST_DIR already exists and is not empty. Continue and reuse it?" \
       12 100; then
    echo "Cancelled." >&2
    exit 1
  fi
fi

cd "$DEST_DIR"

echo "Downloading $SELECTED into $DEST_DIR" >&2
koji download-build --arch="$ARCH" --arch=noarch "$SELECTED"

shopt -s nullglob

if (( ALL_RPMS )); then
  rpms=(./*.rpm)
else
  # Default: install the normal kernel stack, not every debug/test variant.
  rpms=(
    ./kernel-[0-9]*.rpm
    ./kernel-core-*.rpm
    ./kernel-devel-*.rpm
    ./kernel-devel-matched-*.rpm
    ./kernel-modules-*.rpm
    ./kernel-modules-core-*.rpm
    ./kernel-modules-extra-*.rpm
    ./kernel-modules-extra-matched-*.rpm
    ./kernel-modules-partner-*.rpm
    ./kernel-tools-*.rpm
    ./kernel-tools-libs-*.rpm
    ./kernel-tools-libs-devel-*.rpm
    ./kernel-headers-*.rpm
    ./kernel-doc-*.rpm
    ./libperf-*.rpm
    ./libperf-devel-*.rpm
    ./perf-*.rpm
    ./python3-perf-*.rpm
    ./python3-kernel-tools-*.rpm
    ./rtla-*.rpm
    ./rv-*.rpm
  )
fi

if [[ ${#rpms[@]} -eq 0 ]]; then
  echo "No RPM files found in $DEST_DIR" >&2
  exit 1
fi

# Remove possible duplicates caused by overlapping globs.
mapfile -t rpms < <(printf '%s\n' "${rpms[@]}" | LC_ALL=C sort -u)

if (( DO_INSTALL )); then
  if whiptail --yesno \
       "Install ${#rpms[@]} RPMs from $DEST_DIR with DNF?" \
       12 100; then
    if [[ $EUID -eq 0 ]]; then
      dnf install "${rpms[@]}"
    else
      sudo dnf install "${rpms[@]}"
    fi
  else
    echo "Downloaded to: $DEST_DIR"
    echo "Install manually from that directory."
  fi
else
  echo "Downloaded to: $DEST_DIR"
fi
