#
# $Id$
#

pkg_config_exists () {
    command -v pkg-config >/dev/null 2>&1 || return 1
    pkg-config --exists "$1" >/dev/null 2>&1
}

pkg_config_cflags () {
    command -v pkg-config >/dev/null 2>&1 || return 1
    pkg-config --cflags "$1" 2>/dev/null
}

pkg_config_libs () {
    command -v pkg-config >/dev/null 2>&1 || return 1
    pkg-config --libs "$1" 2>/dev/null
}

pkg_config_libname () {
    command -v pkg-config >/dev/null 2>&1 || return 1
    set -- `pkg-config --libs-only-l "$1" 2>/dev/null`
    [ $# -gt 0 ] || return 1
    printf '%s\n' "${1#-l}"
}

pick_binary () {
    for bin in "$@"
    do
        command -v "$bin" >/dev/null 2>&1 && {
            command -v "$bin"
            return 0
        }
    done
    return 1
}

# defaults (FreeBSD)
INCLUDE=".include"
Q='"'
PREFIX=usr/local

CC=cc
CCWFLAGS="-Wall -Wextra -Wformat-security -Werror"
INSTALL=install
SUFFIXRULES=".c.o:"

# exclude options to tar
EXCLUDE="--exclude "

TCL_INCDIR="-I /usr/local/include/tcl8.6"
TCL_LIB="tcl86"
TCLSH=/usr/local/bin/tclsh8.6

WISH=/usr/local/bin/wish8.6
EXPECT=/usr/local/bin/expect

DB_INCDIR="-I /usr/local/include/db5"
DB_LIB="db-5"
DB_BINDIR=/usr/local/bin/db5
DB_DUMP_BIN="db_dump"
DB_STAT_BIN="db_stat"

LOCAL_INCDIR="-I /usr/local/include"
LOCAL_LIBDIR="-L /usr/local/lib"

os=`uname`
[ $os = Linux ] && flavor=unknown
if [ -f /etc/fedora-release ]
then
    flavor=fedoracore
elif [ -f /etc/SuSE-release ] 
then
   flavor=opensuse
elif [ -f /etc/redhat-release ] 
then
   flavor=redhat
elif [ -f /etc/debian_version ] 
then
   flavor=debian
   debian="0"
   ubuntu="0"
   if [ -f /etc/os-release ]
   then
	. /etc/os-release
	[ $ID = "debian" -o $ID = "raspbian" ] && debian=$VERSION_ID
        [ $ID = "ubuntu" ] && ubuntu=$VERSION_ID
   fi
fi

case $os in
    FreeBSD) 
        # use the defaults
	;;
    NetBSD)
	CCWFLAGS="-Wall -fno-strict-aliasing"
	# add the next ones to avoid spurious warnings about strncpy, etc
	CCWFLAGS="${CCWFLAGS} -Wno-stringop-overflow -Wno-stringop-truncation"
	#PREFIX=usr/pkg
        TCL_INCDIR="-I /usr/pkg/include"
        TCL_LIB="tcl86"
        TCLSH=/usr/pkg/bin/tclsh
	WISH=/usr/pkg/bin/wish
        DB_INCDIR="-I /usr/pkg/include/db5"
        DB_LIB="db5"
	DB_BINDIR=
	DB_DUMP_BIN="db5_dump"
	DB_STAT_BIN="db5_stat"

	LOCAL_INCDIR="-I /usr/pkg/include"
        LOCAL_LIBDIR="-L /usr/pkg/lib -Wl,-R/usr/pkg/lib"
        ;;
    OpenBSD) 
        # use the defaults
	;;
    Linux)
	INCLUDE=include
	Q=
	SUFFIXRULES="%.o: %.c"
	EXCLUDE="--exclude "

	TCL_INCDIR=
	TCL_LIB="tcl8.6"
	TCLSH=`pick_binary tclsh8.6 tclsh`
	WISH=`pick_binary wish8.6 wish`
	EXPECT=`pick_binary expect`
	#
	DB_INCDIR=
	DB_LIB="db-5.3"
	DB_BINDIR=
	DB_DUMP_BIN="db5.3_dump"
	DB_STAT_BIN="db5.3_stat"

	LOCAL_INCDIR=
	LOCAL_LIBDIR=

	if pkg_config_exists tcl
	then
	   TCL_INCDIR=`pkg_config_cflags tcl`
	   TCL_LIB=`pkg_config_libname tcl`
	elif pkg_config_exists tcl8.6
	then
	   TCL_INCDIR=`pkg_config_cflags tcl8.6`
	   TCL_LIB=`pkg_config_libname tcl8.6`
	elif [ -d /usr/include/tcl8.6 ]
	then
	   TCL_INCDIR="-I /usr/include/tcl8.6"
	fi

	if pkg_config_exists db-5.3
	then
	   DB_INCDIR=`pkg_config_cflags db-5.3`
	   DB_LIB=`pkg_config_libname db-5.3`
	elif pkg_config_exists db5.3
	then
	   DB_INCDIR=`pkg_config_cflags db5.3`
	   DB_LIB=`pkg_config_libname db5.3`
	elif pkg_config_exists db
	then
	   DB_INCDIR=`pkg_config_cflags db`
	   DB_LIB=`pkg_config_libname db`
	elif [ -d /usr/include/db5.3 ]
	then
	   DB_INCDIR="-I /usr/include/db5.3"
	fi

	if [ $flavor = redhat ]
	then
	   # alma linux 8
	   [ -z "$TCL_INCDIR" ] && TCL_INCDIR=
	   [ -z "$TCL_LIB" ] && TCL_LIB="tcl8.6"
	   TCLSH=`pick_binary tclsh8.6 tclsh`
	   [ -z "$DB_INCDIR" ] && DB_INCDIR=
	   [ -z "$DB_LIB" ] && DB_LIB="db-5.3"
	   DB_BINDIR=
	   DB_DUMP_BIN="db5.3_dump"
	   DB_STAT_BIN="db5.3_stat"
	elif [ $flavor = debian ]
	then
	   # debian and ubuntu families
	   if [ -z "$TCL_INCDIR" ] && [ -d /usr/include/tcl8.6 ]
	   then
		TCL_INCDIR="-I /usr/include/tcl8.6"
	   fi
    	fi
	;;
    Darwin)
	INCLUDE="include"
	Q=
	SUFFIXRULES="%.o: %.c"

	TCL_INCDIR=
	TCL_LIB="tcl8.4"
	TCLSH=/usr/bin/tclsh
	WISH=/sw/bin/wish
	EXPECT=/sw/bin/expect
	#
	DB_INCDIR="-I /usr/local/include/db46"
	DB_LIB="db-4.6"

	LOCAL_INCDIR="-I /usr/include -I /usr/local/include -I /sw/include"
	LOCAL_LIBDIR="-L/usr/lib -L/usr/local/lib -L/sw/lib"
     	;;
