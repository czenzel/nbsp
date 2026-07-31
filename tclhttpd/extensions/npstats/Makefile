#
# $Id$
#
include ../../../Makefile.inc
include ../../Makefile.inc

SAMPLES = npstats.conf-sample
DEFAULTS = npstats.conf-defaults
MAIN = npstats.tcl

INSTALL = install

TARGET = ${SAMPLES}

all: ${TARGET}

npstats.conf-sample: npstats.conf
	cp npstats.conf npstats.conf-sample

install:
	${INSTALL} -m 0644 ${MAIN} ${MYEXTLIBDIR}
	${INSTALL} -m 0644 ${SAMPLES} ${MYCONFDIR}
	${INSTALL} -m 0644 ${DEFAULTS} ${MYCONFDIR}

clean:
	rm -f *~ ${TARGET} Makefile
