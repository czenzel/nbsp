#
# Local compatibility subset of tcllib's cmdline package.
#

namespace eval ::cmdline {
    namespace export getopt getoptions
}

proc ::cmdline::_specInfo {spec} {
    if {[llength $spec] == 1} {
        set spec [lindex $spec 0]
    }

    if {[regexp {^(.+)\.marg$} $spec -> name]} {
        return [list $name marg]
    }
    if {[regexp {^(.+)\.arg$} $spec -> name]} {
        return [list $name arg]
    }
    return [list $spec flag]
}

proc ::cmdline::_usageError {usage message} {
    if {$usage eq ""} {
        return -code error $message
    }
    return -code error "$message\n$usage"
}

proc ::cmdline::_buildSpecMap {optlist} {
    array set specmap [list]
    foreach spec $optlist {
        lassign [_specInfo $spec] name type
        set specmap($name) $type
    }
    return [array get specmap]
}

proc ::cmdline::getopt {argvName optlist optnameVar optvalVar} {
    upvar 1 $argvName argv $optnameVar optname $optvalVar optval

    array set specmap [_buildSpecMap $optlist]
    set argc [llength $argv]
    if {$argc == 0} {
        return 0
    }

    set token [lindex $argv 0]
    if {$token eq "--"} {
        set argv [lrange $argv 1 end]
        return 0
    }
    if {[string length $token] < 2 || [string index $token 0] ne "-"} {
        return 0
    }

    set argv [lrange $argv 1 end]
    set optname [string range $token 1 end]
    set optval 1

    if {![info exists specmap($optname)]} {
        return -1
    }

    set type $specmap($optname)
    if {$type eq "flag"} {
        return 1
    }

    if {$type eq "arg" || $type eq "marg"} {
        if {[string length $optname] > 0 && [llength $argv] > 0} {
            set optval [lindex $argv 0]
            set argv [lrange $argv 1 end]
            return 1
        }
        return -1
    }

    return -1
}

proc ::cmdline::getoptions {argvName optlist usage} {
    upvar 1 $argvName argv

    array set option [list]
    set multiple [list]

    foreach spec $optlist {
        if {[llength $spec] == 1} {
            set spec [list $spec]
        }
        lassign [_specInfo [lindex $spec 0]] name type
        set default ""
        if {[llength $spec] > 1} {
            set default [lindex $spec 1]
        }
        if {$type eq "flag"} {
            set option($name) 0
        } elseif {$type eq "marg"} {
            set option($name) [list]
            lappend multiple $name
        } else {
            set option($name) $default
        }
    }

    while {1} {
        set status [getopt argv $optlist optname optval]
        if {$status == 0} {
            break
        }
        if {$status < 0} {
            return [_usageError $usage "invalid option \"$optname\""]
        }
        if {[lsearch -exact $multiple $optname] >= 0} {
            lappend option($optname) $optval
        } else {
            set option($optname) $optval
        }
    }

    return [array get option]
}

package provide cmdline 1.0
