#
# Copyright (c) 2005 Jose F. Nieves <nieves@ltp.upr.clu.edu>
#
# See LICENSE
#
# $Id$
#
include ../../../Makefile.inc

TCLLIBS =	filters.lib filters-err.lib filters-gribid.lib filters.init \
		pkgIndex.tcl \
		errx.tcl \
		hscheduler.tcl mscheduler.tcl periodic.tcl \
		syslog.tcl util.tcl
TCLLIBPATH =	${MYLIBEXECDIR}/lib/tcllib
TCLLIBPKGS =	cmdline.tcl fileutil.tcl tcllib-pkgIndex.tcl

SAMPLES =	filters.conf-sample \
		filters-gribid.def-sample \
		gempak.env-sample

TARGET =	${SAMPLES}

TCLSH =		/usr/bin/tclsh8.6
INSTALL =	install
PATH =		/bin:/sbin:/usr/bin:/usr/sbin
GPOSNAME =	linux64
NETPBMBINDIR =	/usr/bin
INNBINDIR =	/usr/lib/news/bin

all: ${TARGET}

filters.conf-sample: filters.conf.in
	sed -e /%GPOSNAME%/s##${GPOSNAME}# \
	-e /%NETPBMBINDIR%/s##${NETPBMBINDIR}# \
	-e /%INNBINDIR%/s##${INNBINDIR}# \
	-e /%PATH%/s##${PATH}# \
	filters.conf.in > filters.conf-sample

filters-gribid.def-sample: filters-gribid.def
	cp filters-gribid.def filters-gribid.def-sample	

gempak.env-sample: gempak.env
	cp gempak.env gempak.env-sample

install: ${TARGET}
	${INSTALL} -m 644  ${TCLLIBS} ${MYLIBEXECDIR}
	${INSTALL} -m 644 ${SAMPLES} ${MYCONFDIR}
	${INSTALL} -d ${TCLLIBPATH}
	${INSTALL} -m 644 cmdline.tcl fileutil.tcl ${TCLLIBPATH}
	${INSTALL} -m 644 tcllib-pkgIndex.tcl ${TCLLIBPATH}/pkgIndex.tcl

clean:
	rm -f *~ ${TARGET} Makefile
