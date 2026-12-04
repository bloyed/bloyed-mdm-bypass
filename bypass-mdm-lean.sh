#!/bin/bash
# MDM Bypass for macOS - Lean Version
# Works during Recovery Mode after fresh install, before first boot.
#
# How it works:
# 1. Creates a temporary admin user via dscl so you can log in
# 2. Blocks Apple's MDM enrollment domains in /etc/hosts
# 3. Sets fake "profile installed" markers so macOS skips MDM setup
#
# Usage: Run in Recovery Mode Terminal after installing macOS.
# After reboot, log in with the temp account, skip all setup,
# create your real admin account, then delete the temp account.

set -e  # Exit on any error

RED='\033[1;31m'
GRN='\033[1;32m'
BLU='\033[1;34m'
NC='\033[0m'

die() { echo -e "${RED}Error: $1${NC}" >&2; exit 1; }
say() { echo -e "${GRN}✓ $1${NC}"; }
info() { echo -e "${BLU}ℹ $1${NC}"; }

# --- Detect system and data volumes ---
info "Detecting volumes..."

SYSTEM_VOL=""
DATA_VOL=""

for vol in /Volumes/*; do
    [ -d "$vol" ] || continue
    name=$(basename "$vol")
    # System volume has /System directory, isn't named "Data" or "Recovery"
    if [[ ! "$name" =~ Data$ ]] && [[ ! "$name" =~ Recovery ]] && [ -d "$vol/System" ]; then
        SYSTEM_VOL="$name"
    fi
    # Data volume is typically named "Data" or "<system> - Data"
    if [[ "$name" == "Data" ]] || [[ "$name" == *" - Data" ]]; then
        DATA_VOL="$name"
    fi
done

[ -n "$SYSTEM_VOL" ] || die "Could not find system volume"
[ -n "$DATA_VOL" ] || die "Could not find data volume"

say "System: $SYSTEM_VOL"
say "Data: $DATA_VOL"

SYS=/Volumes/$SYSTEM_VOL
DAT=/Volumes/$DATA_VOL
DSCL=$DAT/private/var/db/dslocal/nodes/Default

# --- Create temporary admin user ---
info "Creating temp admin user..."

USER="Apple"
PASS="1234"
UID=501

# Check if UID 501 is taken, find next available
if dscl -f "$DSCL" localhost -search /Local/Default/Users UniqueID 501 2>/dev/null | grep -q "UniqueID"; then
    for i in $(seq 502 600); do
        if ! dscl -f "$DSCL" localhost -search /Local/Default/Users UniqueID $i 2>/dev/null | grep -q "UniqueID"; then
            UID=$i
            break
        fi
    done
fi

dscl -f "$DSCL" localhost -create "/Local/Default/Users/$USER"
dscl -f "$DSCL" localhost -create "/Local/Default/Users/$USER" UserShell /bin/zsh
dscl -f "$DSCL" localhost -create "/Local/Default/Users/$USER" RealName "$USER"
dscl -f "$DSCL" localhost -create "/Local/Default/Users/$USER" UniqueID $UID
dscl -f "$DSCL" localhost -create "/Local/Default/Users/$USER" PrimaryGroupID 20
dscl -f "$DSCL" localhost -create "/Local/Default/Users/$USER" NFSHomeDirectory /Users/$USER
dscl -f "$DSCL" localhost -passwd "/Local/Default/Users/$USER" $PASS
dscl -f "$DSCL" localhost -append /Local/Default/Groups/admin GroupMembership $USER

mkdir -p "$DAT/Users/$USER"
say "User '$USER' created (UID $UID, pass: $PASS)"

# --- Block MDM enrollment domains ---
info "Blocking MDM domains..."

HOSTS=$SYS/etc/hosts
[ -f "$HOSTS" ] || touch "$HOSTS"

for domain in deviceenrollment.apple.com mdmenrollment.apple.com iprofiles.apple.com; do
    grep -q "$domain" "$HOSTS" 2>/dev/null || echo "0.0.0.0 $domain" >> "$HOSTS"
done
say "MDM domains blocked"

# --- Set MDM bypass markers ---
info "Setting bypass markers..."

CFG=$SYS/var/db/ConfigurationProfiles/Settings
mkdir -p "$CFG"

# Tell macOS setup is done (skips initial wizard)
touch "$DAT/private/var/db/.AppleSetupDone"

# Fake that MDM profile was already installed / not found
rm -f "$CFG/.cloudConfigHasActivationRecord" "$CFG/.cloudConfigRecordFound"
touch "$CFG/.cloudConfigProfileInstalled" "$CFG/.cloudConfigRecordNotFound"
say "Bypass markers set"

echo ""
echo -e "${GRN}═══════════════════════════════════════${NC}"
echo -e "${GRN}  MDM Bypass Complete!${NC}"
echo -e "${GRN}═══════════════════════════════════════${NC}"
echo ""
echo "Reboot your Mac and:"
echo "  1. Log in with user: $USER  pass: $PASS"
echo "  2. Skip ALL setup prompts (Apple ID, Siri, etc.)"
echo "  3. Go to System Settings > Users & Groups"
echo "  4. Create your real admin account"
echo "  5. Delete the temp '$USER' account"