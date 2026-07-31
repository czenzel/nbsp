#
# Minimal MD5 package wrapper for this bundled TclHttpd tree.
#

namespace eval ::md5 {}

proc ::md5::md5 {args} {
    set hex 0
    set start 0
    set argc [llength $args]
    while {$start < $argc} {
        set arg [lindex $args $start]
        if {$arg eq "--"} {
            incr start
            break
        }
        if {$arg eq "--hex" || $arg eq "-hex"} {
            set hex 1
            incr start
            continue
        }
        break
    }

    set data [join [lrange $args $start end] ""]
    set digest ""
    if {![catch {exec md5sum << $data} out]} {
        set digest [lindex [string trim $out] 0]
    } elseif {![catch {exec openssl dgst -md5 -binary << $data} raw]} {
        binary scan $raw H* digest
    } else {
        error "unable to compute md5 digest"
    }

    if {$hex} {
        return $digest
    }
    return [binary format H* $digest]
}

package provide md5 1.0
