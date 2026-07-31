#
# Copyright (c) 2005-2007 Jose F. Nieves <nieves@ltp.upr.clu.edu>
#
# See LICENSE
#
# $Id$
#
include ../../../Makefile.inc

TCLTARGET =	recover.tcl
TCLSOURCES =	recover.tcl.in
FILTERNAME =	recover
FILTERINIT =    recover.init
TOOLNAMES =	nbsprecover
SAMPLES =	recover.conf-sample

TARGET =	${TCLTARGET} ${SAMPLES} ${TOOLNAMES}

TCLSH =		/usr/bin/tclsh8.6
INSTALL =	install

all: ${TARGET}

${TCLTARGET}: ${TCLSOURCES}
	sed -e /%TCLSH%/s##${TCLSH}# ${TCLSOURCES} > ${TCLTARGET}

recover.conf-sample: recover.conf
	cp recover.conf recover.conf-sample

nbsprecover: nbsprecover.tcl
	sed -e /%TCLSH%/s##${TCLSH}# nbsprecover.tcl > nbsprecover

install: ${TARGET}
	${INSTALL} -m 755 ${TCLTARGET} ${MYLIBEXECDIR}/${FILTERNAME}
	${INSTALL} -m 755 ${TOOLNAMES} ${BINDIR}
	${INSTALL} -m 644 ${SAMPLES} ${MYCONFDIR}
	${INSTALL} -m 644 ${FILTERINIT} ${MYLIBEXECDIR}

clean:
	rm -f *~ ${TARGET} Makefile
