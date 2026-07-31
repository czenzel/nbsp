#
# $Id$
#

HEADERS =	tclconf.h tclcreate.h
SOURCES	=	tclconf.c
OBJECTS	=	tclconf.o

INCDIRS =	-I/usr/include/tcl8.6

TARGET =	${OBJECTS}

INSTALL =	install
CC =		cc
CCWFLAGS =	-Wall -Wextra -Wformat-security -Werror
DEBUGFLAGS =	

CFLAGS +=	-c ${CCWFLAGS} ${DEBUGFLAGS} ${INCDIRS}

all: ${TARGET}

%.o: %.c ${HEADERS}
	${CC} ${CFLAGS} -o $*.o $<

install:

clean:
	rm -f *~ Makefile ${OBJECTS}
