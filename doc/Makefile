#
# $Id$
#
include ../Makefile.inc

INSTALL =       install

LIC =	../LICENSE
SRC =	nbspd.man
TARGET = nbspd.${MANEXT}.gz

all: ${TARGET}

${TARGET}: ${SRC}
	gzip -c ${SRC} > ${TARGET}

install: all
	${INSTALL} -m 0644 ${TARGET} ${MYMANDIR}
	${INSTALL} -m 0644 ${LIC} ${MYDOCDIR}

clean:
	rm -f *~ ${TARGET} Makefile
