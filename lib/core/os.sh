#!/bin/bash
# Mole - OS Detection and Platform-Specific Utilities
# Handles cross-platform differences between macOS and Linux

set -euo pipefail

if [[ -n "${MOLE_OS_LOADED:-}" ]]; then
    return 0
fi
readonly MOLE_OS_LOADED=1

detect_os() {
    case "$(uname -s)" in
        Darwin*)
            echo "macos"
            ;;
        Linux*)
            echo "linux"
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

MOLE_OS="$(detect_os)"
readonly MOLE_OS

is_macos() {
    [[ "$MOLE_OS" == "macos" ]]
}

is_linux() {
    [[ "$MOLE_OS" == "linux" ]]
}

detect_linux_distro() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        echo "${ID:-unknown}"
    elif [[ -f /etc/debian_version ]]; then
        echo "debian"
    elif [[ -f /etc/redhat-release ]]; then
        echo "rhel"
    elif [[ -f /etc/arch-release ]]; then
        echo "arch"
    else
        echo "unknown"
    fi
}

get_stat_cmd() {
    if is_macos; then
        echo "/usr/bin/stat"
    else
        echo "stat"
    fi
}

STAT_CMD="$(get_stat_cmd)"

get_file_size() {
    local file="$1"
    local result
    if is_macos; then
        result=$($STAT_CMD -f%z "$file" 2> /dev/null)
    else
        result=$($STAT_CMD -c%s "$file" 2> /dev/null)
    fi
    echo "${result:-0}"
}

get_file_mtime() {
    local file="$1"
    [[ -z "$file" ]] && {
        echo "0"
        return
    }
    local result
    if is_macos; then
        result=$($STAT_CMD -f%m "$file" 2> /dev/null || echo "")
    else
        result=$($STAT_CMD -c%Y "$file" 2> /dev/null || echo "")
    fi
    if [[ "$result" =~ ^[0-9]+$ ]]; then
        echo "$result"
    else
        echo "0"
    fi
}

get_file_owner() {
    local file="$1"
    if is_macos; then
        $STAT_CMD -f%Su "$file" 2> /dev/null || echo ""
    else
        $STAT_CMD -c%U "$file" 2> /dev/null || echo ""
    fi
}

get_file_flags() {
    local file="$1"
    if is_macos; then
        $STAT_CMD -f%Sf "$file" 2> /dev/null || echo ""
    else
        echo ""
    fi
}

get_cpu_cores() {
    if is_macos; then
        sysctl -n hw.ncpu 2> /dev/null || echo 4
    else
        nproc 2> /dev/null || grep -c ^processor /proc/cpuinfo 2> /dev/null || echo 4
    fi
}

get_os_version() {
    if is_macos; then
        sw_vers -productVersion 2> /dev/null || echo "Unknown"
    else
        if [[ -f /etc/os-release ]]; then
            . /etc/os-release
            echo "${VERSION_ID:-${VERSION:-Unknown}}"
        else
            uname -r
        fi
    fi
}

get_os_name() {
    if is_macos; then
        echo "macOS"
    else
        if [[ -f /etc/os-release ]]; then
            . /etc/os-release
            echo "${PRETTY_NAME:-Linux}"
        else
            echo "Linux"
        fi
    fi
}

get_kernel_info() {
    uname -r
}

get_architecture() {
    local arch
    arch=$(uname -m)
    case "$arch" in
        arm64 | aarch64)
            if is_macos; then
                echo "Apple Silicon"
            else
                echo "ARM64"
            fi
            ;;
        x86_64 | amd64)
            echo "x86_64"
            ;;
        *)
            echo "$arch"
            ;;
    esac
}

get_free_disk_space() {
    local target="${1:-/}"
    if is_macos; then
        if [[ -d "/System/Volumes/Data" && "$target" == "/" ]]; then
            target="/System/Volumes/Data"
        fi
    fi
    df -h "$target" 2> /dev/null | awk 'NR==2 {print $4}' || echo "Unknown"
}

get_total_disk_space() {
    local target="${1:-/}"
    if is_macos; then
        if [[ -d "/System/Volumes/Data" && "$target" == "/" ]]; then
            target="/System/Volumes/Data"
        fi
    fi
    df -h "$target" 2> /dev/null | awk 'NR==2 {print $2}' || echo "Unknown"
}

get_home_dir() {
    local user="${1:-$USER}"
    if is_macos; then
        if command -v dscl > /dev/null 2>&1; then
            local home
            home=$(dscl . -read "/Users/$user" NFSHomeDirectory 2> /dev/null | awk '{print $2}' | head -1 || true)
            if [[ -n "$home" ]]; then
                echo "$home"
                return
            fi
        fi
    fi
    eval echo "~$user" 2> /dev/null || echo "/home/$user"
}

get_package_manager() {
    if is_macos; then
        if command -v brew > /dev/null 2>&1; then
            echo "brew"
        else
            echo "none"
        fi
    else
        if command -v apt-get > /dev/null 2>&1; then
            echo "apt"
        elif command -v dnf > /dev/null 2>&1; then
            echo "dnf"
        elif command -v yum > /dev/null 2>&1; then
            echo "yum"
        elif command -v pacman > /dev/null 2>&1; then
            echo "pacman"
        elif command -v zypper > /dev/null 2>&1; then
            echo "zypper"
        else
            echo "none"
        fi
    fi
}

get_cache_dir() {
    if is_macos; then
        echo "$HOME/Library/Caches"
    else
        echo "${XDG_CACHE_HOME:-$HOME/.cache}"
    fi
}

get_config_dir() {
    if is_macos; then
        echo "$HOME/Library/Application Support"
    else
        echo "${XDG_CONFIG_HOME:-$HOME/.config}"
    fi
}

get_data_dir() {
    if is_macos; then
        echo "$HOME/Library/Application Support"
    else
        echo "${XDG_DATA_HOME:-$HOME/.local/share}"
    fi
}

get_trash_dir() {
    if is_macos; then
        echo "$HOME/.Trash"
    else
        echo "${XDG_DATA_HOME:-$HOME/.local/share}/Trash"
    fi
}

get_temp_dir() {
    echo "${TMPDIR:-/tmp}"
}

get_user_applications_dir() {
    if is_macos; then
        echo "$HOME/Applications"
    else
        echo "$HOME/.local/share/applications"
    fi
}

get_system_applications_dir() {
    if is_macos; then
        echo "/Applications"
    else
        echo "/usr/share/applications"
    fi
}

has_systemd() {
    is_linux && command -v systemctl > /dev/null 2>&1
}

has_gui() {
    if is_macos; then
        return 0
    else
        [[ -n "${DISPLAY:-}" ]] || [[ -n "${WAYLAND_DISPLAY:-}" ]]
    fi
}

is_docker() {
    [[ -f /.dockerenv ]] || grep -q 'docker\|lxc' /proc/1/cgroup 2> /dev/null
}

is_wsl() {
    is_linux && grep -qi microsoft /proc/version 2> /dev/null
}

sed_inplace() {
    local file="$1"
    shift
    if is_macos; then
        sed -i '' "$@" "$file"
    else
        sed -i "$@" "$file"
    fi
}

get_sudo_preserve_env_flag() {
    if is_macos; then
        echo ""
    else
        echo "-E"
    fi
}
