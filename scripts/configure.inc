#
# $Id$
#
. ../configure.inc

RCINIT=nbspd.sh-freebsd
RCFPATH=/usr/local/etc/rc.d/nbspd
RCCONF=
HOURLYCONF=hourly-cleanup.conf-freebsd
STARTCLEANCONF=start-cleanup.conf-freebsd
POSTINSTALLSRC=../build/freebsd/pkg-postinstall.in
CLEANUP=nbspcleanup.tcl
STARTSTOPRC=startstop.rc
SYSTEMDCONF=

case $os in
    FreeBSD) 
    	;;
    NetBSD) 
	RCINIT=nbspd.sh-netbsd
	HOURLYCONF=hourly-cleanup.conf-generic
	STARTCLEANCONF=start-cleanup.conf-generic
	POSTINSTALLSRC=../build/netbsd/pkg-postinstall
    	;;
    OpenBSD) 
	RCINIT=nbspd.sh-generic
	HOURLYCONF=hourly-cleanup.conf-generic
	STARTCLEANCONF=start-cleanup.conf-generic
    	;;
    SunOS)
	RCINIT=nbspd.sh-generic
	HOURLYCONF=hourly-cleanup.conf-generic
	STARTCLEANCONF=start-cleanup.conf-generic
    	;;
    Linux)
	RCINIT=nbspd.sh-${flavor}
	HOURLYCONF=hourly-cleanup.conf-linux
	STARTCLEANCONF=start-cleanup.conf-generic
	RCFPATH=/etc/init.d/nbspd
	SYSTEMDCONF=nbsp.service-generic

	[ $flavor = debian ] && RCCONF=nbspd.sh.conf-debian
	[ $flavor = debian ] && POSTINSTALLSRC=../build/debian/postinst
	[ $flavor = redhat ] && SYSTEMDCONF=nbsp.service-redhat
	[ $flavor = redhat ] && POSTINSTALLSRC=../build/rpm/rpm-postinstall
    	;;
    Darwin)
	RCINIT=nbspd.sh-macosx
	HOURLYCONF=hourly-cleanup.conf-generic
	;;
esac
