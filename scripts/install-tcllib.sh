#!/bin/sh
set -eu

usage () {
    cat <<'EOF'
Usage: install-tcllib.sh [prefix]

Downloads Tcllib 2.0 and installs the Tcl package tree under
<prefix>/lib/tcllib.
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
    exit 0
fi

PREFIX=${1:-/usr/local/libexec/nbsp}
TCLLIB_VERSION=${TCLLIB_VERSION:-2.0}
TCLLIB_URL=${TCLLIB_URL:-https://sourceforge.net/projects/tcllib/files/tcllib/${TCLLIB_VERSION}/tcllib-${TCLLIB_VERSION}.tar.gz/download}

TMPROOT=${TMPDIR:-/tmp}
TARBALL="${TMPROOT%/}/tcllib-${TCLLIB_VERSION}.tar.gz"
STAGE=$(mktemp -d "${TMPROOT%/}/nbsp-tcllib.XXXXXX")

cleanup () {
    rm -rf "$STAGE"
}
trap cleanup EXIT HUP INT TERM

download () {
    if [ -s "$TARBALL" ]; then
        return 0
    fi

    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$TCLLIB_URL" -o "$TARBALL"
    elif command -v wget >/dev/null 2>&1; then
        wget -O "$TARBALL" "$TCLLIB_URL"
    elif command -v fetch >/dev/null 2>&1; then
        fetch -o "$TARBALL" "$TCLLIB_URL"
    else
        echo "install-tcllib.sh: need curl, wget, or fetch" >&2
        exit 1
    fi
}

install_tree () {
    mkdir -p "$PREFIX"
    tar -xzf "$TARBALL" -C "$STAGE"

    SRC=$(find "$STAGE" -mindepth 1 -maxdepth 1 -type d | head -n 1)
    if [ -z "${SRC:-}" ]; then
        echo "install-tcllib.sh: cannot locate extracted Tcllib source tree" >&2
        exit 1
    fi

    cd "$SRC"
    ./configure --prefix="$PREFIX"
    if ! make install-libraries; then
        make install-tcl
    fi

    INSTALLED_DIR=$(find "$PREFIX/lib" -maxdepth 1 -type d -name 'tcllib*' | sort | tail -n 1)
    if [ -n "${INSTALLED_DIR:-}" ]; then
        ln -sfn "$INSTALLED_DIR" "$PREFIX/lib/tcllib"
    fi
}

download
install_tree
