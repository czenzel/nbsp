#
# $Id$
#
include Makefile.inc
include VERSION

DIRS = conf src utils scripts doc filters tools \
	tclhttpd \
	tclgempak \
	tclgrads \
	tclldm \
	tclmetar \
	tclssh \
	tclupperair

all: 
	for dir in ${DIRS}; do \
	(cd $$dir; ${MAKE}) \
	done

install:
	for dir in ${BINDIR} ${SBINDIR} ${CONFDIR} ${SHAREDIR} ${DOCDIR} \
		${MANDIR} ${LIBEXECDIR} ${MYCONFDIR} ${MYDOCDIR} \
		${MYLIBEXECDIR} ${MYSHAREDIR}; do \
		if [ -e "$$dir" ] && [ ! -d "$$dir" ]; then \
			rm -f "$$dir"; \
		fi; \
		install -d "$$dir"; \
	done
	for dir in ${DIRS}; do \
	(cd $$dir; ${MAKE} install) \
	done
	if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1; then \
		systemctl daemon-reload; \
		systemctl enable nbspd.service; \
		systemctl restart nbspd.service; \
	fi

clean:
	./configure.sh
	for dir in ${DIRS}; do \
	(cd $$dir; ${MAKE} clean) \
	done
	rm -f *~ Makefile Makefile.inc
