#
# Minimal Tcllib-compatible counter package for bundled TclHttpd.
#

namespace eval ::counter {
    variable totals
    variable resetDates
    variable modes
    variable starts
}

proc ::counter::_arrayName {kind tag} {
    return "::counter::${kind}_${tag}"
}

proc ::counter::_ensureTag {tag} {
    variable totals
    variable resetDates
    variable modes
    if {![info exists totals($tag)]} {
        set totals($tag) 0
        set resetDates($tag) ""
        set modes($tag) simple
        upvar #0 [::counter::_arrayName hist $tag] hist
        upvar #0 [::counter::_arrayName histHour $tag] histHour
        upvar #0 [::counter::_arrayName histDay $tag] histDay
        array set hist {}
        array set histHour {}
        array set histDay {}
    }
}

proc ::counter::_incrArrayEntry {varName key delta} {
    upvar #0 $varName arr
    if {![info exists arr($key)]} {
        set arr($key) 0
    }
    set arr($key) [expr {$arr($key) + $delta}]
}

proc ::counter::init {tag args} {
    variable modes
    variable totals
    variable resetDates
    _ensureTag $tag

    set modes($tag) simple
    set i 0
    set argc [llength $args]
    while {$i < $argc} {
        set opt [lindex $args $i]
        incr i
        if {$i >= $argc} {
            break
        }
        set val [lindex $args $i]
        incr i
        switch -- $opt {
            -timehist {
                set modes($tag) timehist
            }
            -hist -
            -histlog -
            -group {
                set modes($tag) hist
            }
            default {
                continue
            }
        }
    }

    return
}

proc ::counter::exists {tag} {
    variable totals
    return [info exists totals($tag)]
}

proc ::counter::count {tag {delta 1} {instance ""}} {
    variable totals
    variable modes
    _ensureTag $tag
    set totals($tag) [expr {$totals($tag) + $delta}]

    if {$instance ne ""} {
        _incrArrayEntry [::counter::_arrayName hist $tag] $instance $delta
    }

    if {$modes($tag) eq "timehist"} {
        set now [clock seconds]
        set minute [clock format $now -format {%Y-%m-%d %H:%M}]
        set hour [clock format $now -format {%Y-%m-%d %H}]
        set day [clock format $now -format {%Y-%m-%d}]
        _incrArrayEntry [::counter::_arrayName hist $tag] $minute $delta
        _incrArrayEntry [::counter::_arrayName histHour $tag] $hour $delta
        _incrArrayEntry [::counter::_arrayName histDay $tag] $day $delta
    }

    return $totals($tag)
}

proc ::counter::reset {tag args} {
    variable totals
    variable resetDates
    _ensureTag $tag
    set totals($tag) 0
    set resetDates($tag) [clock seconds]
    foreach kind {hist histHour histDay} {
        upvar #0 [::counter::_arrayName $kind $tag] arr
        catch {array unset arr}
        array set arr {}
    }
    return
}

proc ::counter::start {tag instance} {
    variable starts
    _ensureTag $tag
    set starts($tag,$instance) [clock milliseconds]
    return
}

proc ::counter::_recordDuration {tag elapsed} {
    _ensureTag $tag
    set bucket [format %.3f [expr {double($elapsed)}]]
    _incrArrayEntry [::counter::_arrayName hist $tag] $bucket 1
}

proc ::counter::stop {tag instance} {
    variable starts
    variable totals
    if {![info exists starts($tag,$instance)]} {
        return
    }
    set elapsed [expr {([clock milliseconds] - $starts($tag,$instance)) / 1000.0}]
    unset starts($tag,$instance)
    _ensureTag $tag
    set totals($tag) [expr {$totals($tag) + $elapsed}]
    _recordDuration $tag $elapsed
    return $elapsed
}

proc ::counter::get {tag option args} {
    variable totals
    variable resetDates
    _ensureTag $tag

    switch -- $option {
        -total {
            return $totals($tag)
        }
        -totalVar {
            return [::counter::_arrayName totals $tag]
        }
        -resetDate {
            return $resetDates($tag)
        }
        -histVar {
            return [::counter::_arrayName hist $tag]
        }
        -histHourVar {
            return [::counter::_arrayName histHour $tag]
        }
        -histDayVar {
            return [::counter::_arrayName histDay $tag]
        }
        -hist {
            if {[llength $args] != 1} {
                error "wrong # args: should be \"counter::get tag -hist key\""
            }
            set key [lindex $args 0]
            upvar #0 [::counter::_arrayName hist $tag] hist
            if {[info exists hist($key)]} {
                return $hist($key)
            }
            return 0
        }
        -allTagNames {
            return [lsort -dictionary [array names totals]]
        }
        default {
            error "unknown counter option \"$option\""
        }
    }
}

proc ::counter::_histRows {varName {sort number}} {
    upvar #0 $varName hist
    set rows [list]
    foreach key [array names hist] {
        lappend rows [list $key $hist($key)]
    }
    if {$sort eq "name"} {
        return [lsort -dictionary -index 0 $rows]
    }
    return [lsort -command {apply {{a b} {
        expr {[lindex $a 0] <=> [lindex $b 0]}
    }}} $rows]
}

proc ::counter::histHtmlDisplayRow {tag args} {
    array set opt {
        -title ""
        -unit ""
        -width 1
        -skip 1
        -min ""
        -max ""
        -images ""
        -text 0
    }
    array set opt $args
    if {$opt(-title) eq ""} {
        set opt(-title) $tag
    }

    switch -- $opt(-unit) {
        minutes { set histVar [get $tag -histVar] }
        hours   { set histVar [get $tag -histHourVar] }
        days    { set histVar [get $tag -histDayVar] }
        default { set histVar [get $tag -histVar] }
    }

    set rows [_histRows $histVar]
    set html "<tr><td colspan=2><b>$opt(-title)</b></td></tr>\n"
    foreach row $rows {
        lassign $row label value
        if {$opt(-text)} {
            append html "<tr><td>$label</td><td>$value</td></tr>\n"
        } else {
            append html "<tr><td>$label</td><td>$value</td></tr>\n"
        }
    }
    return $html
}

proc ::counter::histHtmlDisplay {tag args} {
    return [histHtmlDisplayRow $tag {*}$args]
}

package provide counter 2.0
