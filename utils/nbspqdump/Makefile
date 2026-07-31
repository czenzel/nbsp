#
# Copyright (c) 2005 Jose F. Nieves <nieves@ltp.upr.clu.edu>
#
# See LICENSE
#
# $Id$
#
include ../../Makefile.inc

TARGET =	nbspqdc
SOURCE =	nbspqdc.c
OBJECTS =	nbspqdc.o
NBSPOBJECTS =	../../src/packfpu.o ../../src/util.o
ALLOBJECTS =	${OBJECTS} ${NBSPOBJECTS}
TCLTARGET =     nbspqdump nbspqstat

CFLAGS +=	-c -Wall

TCLSH =         /usr/bin/tclsh8.6
DB_BINDIR =	
DB_DUMP_BIN =	db5.3_dump
DB_STAT_BIN =	db5.3_stat
INSTALL =       install

all: ${TARGET} ${TCLTARGET}

.c.o:
	${CC} ${CFLAGS} $<

nbspqdump: nbspqdump.tcl
	sed -e /%TCLSH%/s##${TCLSH}# \
	-e /%DB_DUMP_BIN%/s##${DB_DUMP_BIN}# \
	-e /%DB_STAT_BIN%/s##${DB_STAT_BIN}# \
	-e /%DB_BINDIR%/s##${DB_BINDIR}# nbspqdump.tcl > nbspqdump

nbspqstat: nbspqstat.tcl
	sed -e /%TCLSH%/s##${TCLSH}# \
	-e /%DB_DUMP_BIN%/s##${DB_DUMP_BIN}# \
	-e /%DB_STAT_BIN%/s##${DB_STAT_BIN}# \
	-e /%DB_BINDIR%/s##${DB_BINDIR}# nbspqstat.tcl > nbspqstat

${TARGET}: ${OBJECTS}
	${CC} -o ${TARGET} ${ALLOBJECTS}

install: all
	${INSTALL} -m 755 ${TARGET} ${TCLTARGET} ${BINDIR}

clean:
	rm -f *~ ${TARGET} ${TCLTARGET} ${OBJECTS} Makefile
