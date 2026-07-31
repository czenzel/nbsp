#
# $Id$
#
include ../../Makefile.inc

INSTALL = install

SOURCES = ldm.tcl
INDEXFILE = pkgIndex.tcl
TARGET =
LIBFILES = ${SOURCES} ${INDEXFILE}

CLEANFILES = ${TARGET} Makefile

all: ${TARGET}

# ${TARGET}: ${SOURCES}
#	cat ${SOURCES} > ${TARGET}

install: all
	${INSTALL} -m 0644 ${LIBFILES} ${MYTCLLIBDIR}

clean:
	rm -f *~ ${CLEANFILES}
