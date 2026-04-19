#
# $Id$
#
. ../configure.inc

NBSPDDEFAULTS=nbspd.conf-freebsd
SYSCTLDEFAULTS=sysctl.conf-freebsd
SYSCTLCONFLOCAL=sysctl.conf.local
UDPRECVSIZEDEFAULTS=udprecvsize.conf-freebsd
NBSPCONFIGURE_UPDATEDB=nbspconfigure-updatedb.tcl-freebsd

case $os in
    FeeBSD) 
    	;;
    NetBSD)
	NBSPDDEFAULTS=nbspd.conf-netbsd
	SYSCTLDEFAULTS=sysctl.conf-netbsd
	SYSCTLCONFLOCAL=sysctl.conf.noaaport
	UDPRECVSIZEDEFAULTS=udprecvsize.conf-netbsd
	NBSPCONFIGURE_UPDATEDB=nbspconfigure-updatedb.tcl-netbsd
 	;;	
    Linux)
	NBSPDDEFAULTS=nbspd.conf-linux
	SYSCTLDEFAULTS=sysctl.conf-linux
	SYSCTLCONFLOCAL=sysctl.d/local-noaaport.conf
	UDPRECVSIZEDEFAULTS=udprecvsize.conf-linux
	NBSPCONFIGURE_UPDATEDB=nbspconfigure-updatedb.tcl-linux
    	;;
    Darwin)
	NBSPDDEFAULTS=nbspd.conf-macosx
	;;
esac
