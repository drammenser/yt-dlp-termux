#!/data/data/com.termux/files/usr/bin/bash

# yt-dlp + curl_cffi impersonation
# Native Termux / Android ARM64
# Version: 1.1.0
# Install or update: bash build-ytdlp-termux.sh
# Test:             bash build-ytdlp-termux.sh test

set -Eeuo pipefail

VERSION="1.1.0"
APP="$HOME/.local/opt/yt-dlp-termux"
VENV="$APP/venv"
BIN="${PREFIX:-}/bin"

log()  { printf '\n\033[1;32m[+] %s\033[0m\n' "$*"; }
fail() { printf '\n\033[1;31m[ERROR] %s\033[0m\n' "$*" >&2; exit 1; }

check_platform() {
    [ -n "${PREFIX:-}" ] || fail "Run this inside Termux."
    [ "$(uname -m)" = "aarch64" ] || fail "ARM64/aarch64 required."

    case "$PREFIX" in
        /data/data/com.termux/files/usr|/data/user/0/com.termux/files/usr)
            ;;
        *)
            fail "Unexpected Termux PREFIX: $PREFIX"
            ;;
    esac
}

check_node() {
    command -v node >/dev/null 2>&1 || return 1
    node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 22 ? 0 : 1)'
}

install_packages() {
    log "Updating Termux packages"

    pkg update -y
    pkg upgrade -y

    log "Installing build dependencies"

    pkg install -y \
        python \
        clang \
        make \
        pkg-config \
        rust \
        libffi \
        openssl \
        ffmpeg \
        binutils

    if ! check_node; then
        log "Installing Node.js for yt-dlp JavaScript challenges"
        pkg install -y nodejs
    fi

    check_node || fail "Node.js 22 or newer is required."
}

create_environment() {
    log "Creating application directory"

    mkdir -p "$APP"

    # Termux upgrades can change the Python minor version, leaving the
    # venv's old site-packages unusable even if its Python symlink still works.
    local system_minor venv_minor
    system_minor="$("$PREFIX/bin/python" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
    venv_minor=""
    if [ -f "$VENV/pyvenv.cfg" ]; then
        venv_minor="$(awk '$1 == "version" && $2 == "=" {split($3, v, "."); print v[1] "." v[2]; exit}' "$VENV/pyvenv.cfg")"
    fi

    if [ ! -d "$VENV" ]; then
        "$PREFIX/bin/python" -m venv "$VENV"
    elif [ "$system_minor" != "$venv_minor" ] || \
         ! "$VENV/bin/python" -m pip --version >/dev/null 2>&1; then
        log "Recreating the application venv for Python $system_minor"
        "$PREFIX/bin/python" -m venv --clear "$VENV"
    fi

    log "Updating Python build tools"

    "$VENV/bin/python" -m pip install --upgrade pip setuptools wheel
}

install_python_packages() {
    # Older installer versions could leave a curl_cffi pre-release behind.
    if "$VENV/bin/python" -m pip show curl_cffi 2>/dev/null |
        grep -Eq '^Version: .*(a|b|rc)[0-9]+$'; then
        "$VENV/bin/python" -m pip uninstall -y curl_cffi
    fi

    log "Installing yt-dlp and curl_cffi"

    "$VENV/bin/python" -m pip install --upgrade \
        "yt-dlp[default,curl-cffi]"
}

create_launcher() {
    log "Creating yt-dlp launcher"

    cat > "$BIN/yt-dlp" <<EOF
#!/data/data/com.termux/files/usr/bin/sh
exec "$VENV/bin/python" -m yt_dlp --js-runtimes node "\$@"
EOF

    chmod 755 "$BIN/yt-dlp"

    cat > "$BIN/yt-dlp-termux-test" <<EOF
#!/data/data/com.termux/files/usr/bin/sh
exec "$PREFIX/bin/bash" "$APP/build-ytdlp-termux.sh" test "\$@"
EOF

    chmod 755 "$BIN/yt-dlp-termux-test"

    cat > "$BIN/yt-dlp-termux-update" <<EOF
#!/data/data/com.termux/files/usr/bin/sh
exec "$PREFIX/bin/bash" "$APP/build-ytdlp-termux.sh" update
EOF

    chmod 755 "$BIN/yt-dlp-termux-update"

    SOURCE_SCRIPT="$(readlink -f "$0")"
    TARGET_SCRIPT="$APP/build-ytdlp-termux.sh"

    if [ "$SOURCE_SCRIPT" != "$TARGET_SCRIPT" ]; then
        cp "$SOURCE_SCRIPT" "$TARGET_SCRIPT"
    fi

    chmod 755 "$TARGET_SCRIPT"
}

create_tests() {
    cat > "$APP/test.py" <<'PYTHON'
import sys
import json
import platform
import importlib.metadata

print("=" * 55)
print("YT-DLP TERMUX IMPERSONATION TEST")
print("=" * 55)

print("Architecture:", platform.machine())
print("Python:", sys.version.split()[0])
print("yt-dlp:", importlib.metadata.version("yt-dlp"))
print("curl-cffi:", importlib.metadata.version("curl-cffi"))

try:
    from curl_cffi import requests
except Exception as e:
    print("[FAIL] curl_cffi import:", repr(e))
    sys.exit(1)

print("\n[OK] curl_cffi imported successfully")

# Test actual browser TLS impersonation.
url = "https://tls.peet.ws/api/all"

for profile in ("chrome", "safari"):
    print(f"\nTesting {profile} impersonation...")

    try:
        response = requests.get(
            url,
            impersonate=profile,
            timeout=25
        )

        response.raise_for_status()
        data = response.json()

        tls = data.get("tls", {})

        print("[OK] HTTP status:", response.status_code)
        print("[OK] Profile:", profile)
        print("[OK] TLS JA3:", tls.get("ja3_hash", "reported by server"))
        print("[OK] TLS version:", tls.get("tls_version", "not reported"))

    except Exception as e:
        print("[FAIL]", profile, repr(e))
        sys.exit(1)

print("\n[OK] Both browser impersonation tests passed.")
PYTHON
}

run_tests() {
    log "Checking Node.js runtime"
    check_node || fail "Node.js 22 or newer is required."
    node --version

    log "Checking Python dependencies"

    "$VENV/bin/python" -m pip check

    log "Checking curl_cffi and browser impersonation"

    "$VENV/bin/python" "$APP/test.py"

    log "Checking yt-dlp impersonation integration"

    "$VENV/bin/python" -c 'import yt_dlp.networking._curlcffi; print("[OK] yt-dlp curl_cffi backend imported")'
    "$BIN/yt-dlp" --version
    "$BIN/yt-dlp" --list-impersonate-targets

    log "All installation checks passed"
}

main() {
    case "${1:-install}" in
        --version|-V)
            printf '%s\n' "$VERSION"
            return
            ;;
    esac

    check_platform

    case "${1:-install}" in
        install|update)
            install_packages
            create_environment
            install_python_packages
            create_tests
            create_launcher
            run_tests
            ;;
        test)
            [ -x "$VENV/bin/python" ] || fail "Install first."
            [ -f "$APP/test.py" ] || fail "Install first."
            run_tests
            ;;
        *)
            echo "Usage: $0 [install|update|test|--version]"
            exit 1
            ;;
    esac

    echo
    echo "=========================================="
    echo " yt-dlp Termux v$VERSION checks completed"
    echo "=========================================="
    echo
    echo "Commands:"
    echo "  yt-dlp"
    echo "  yt-dlp-termux-test"
    echo "  yt-dlp-termux-update"
}

main "$@"
