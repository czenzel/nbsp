#
# Copyright (c) 2006 Jose F. Nieves <nieves@ltp.upr.clu.edu>
#
# See LICENSE
#
# $Id$
#

OBJECTS = framep.o reader.o 
HEADERS = slavein.h framep.h

INCDIRS =	
CC =		cc
CCWFLAGS =	-Wall -Wextra -Wformat-security -Werror

CFLAGS +=	-c ${CCWFLAGS} ${DEBUGFLAGS}
DEBUGFLAGS =	-g -DDEBUG
#DEBUGFLAGS =	-DNDEBUG

all: ${OBJECTS}

.c.o: ${HEADERS}
	${CC} ${CFLAGS} $<

clean:
	rm -f *~ ${OBJECTS} Makefile

install:
