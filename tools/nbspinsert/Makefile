#
# Copyright (c) 2005 Jose F. Nieves <nieves@ltp.uprrp.edu>
#
# See LICENSE
#
# $Id$
#
include ../../Makefile.inc

TARGET =	nbspinsert
SOURCES =	nbspinsert.c fifo.c io.c nutil.c
HEADERS =	fifo.h io.h nutil.h
OBJECTS =	nbspinsert.o fifo.o io.o nutil.o
AUXSOURCES =	err.c util.c
AUXHEADERS =	err.h util.h config.h
AUXOBJECTS =	err.o util.o
ALLOBJECTS =	${OBJECTS} ${AUXOBJECTS}

#INCDIRS =       @INCDIRS@
#LIBDIRS =       @LIBDIRS@
#LIBS =          @LIBS@
INSTALL =       install
CC =            cc
CCWFLAGS =      -Wall -Wextra -Wformat-security -Werror

#CFLAGS +=       ${DEBUGFLAGS} -c ${CCWFLAGS} ${INCDIRS}
CFLAGS +=       ${DEBUGFLAGS} -c ${CCWFLAGS}
DEBUGFLAGS =    -g
#DEBUGFLAGS =   -DNDEBUG

all: ${TARGET}

%.o: %.c ${HEADERS}
	${CC} ${CFLAGS} $<

${TARGET}: ${ALLOBJECTS}
	${CC} -o ${TARGET} ${ALLOBJECTS}

install: all
	${INSTALL} -m 755 ${TARGET} ${BINDIR}

clean:
	rm -f *~ ${TARGET} ${OBJECTS} Makefile
	rm -f ${AUXSOURCES} ${AUXHEADERS} ${AUXOBJECTS}
