# bloyed-mdm-bypass
MDM Bypass for macOS Golden Gate | Leaner version of assafdori's MDM Bypass

# macOS MDM Bypass (Lean)

A minimal, efficient script to bypass Mobile Device Management (MDM) enrollment during macOS setup. Works in Recovery Mode after a fresh install.

## How It Works

- Creates a temporary admin user via `dscl` for initial login
- Blocks Apple's MDM enrollment domains (`deviceenrollment.apple.com`, `mdmenrollment.apple.com`, `iprofiles.apple.com`) in `/etc/hosts`
- Sets fake "profile installed" markers so macOS skips the MDM setup screen
- Touches `.AppleSetupDone` to bypass the initial setup wizard

## Requirements

- Run from **Recovery Mode Terminal** (not booted into macOS)
- Fresh macOS install (erase drive first for best results)
- Internet connection in Recovery Mode (for downloading this script)

## Usage

```bash
# Download and run
curl -L https://raw.githubusercontent.com/YOUR_USERNAME/bypass-mdm-lean/main/bypass-mdm-lean.sh -o bypass.sh && chmod +x bypass.sh && ./bypass.sh
