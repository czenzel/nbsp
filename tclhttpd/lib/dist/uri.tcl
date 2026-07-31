#
# Minimal uri package for bundled TclHttpd.
#

namespace eval ::uri {}

proc ::uri::resolve {base rel} {
    if {[regexp {^[A-Za-z][A-Za-z0-9+.-]*:} $rel]} {
        return $rel
    }
    if {[string match /* $rel]} {
        return $rel
    }
    if {[string match */* $base]} {
        set prefix [file dirname $base]
        if {$prefix eq "."} {
            set prefix ""
        }
        return [file join $prefix $rel]
    }
    return [file join $base $rel]
}

package provide uri 1.0
