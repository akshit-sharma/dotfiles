#!/usr/bin/env bash
set -e

PREFIX="${HOME}/.local"
BIN_DIR="${PREFIX}/bin"
APP_DIR="${PREFIX}/share/applications"
LIB_DIR="${PREFIX}/lib/call-audio-manager"

show_help() {
    echo "Call Audio Manager Installation Script"
    echo "Usage: ./install.sh [--uninstall]"
    echo ""
    echo "Options:"
    echo "  --uninstall    Remove installed local files"
    echo "  --help         Show this help message"
}

uninstall() {
    echo "Uninstalling Call Audio Manager..."
    rm -f "${BIN_DIR}/call-audio-manager"
    rm -f "${APP_DIR}/call-audio-manager.desktop"
    rm -rf "${LIB_DIR}"
    echo "Uninstallation complete."
}

if [[ "$1" == "--uninstall" ]]; then
    uninstall
    exit 0
elif [[ "$1" == "--help" ]]; then
    show_help
    exit 0
fi

echo "Installing Call Audio Manager for user ${USER}..."

mkdir -p "${BIN_DIR}"
mkdir -p "${APP_DIR}"
mkdir -p "${LIB_DIR}"

# Copy python package
cp -r call_audio_manager "${LIB_DIR}/"

# Create executable wrapper
cat << 'EOF' > "${BIN_DIR}/call-audio-manager"
#!/usr/bin/env bash
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
LIB_PATH="${HOME}/.local/lib/call-audio-manager"
export PYTHONPATH="${LIB_PATH}:${PYTHONPATH}"
exec python3 "${LIB_PATH}/call_audio_manager/main.py" "$@"
EOF

chmod +x "${BIN_DIR}/call-audio-manager"

# Install .desktop file
cp packaging/call-audio-manager.desktop "${APP_DIR}/"

echo "Installation successful!"
echo "Binary installed to: ${BIN_DIR}/call-audio-manager"
echo "Desktop launcher installed to: ${APP_DIR}/call-audio-manager.desktop"
echo "Run 'call-audio-manager' or launch it from Application Launcher."
