#
# $Id$
#
include ../Makefile.inc

TCLSH =         /usr/bin/tclsh8.6
INSTALL =	install
RCINIT =	nbspd.sh-debian
RCCONF =	nbspd.sh.conf-debian
RCFPATH =	/etc/init.d/nbspd
SYSTEMDCONF =	nbsp.service-generic
CLEANUP =	nbspcleanup.tcl
HOURLYCONF =	hourly-cleanup.conf-linux
STARTCLEANCONF = start-cleanup.conf-generic
STARTSTOPRC = 	startstop.rc
POSTINSTALLSRC = ../build/debian/postinst
SERVICE_USER =	nbspd
SERVICE_GROUP =	nbspd
SERVICE_HOME =	/var/noaaport
SERVICE_RUNDIR =	/var/run/nbsp

SAMPLES =	hourly-cleanup.conf-sample start-cleanup.conf-sample \
		startstop.rc-sample
BINTOOLS =	nbspcleanup nbspversion nbsppanic nbspctl nbsppostinstall
LIBTOOLS =	startstop
LIBFILES =	nbspd-start.tcl nbspd-stop.tcl
DOCS =		nbspd.sh-sample
EXTRA_DOCS =	${RCCONF} ${SYSTEMDCONF}
TARGET = 	${SAMPLES} ${BINTOOLS} ${LIBTOOLS} ${DOCS}
SYSTEMDINIT =	nbspd-systemd.conf
SYSTEMDDIR =	/etc/systemd/system

all: ${TARGET}

nbspd.sh-sample: ${RCINIT}
	cp ${RCINIT} nbspd.sh-sample

hourly-cleanup.conf-sample: ${HOURLYCONF}
	cp ${HOURLYCONF} hourly-cleanup.conf-sample

nbspcleanup: ${CLEANUP}
	sed -e /%TCLSH%/s##${TCLSH}# ${CLEANUP} > nbspcleanup

nbspversion: nbspversion.tcl
	sed -e /%TCLSH%/s##${TCLSH}# nbspversion.tcl > nbspversion

nbsppanic: nbsppanic.tcl
	sed -e /%TCLSH%/s##${TCLSH}# \
	-e /%RCFPATH%/s##${RCFPATH}# \
	nbsppanic.tcl > nbsppanic

nbspctl: nbspctl.tcl
	sed -e /%TCLSH%/s##${TCLSH}# \
	-e /%RCFPATH%/s##${RCFPATH}# \
	nbspctl.tcl > nbspctl

nbsppostinstall: ${POSTINSTALLSRC}
	if [ `grep '#!/bin/sh' ${POSTINSTALLSRC}` ]; then \
	cat ${POSTINSTALLSRC} > nbsppostinstall; \
	else \
	echo '#!/bin/sh' > nbsppostinstall; \
	cat ${POSTINSTALLSRC} >> nbsppostinstall; \
	fi

startstop: startstop.tcl
	sed -e /%TCLSH%/s##${TCLSH}# startstop.tcl > startstop

start-cleanup.conf-sample: ${STARTCLEANCONF}
	cp ${STARTCLEANCONF} start-cleanup.conf-sample

startstop.rc-sample: ${STARTSTOPRC}
	cp ${STARTSTOPRC} startstop.rc-sample

install:
	if ! getent group ${SERVICE_GROUP} >/dev/null 2>&1; then \
		if command -v groupadd >/dev/null 2>&1; then \
			groupadd --system ${SERVICE_GROUP}; \
		elif command -v pw >/dev/null 2>&1; then \
			pw groupadd ${SERVICE_GROUP}; \
		else \
			echo "Cannot create ${SERVICE_GROUP}: no groupadd/pw available" >&2; \
			exit 1; \
		fi; \
	fi
	if ! id -u ${SERVICE_USER} >/dev/null 2>&1; then \
		if command -v useradd >/dev/null 2>&1; then \
			useradd --system --no-create-home --home-dir ${SERVICE_HOME} \
				--shell /usr/sbin/nologin --gid ${SERVICE_GROUP} \
				${SERVICE_USER}; \
		elif command -v pw >/dev/null 2>&1; then \
			pw useradd ${SERVICE_USER} -g ${SERVICE_GROUP} \
				-d ${SERVICE_HOME} -s /usr/sbin/nologin -M; \
		else \
			echo "Cannot create ${SERVICE_USER}: no useradd/pw available" >&2; \
			exit 1; \
		fi; \
	fi
	if [ -e "${MYCONFDIR}" ] && [ ! -d "${MYCONFDIR}" ]; then \
		rm -f "${MYCONFDIR}"; \
	fi
	${INSTALL} -d ${MYCONFDIR}
	${INSTALL} -m 0644 ${SAMPLES} ${MYCONFDIR}
	${INSTALL} -m 0644 ${SYSTEMDINIT} ${MYCONFDIR}
	${INSTALL} -d -o ${SERVICE_USER} -g ${SERVICE_GROUP} \
		${SERVICE_HOME} ${SERVICE_HOME}/nbsp \
		${SERVICE_HOME}/nbsp/spool ${SERVICE_HOME}/nbsp/db \
		${SERVICE_HOME}/nbsp/stats ${SERVICE_HOME}/nbsp/dev \
		${SERVICE_HOME}/www ${SERVICE_HOME}/www/auth \
		${SERVICE_RUNDIR}
	chown -R ${SERVICE_USER}:${SERVICE_GROUP} ${SERVICE_HOME}/nbsp
	chown -R ${SERVICE_USER}:${SERVICE_GROUP} ${SERVICE_HOME}/www
	chown -R ${SERVICE_USER}:${SERVICE_GROUP} ${SERVICE_RUNDIR}
	if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then \
		${INSTALL} -d ${SYSTEMDDIR}; \
		${INSTALL} -m 0644 ${SYSTEMDCONF} ${SYSTEMDDIR}/nbspd.service; \
	fi
	${INSTALL} -m 0644 ${DOCS} ${EXTRA_DOCS} ${MYDOCDIR}
	${INSTALL} -m 0755 ${BINTOOLS} ${BINDIR}
	${INSTALL} -m 0755 ${LIBTOOLS} ${MYLIBEXECDIR}
	${INSTALL} -m 0644 ${LIBFILES} ${MYLIBEXECDIR}

clean:
	rm -f *~ Makefile ${TARGET}
