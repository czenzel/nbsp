#
# $Id$
#
. ../../../configure.inc

PNG_INCDIR=
PNG_LIBS="-lpng -lz"

# defaults (FreeBSD)
INCDIRS="-iquote . $LOCAL_INCDIR"
LIBDIRS=$LOCAL_LIBDIR

if pkg_config_exists libpng
then
    PNG_INCDIR=`pkg_config_cflags libpng`
    PNG_LIBS=`pkg_config_libs libpng`
elif pkg_config_exists libpng16
then
    PNG_INCDIR=`pkg_config_cflags libpng16`
    PNG_LIBS=`pkg_config_libs libpng16`
elif [ -d /usr/include/libpng16 ]
then
    PNG_INCDIR="-I /usr/include/libpng16"
fi

INCDIRS="$INCDIRS $PNG_INCDIR"
LIBS="$PNG_LIBS"

case $os in
    *BSD) 
        # use the defaults
	;;
    SunOS)
	INCDIRS="$INCDIRS -I /opt/sfw/include -I /usr/sfw/include"
	LIBDIRS="-L /opt/sfw/lib -L /usr/sfw/lib"
	;;
    Linux)       
	LIBDIRS=
	;;
    Darwin)
	# use the defaults
	;;
esac
