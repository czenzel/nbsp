#
# $Id$
#
include ../../../Makefile.inc
include ../../Makefile.inc

SAMPLES =	inbsp.conf-sample
TCLFILE =	inbsp.tcl

INSTALL =       install

TARGET = ${SAMPLES}

all: ${TARGET}

inbsp.conf-sample: inbsp.conf
	cp inbsp.conf inbsp.conf-sample

install:
	${INSTALL} -m 0644 ${TCLFILE} ${MYEXTLIBDIR}
	${INSTALL} -m 0644 ${SAMPLES} ${MYCONFDIR}

clean:
	rm -f *~ ${TARGET} Makefile
