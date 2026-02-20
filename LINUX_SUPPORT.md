# Linux Support Summary

This document summarizes all changes made to adapt the Mole project for Linux/Ubuntu compatibility.

## Changes Made

### 1. install.sh - Updated for Linux support

**File:** `install.sh`

- Removed macOS-only check that prevented installation on Linux
- Added platform detection to download appropriate binaries
- Updated `download_binary()` function to support both macOS and Linux
- Made xattr command execution macOS-only
- Updated `perform_update()` to skip Homebrew checks on Linux

### 2. Go Build Tags - Removed darwin restrictions

**Files:**
- `cmd/analyze/main.go` - Changed `//go:build darwin` to `//go:build darwin || linux`
- `cmd/analyze/view.go` - Changed `//go:build darwin` to `//go:build darwin || linux`

**Files Created:**
- `cmd/analyze/scanner_darwin.go` - macOS-specific implementation of `getLastAccessTimeFromInfo()`
- `cmd/analyze/scanner_linux.go` - Linux-specific implementation of `getLastAccessTimeFromInfo()`

**Reason:** Different platforms use different system calls to access file timestamps

### 3. Status Metrics - Linux compatibility

**File:** `cmd/status/metrics_disk.go`

- Added Linux-specific mount points to `skipDiskMounts` map:
  - `/run`, `/sys`, `/proc`, `/snap`

### 4. Shell Scripts - Linux adaptations

**File:** `bin/touchid.sh`

- Renamed functions to be platform-agnostic:
  - `is_touchid_configured()` → `is_biometric_configured()`
  - `supports_touchid()` → `supports_biometric()`
  - `enable_touchid()` → `enable_biometric()`
  - `disable_touchid()` → `disable_biometric()`
- Added platform detection
- Implemented Linux fingerprint authentication support using `pam_fprintd.so`
- Created separate implementations for macOS (Touch ID) and Linux (fingerprint)

### 5. Platform Configuration - New file

**File:** `lib/core/platform.sh` (NEW)

- Platform detection function
- Platform-specific path definitions:
  - Cache directories
  - Config directories
  - Applications directory
  - Trash directory
- Platform-specific command definitions:
  - `open` → macOS: `open`, Linux: `xdg-open`
  - File reveal commands for different file managers
- Browser cache directory helpers
- Development tool cache directory helpers

### 6. Docker Support

**Files Created:**
- `Dockerfile` - Ubuntu 22.04 based Docker image for testing
- `docker-compose.yml` - Docker Compose configuration for easy testing

**Dockerfile Features:**
- Ubuntu 22.04 base image
- Installs Go 1.22.5
- Installs build dependencies
- Installs fingerprint authentication libraries (`libpam-fprintd`, `fprintd`)
- Builds project for Linux
- Sets up test environment
- Creates test user

## Building for Linux

### Manual Build
```bash
# Build for Linux amd64
GOOS=linux GOARCH=amd64 go build -ldflags="-s -w" -o bin/analyze-linux-amd64 ./cmd/analyze
GOOS=linux GOARCH=amd64 go build -ldflags="-s -w" -o bin/status-linux-amd64 ./cmd/status

# Or use Makefile target
make release-linux-amd64
```

### Docker Build
```bash
# Build Docker image
docker build -t mole-linux-test .

# Run in Docker
docker run --rm -it mole-linux-test /bin/bash
```

## Platform-Specific Features

### macOS (Darwin)
- Touch ID authentication for sudo
- macOS-specific paths (`~/Library/Caches`, `/Applications`, etc.)
- `open` command for file operations
- System volume monitoring

### Linux
- Fingerprint authentication for sudo (via `libpam-fprintd`)
- Linux-specific paths (`~/.cache`, `~/.config`, etc.)
- `xdg-open` command for file operations
- Support for various file managers (Nautilus, Dolphin, Thunar)

## Testing

### Testing on macOS (native)
```bash
make build
./mole --help
```

### Testing on Linux (via Docker)
```bash
# Build Docker image
docker build -t mole-linux-test .

# Run tests
docker run --rm -v "$(pwd)/bin:/app/bin:ro" ubuntu:22.04 /app/bin/analyze-linux-amd64 --version
```

## Known Limitations

1. Some macOS-specific features are not available on Linux:
   - Touch ID (replaced with fingerprint authentication)
   - macOS system optimization tools
   - Xcode-specific cleanup

2. Some features are experimental on Linux:
   - File manager integration
   - System-level optimizations

3. The main `mole` script still has some macOS-specific commands that will show warnings on Linux

## Future Improvements

1. Add Linux-specific system optimization routines
2. Implement Linux package manager integration
3. Add more Linux file manager support
4. Create Linux-specific documentation
5. Add systemd service integration for monitoring
