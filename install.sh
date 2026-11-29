#!/usr/bin/env bash
#
# Install nvim-config on Linux and macOS.
#
# The repository is cloned and validated before existing directories
# are changed.
#
# Existing directories are renamed, not copied.
# Only one backup is retained for each directory.
# Previous backups are preserved until the new installation succeeds.
# Git metadata is removed before activation so the user can initialize
# their own Git repository later.
#
# Usage:
#   ./install.sh
#   ./install.sh --skip-runtime-data-backup
#   ./install.sh --repository "https://github.com/hetfs/nvim-config.git"

set -Eeuo pipefail

# ---------------------------------------------------------------------------
# Arguments.
# ---------------------------------------------------------------------------

REPOSITORY="https://github.com/hetfs/nvim-config.git"
SKIP_RUNTIME_DATA_BACKUP=false

usage() {
    cat <<'EOF'
Usage:
  ./install.sh [OPTIONS]

Options:
  --repository URL              Git repository to install.
  --skip-runtime-data-backup    Do not back up or replace runtime data.
  -h, --help                    Display this help message.

Examples:
  ./install.sh
  ./install.sh --skip-runtime-data-backup
  ./install.sh --repository "https://github.com/hetfs/nvim-config.git"
EOF
}

while (($#)); do
    case "$1" in
    --repository)
        if (($# < 2)) || [[ -z "$2" ]]; then
            echo "Error: --repository requires a URL." >&2
            exit 1
        fi
        REPOSITORY=$2
        shift 2
        ;;
    --skip-runtime-data-backup)
        SKIP_RUNTIME_DATA_BACKUP=true
        shift
        ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        echo "Error: Unknown option: $1" >&2
        usage >&2
        exit 1
        ;;
    esac
done

# ---------------------------------------------------------------------------
# Requirements.
# ---------------------------------------------------------------------------

if [[ -z "${HOME:-}" || ! -d "$HOME" ]]; then
    echo "Error: HOME is not set to an existing directory." >&2
    exit 1
fi

for command_name in git nvim; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        echo "Error: Required command '$command_name' was not found." >&2
        exit 1
    fi
done

# ---------------------------------------------------------------------------
# Installation paths.
# ---------------------------------------------------------------------------

CONFIG_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}"

CONFIG="$CONFIG_ROOT/nvim"
CONFIG_BACKUP="$CONFIG_ROOT/nvim.bak"

DATA="$DATA_ROOT/nvim"
DATA_BACKUP="$DATA_ROOT/nvim.bak"

TRANSACTION_ID="$(date +%s)-$$"

STAGING="$CONFIG_ROOT/nvim-install-$TRANSACTION_ID"

CONFIG_BACKUP_PREVIOUS="$CONFIG_ROOT/nvim.bak-$TRANSACTION_ID"
DATA_BACKUP_PREVIOUS="$DATA_ROOT/nvim.bak-$TRANSACTION_ID"

LOCK="$CONFIG_ROOT/nvim-install.lock"

# Create parent directories before acquiring the lock.
mkdir -p "$CONFIG_ROOT"

if [[ "$SKIP_RUNTIME_DATA_BACKUP" == false ]]; then
    mkdir -p "$DATA_ROOT"
fi

# ---------------------------------------------------------------------------
# Helper functions.
# ---------------------------------------------------------------------------

path_exists() {
    [[ -e "$1" || -L "$1" ]]
}

validate_directory_path() {
    local path=$1

    if path_exists "$path" && [[ ! -d "$path" ]]; then
        echo "Error: Expected a directory, but found another file-system object:" >&2
        echo "  $path" >&2
        return 1
    fi
}

remove_held_backup() {
    local path=$1

    if ! path_exists "$path"; then
        return 0
    fi

    if rm -rf -- "$path"; then
        return 0
    fi

    echo "Warning: Previous backup could not be removed." >&2
    echo "It was retained at: $path" >&2
}

version_at_least() {
    local actual_major=$1
    local actual_minor=$2
    local actual_patch=$3

    local required_major=0
    local required_minor=12
    local required_patch=0

    if ((actual_major > required_major)); then
        return 0
    fi

    if ((actual_major < required_major)); then
        return 1
    fi

    if ((actual_minor > required_minor)); then
        return 0
    fi

    if ((actual_minor < required_minor)); then
        return 1
    fi

    ((actual_patch >= required_patch))
}

# ---------------------------------------------------------------------------
# Installation state.
# ---------------------------------------------------------------------------

LOCK_ACQUIRED=false

CONFIG_BACKUP_PREVIOUS_MOVED=false
DATA_BACKUP_PREVIOUS_MOVED=false

CONFIG_MOVED=false
DATA_MOVED=false

NEW_CONFIG_ACTIVATED=false
INSTALLATION_COMMITTED=false

# ---------------------------------------------------------------------------
# Rollback.
# ---------------------------------------------------------------------------

rollback() {
    echo "Warning: Installation failed. Attempting to restore previous directories." >&2

    # Move the failed installation out of the target.
    if [[ "$NEW_CONFIG_ACTIVATED" == true ]] && path_exists "$CONFIG"; then
        if mv -- "$CONFIG" "$STAGING"; then
            echo "Failed installation moved out of the target."
        else
            echo "Warning: Could not move failed installation out of: $CONFIG" >&2
        fi
    fi

    # Restore runtime data.
    if [[ "$DATA_MOVED" == true ]] &&
        path_exists "$DATA_BACKUP" &&
        ! path_exists "$DATA"; then

        if mv -- "$DATA_BACKUP" "$DATA"; then
            echo "Previous runtime data restored."
        else
            echo "Warning: Could not restore runtime data from: $DATA_BACKUP" >&2
        fi
    fi

    # Restore configuration.
    if [[ "$CONFIG_MOVED" == true ]] &&
        path_exists "$CONFIG_BACKUP" &&
        ! path_exists "$CONFIG"; then

        if mv -- "$CONFIG_BACKUP" "$CONFIG"; then
            echo "Previous configuration restored."
        else
            echo "Warning: Could not restore configuration from: $CONFIG_BACKUP" >&2
        fi
    fi

    # Restore the previous runtime-data backup.
    if [[ "$DATA_BACKUP_PREVIOUS_MOVED" == true ]]; then
        if path_exists "$DATA_BACKUP_PREVIOUS" &&
            ! path_exists "$DATA_BACKUP"; then

            if mv -- "$DATA_BACKUP_PREVIOUS" "$DATA_BACKUP"; then
                echo "Previous runtime-data backup restored."
            else
                echo "Warning: Previous runtime-data backup remains at:" >&2
                echo "  $DATA_BACKUP_PREVIOUS" >&2
            fi
        elif path_exists "$DATA_BACKUP_PREVIOUS"; then
            echo "Warning: Previous runtime-data backup was preserved at:" >&2
            echo "  $DATA_BACKUP_PREVIOUS" >&2
        fi
    fi

    # Restore the previous configuration backup.
    if [[ "$CONFIG_BACKUP_PREVIOUS_MOVED" == true ]]; then
        if path_exists "$CONFIG_BACKUP_PREVIOUS" &&
            ! path_exists "$CONFIG_BACKUP"; then

            if mv -- "$CONFIG_BACKUP_PREVIOUS" "$CONFIG_BACKUP"; then
                echo "Previous configuration backup restored."
            else
                echo "Warning: Previous configuration backup remains at:" >&2
                echo "  $CONFIG_BACKUP_PREVIOUS" >&2
            fi
        elif path_exists "$CONFIG_BACKUP_PREVIOUS"; then
            echo "Warning: Previous configuration backup was preserved at:" >&2
            echo "  $CONFIG_BACKUP_PREVIOUS" >&2
        fi
    fi
}

# ---------------------------------------------------------------------------
# Cleanup.
# ---------------------------------------------------------------------------

cleanup() {
    local exit_code=$?

    trap - EXIT INT TERM

    if [[ "$INSTALLATION_COMMITTED" == false ]]; then
        rollback
    fi

    # Remove incomplete staging directory.
    if path_exists "$STAGING"; then
        if ! rm -rf -- "$STAGING"; then
            echo "Warning: Could not remove staging directory: $STAGING" >&2
        fi
    fi

    # Release installation lock.
    if [[ "$LOCK_ACQUIRED" == true ]]; then
        if ! rmdir -- "$LOCK" 2>/dev/null; then
            echo "Warning: Could not remove installation lock: $LOCK" >&2
        fi
    fi

    exit "$exit_code"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# ---------------------------------------------------------------------------
# Installation lock.
# Prevent concurrent installer executions.
# ---------------------------------------------------------------------------

if ! mkdir -- "$LOCK" 2>/dev/null; then
    echo "Error: Another installation may already be running." >&2
    echo "Or the installation lock already exists: $LOCK" >&2
    exit 1
fi

LOCK_ACQUIRED=true

# ---------------------------------------------------------------------------
# Preflight checks.
# ---------------------------------------------------------------------------

version_output="$(nvim --version | head -n 1)"

if [[ "$version_output" =~ NVIM\ v([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
    NVIM_MAJOR=${BASH_REMATCH[1]}
    NVIM_MINOR=${BASH_REMATCH[2]}
    NVIM_PATCH=${BASH_REMATCH[3]}
else
    echo "Error: Could not parse the installed Neovim version:" >&2
    echo "  $version_output" >&2
    exit 1
fi

if ! version_at_least "$NVIM_MAJOR" "$NVIM_MINOR" "$NVIM_PATCH"; then
    echo "Error: Neovim 0.12.0 or later is required." >&2
    echo "Detected: $NVIM_MAJOR.$NVIM_MINOR.$NVIM_PATCH" >&2
    exit 1
fi

validate_directory_path "$CONFIG"
validate_directory_path "$CONFIG_BACKUP"

if [[ "$SKIP_RUNTIME_DATA_BACKUP" == false ]]; then
    validate_directory_path "$DATA"
    validate_directory_path "$DATA_BACKUP"
fi

if path_exists "$STAGING"; then
    echo "Error: Staging directory already exists: $STAGING" >&2
    exit 1
fi

if path_exists "$CONFIG_BACKUP_PREVIOUS" ||
    path_exists "$DATA_BACKUP_PREVIOUS"; then
    echo "Error: A transaction holding directory already exists." >&2
    exit 1
fi

echo "Neovim version: $NVIM_MAJOR.$NVIM_MINOR.$NVIM_PATCH"
echo "Repository: $REPOSITORY"
echo "Install target: $CONFIG"
echo "Configuration backup: $CONFIG_BACKUP"

if [[ "$SKIP_RUNTIME_DATA_BACKUP" == true ]]; then
    echo "Runtime-data backup: skipped"
else
    echo "Runtime-data backup: $DATA_BACKUP"
fi

# ---------------------------------------------------------------------------
# Step 1: Clone into a temporary staging directory.
# ---------------------------------------------------------------------------

echo
echo "[1/4] Cloning repository..."

if ! git clone --depth 1 -- "$REPOSITORY" "$STAGING"; then
    echo "Error: Git clone failed. Existing directories were not changed." >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# Step 2: Validate the cloned repository.
# ---------------------------------------------------------------------------

echo
echo "[2/4] Validating cloned repository..."

if [[ ! -f "$STAGING/init.lua" ]]; then
    echo "Error: The cloned repository is missing init.lua." >&2
    exit 1
fi

if [[ ! -d "$STAGING/.git" ]]; then
    echo "Error: The cloned repository is missing its .git directory." >&2
    exit 1
fi

echo "Repository structure validated."

# Remove Git metadata before touching existing directories.
echo "Removing cloned Git metadata..."

rm -rf -- "$STAGING/.git"

if path_exists "$STAGING/.git"; then
    echo "Error: Could not remove Git metadata from the staged configuration." >&2
    exit 1
fi

echo "Git metadata removed."

# ---------------------------------------------------------------------------
# Step 3: Prepare backups.
# ---------------------------------------------------------------------------

echo
echo "[3/4] Preparing backups..."

# Preserve the previous configuration backup.
if path_exists "$CONFIG_BACKUP"; then
    mv -- "$CONFIG_BACKUP" "$CONFIG_BACKUP_PREVIOUS"
    CONFIG_BACKUP_PREVIOUS_MOVED=true

    echo "Previous configuration backup preserved temporarily."
fi

# Preserve the previous runtime-data backup.
if [[ "$SKIP_RUNTIME_DATA_BACKUP" == false ]] &&
    path_exists "$DATA_BACKUP"; then

    mv -- "$DATA_BACKUP" "$DATA_BACKUP_PREVIOUS"
    DATA_BACKUP_PREVIOUS_MOVED=true

    echo "Previous runtime-data backup preserved temporarily."
fi

# Rename the existing configuration.
if path_exists "$CONFIG"; then
    mv -- "$CONFIG" "$CONFIG_BACKUP"
    CONFIG_MOVED=true

    echo "Configuration renamed:"
    echo "  $CONFIG"
    echo "  -> $CONFIG_BACKUP"
fi

# Rename existing runtime data when backup is enabled.
if [[ "$SKIP_RUNTIME_DATA_BACKUP" == false ]] &&
    path_exists "$DATA"; then

    mv -- "$DATA" "$DATA_BACKUP"
    DATA_MOVED=true

    echo "Runtime data renamed:"
    echo "  $DATA"
    echo "  -> $DATA_BACKUP"
fi

# ---------------------------------------------------------------------------
# Step 4: Activate the new configuration.
# ---------------------------------------------------------------------------

echo
echo "[4/4] Installing configuration..."

mv -- "$STAGING" "$CONFIG"
NEW_CONFIG_ACTIVATED=true

if path_exists "$CONFIG/.git"; then
    echo "Error: Git metadata unexpectedly exists in the installed configuration." >&2
    exit 1
fi

# The new installation is now committed.
INSTALLATION_COMMITTED=true

# ---------------------------------------------------------------------------
# Installation committed.
# Previous backups can now be discarded.
# ---------------------------------------------------------------------------

if [[ "$CONFIG_BACKUP_PREVIOUS_MOVED" == true ]]; then
    remove_held_backup "$CONFIG_BACKUP_PREVIOUS"
fi

if [[ "$DATA_BACKUP_PREVIOUS_MOVED" == true ]]; then
    remove_held_backup "$DATA_BACKUP_PREVIOUS"
fi

# ---------------------------------------------------------------------------
# Installation completed.
# ---------------------------------------------------------------------------

echo
echo "Neovim configuration installed successfully."
echo "Configuration: $CONFIG"

if path_exists "$CONFIG_BACKUP"; then
    echo "Previous configuration backup: $CONFIG_BACKUP"
fi

if path_exists "$DATA_BACKUP"; then
    echo "Previous runtime-data backup: $DATA_BACKUP"
fi

echo "Git metadata: removed"
echo
echo "Start Neovim!"
echo "Run: nvim"
