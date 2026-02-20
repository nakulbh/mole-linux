#!/bin/bash
# Platform-specific paths and commands

detect_platform() {
    case "$OSTYPE" in
        darwin*)
            echo "darwin"
            ;;
        linux-gnu*)
            echo "linux"
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

PLATFORM=$(detect_platform)

# Common paths
USER_HOME="${HOME:-/home/$USER}"

# Platform-specific paths
if [[ "$PLATFORM" == "darwin" ]]; then
    # macOS paths
    USER_CACHE_DIR="$HOME/Library/Caches"
    USER_CONFIG_DIR="$HOME/Library/Application Support"
    USER_LOGS_DIR="$HOME/Library/Logs"
    APPS_DIR="/Applications"
    SYSTEM_LIB_DIR="/Library"
    TRASH_DIR="$HOME/.Trash"
    
    # macOS-specific commands
    OPEN_CMD="open"
    FIND_CMD="find"
    XATTR_CMD="xattr"
    
elif [[ "$PLATFORM" == "linux" ]]; then
    # Linux paths
    USER_CACHE_DIR="$HOME/.cache"
    USER_CONFIG_DIR="$HOME/.config"
    USER_LOGS_DIR="$HOME/.local/share/logs"
    APPS_DIR="/usr/share/applications"
    SYSTEM_LIB_DIR="/usr/share"
    TRASH_DIR="$HOME/.local/share/Trash"
    
    # Linux-specific commands
    OPEN_CMD="xdg-open"
    FIND_CMD="find"
    XATTR_CMD="getfattr"
    
    # Create Linux cache directory if it doesn't exist
    mkdir -p "$USER_CACHE_DIR" 2>/dev/null || true
    mkdir -p "$USER_CONFIG_DIR" 2>/dev/null || true
    mkdir -p "$USER_LOGS_DIR" 2>/dev/null || true
fi

# Function to check if a command exists
command_exists() {
    command -v "$1" > /dev/null 2>&1
}

# Function to open a file/directory with the system default
open_file() {
    local file="$1"
    if [[ -n "$OPEN_CMD" ]] && command_exists "$OPEN_CMD"; then
        $OPEN_CMD "$file"
    else
        echo "Cannot open: No suitable command found"
        return 1
    fi
}

# Function to reveal a file in the file manager
reveal_file() {
    local file="$1"
    if [[ "$PLATFORM" == "darwin" ]]; then
        if command_exists "open"; then
            open -R "$file"
        fi
    elif [[ "$PLATFORM" == "linux" ]]; then
        if command_exists "nautilus"; then
            nautilus --select "$file" &
        elif command_exists "dolphin"; then
            dolphin --select "$file" &
        elif command_exists "thunar"; then
            thunar "$file" &
        else
            open_file "$file"
        fi
    fi
}

# Function to get browser cache directories
get_browser_cache_dirs() {
    local cache_dirs=()
    
    if [[ "$PLATFORM" == "darwin" ]]; then
        cache_dirs+=(
            "$HOME/Library/Caches/Google/Chrome/Default/Cache"
            "$HOME/Library/Caches/com.google.Chrome/Default/Cache"
            "$HOME/Library/Caches/Firefox/Profiles"
            "$HOME/Library/Caches/com.mozilla.firefox/Profiles"
            "$HOME/Library/Caches/Microsoft Edge/Default/Cache"
        )
    elif [[ "$PLATFORM" == "linux" ]]; then
        cache_dirs+=(
            "$HOME/.cache/google-chrome/Default/Cache"
            "$HOME/.cache/chromium/Default/Cache"
            "$HOME/.cache/mozilla/firefox"
            "$HOME/.cache/microsoft-edge/Default/Cache"
        )
    fi
    
    echo "${cache_dirs[@]}"
}

# Function to get development tool cache directories
get_dev_cache_dirs() {
    local cache_dirs=()
    
    if [[ "$PLATFORM" == "darwin" ]]; then
        cache_dirs+=(
            "$HOME/Library/Developer/Xcode/DerivedData"
            "$HOME/Library/Developer/Xcode/Archives"
            "$HOME/Library/Caches/com.apple.dt.Xcode"
        )
    fi
    
    # Common paths for both platforms
    cache_dirs+=(
        "$HOME/.npm"
        "$HOME/.yarn"
        "$HOME/.pnpm-store"
        "$HOME/.gradle/caches"
        "$HOME/.m2/repository"
        "$HOME/.cargo/registry"
        "$HOME/.cache/pip"
        "$HOME/go/pkg/mod"
    )
    
    echo "${cache_dirs[@]}"
}