esac

configure_default () {

  makefile_out=Makefile
  [ $# -eq 1 ] && makefile_out=$1
  makefile_in=${makefile_out}.in

  sed \
      -e "/@include@/ s||$INCLUDE|" \
      -e "/@q@/ s||$Q|g" \
      -e "/@PREFIX@/ s||$PREFIX|" \
      -e "/@INSTALL@/ s||$INSTALL|" \
      -e "/@CC@/ s||$CC|" \
      -e "/@CCWFLAGS@/ s||$CCWFLAGS|" \
      -e "/@SUFFIXRULES@/ s||$SUFFIXRULES|" \
      -e "/@EXCLUDE@/ s||$EXCLUDE|" \
      -e "/@TCL_INCDIR@/ s||$TCL_INCDIR|" \
      -e "/@TCL_LIB@/ s||$TCL_LIB|" \
      -e "/@TCLSH@/ s||$TCLSH|" \
      -e "/@WISH@/ s||$WISH|" \
      -e "/@EXPECT@/ s||$EXPECT|" \
      -e "/@DB_INCDIR@/ s||$DB_INCDIR|" \
      -e "/@DB_LIB@/ s||$DB_LIB|" \
      -e "/@DB_BINDIR@/ s||$DB_BINDIR|" \
      -e "/@DB_DUMP_BIN@/ s||$DB_DUMP_BIN|" \
      -e "/@DB_STAT_BIN@/ s||$DB_STAT_BIN|" \
      -e "/@LOCAL_INCDIR@/ s||$LOCAL_INCDIR|" \
      -e "/@LOCAL_LIBDIR@/ s||$LOCAL_LIBDIR|" \
      $makefile_in > $makefile_out
}
