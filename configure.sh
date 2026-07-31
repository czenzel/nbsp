#!/bin/sh

os_release=/etc/os-release
ubuntu_id=

if [ -r "$os_release" ]
then
    . "$os_release"
    [ "${ID}" = "ubuntu" ] && ubuntu_id=${VERSION_ID}
fi

maybe_install_ubuntu_deps () {
    [ "${ID}" = "ubuntu" ] || return 0
    command -v apt-get >/dev/null 2>&1 || return 0

    deps="pkg-config tcl-dev libdb-dev libpng-dev libwrap0-dev libncurses-dev libbz2-dev libnetcdf-dev"
    missing=

    for pkg in $deps
    do
        dpkg -s "$pkg" >/dev/null 2>&1 || missing="$missing $pkg"
    done

    [ -z "$missing" ] && return 0

    if [ "$(id -u)" -eq 0 ]
    then
        apt-get update
        apt-get install -y $missing
    elif command -v sudo >/dev/null 2>&1
    then
        sudo apt-get update
        sudo apt-get install -y $missing
    else
        echo "Missing Ubuntu build packages:$missing" >&2
        echo "Install them as root, or install sudo so this script can do it automatically." >&2
        exit 1
    fi
}

maybe_install_ubuntu_deps

. ./configure.inc

config_dirs="conf src utils scripts doc filters tools \
    tclhttpd \
    tclgempak \
    tclgrads \
    tclldm \
    tclmetar \
    tclssh \
    tclupperair"

configure_default
configure_default Makefile.inc

savedir=`pwd`
for d in $config_dirs
do
    cd $d
    ./configure.sh
    cd $savedir
done
