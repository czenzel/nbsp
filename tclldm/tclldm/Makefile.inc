#
# $Id$
#
PKGNAME = tclldm

# This is for manipulation by the packaging tools
PKGBUILDDIR =

#
# These directories are assumed to exist
#
PREFIX = usr

DESTDIR = ${PKGBUILDDIR}/${PREFIX}
LIBDIR = ${DESTDIR}/lib
SHAREDIR = ${DESTDIR}/share
DOCDIR = ${DESTDIR}/share/doc

# Where we will put the tcl lib (must be in auto_path)
TCLLIBDIR = ${DESTDIR}/lib

#
# These directories must be created
#
MYDOCDIR = ${DOCDIR}/${PKGNAME}
MYTCLLIBDIR = ${TCLLIBDIR}/${PKGNAME}
MYEXAMPLESDIR = ${DOCDIR}/${PKGNAME}/examples
