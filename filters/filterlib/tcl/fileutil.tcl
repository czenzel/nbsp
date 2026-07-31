#
# Local compatibility subset of tcllib's fileutil package.
#

namespace eval ::fileutil {
    namespace export cat appendToFile writeFile findByPattern stripPath
}

proc ::fileutil::_parseOpenOptions {args} {
    set opts [dict create -encoding utf-8 -translation auto]
    set i 0
    set n [llength $args]
    while {$i < $n} {
        set arg [lindex $args $i]
        if {$arg eq "--"} {
            incr i
            break
        }
        if {[string index $arg 0] ne "-"} {
            break
        }
        if {$i + 1 >= $n} {
            error "missing value for option \"$arg\""
        }
        dict set opts $arg [lindex $args [incr i]]
        incr i
    }
    return [list $opts [lrange $args $i end]]
}

proc ::fileutil::_openConfigured {path mode opts} {
    set ch [open $path $mode]
    catch {
        fconfigure $ch \
            -encoding [dict get $opts -encoding] \
            -translation [dict get $opts -translation]
    }
    return $ch
}

proc ::fileutil::cat {args} {
    lassign [_parseOpenOptions {*}$args] opts files
    set data ""
    foreach file $files {
        set ch [_openConfigured $file r $opts]
        try {
            append data [read $ch]
        } finally {
            close $ch
        }
    }
    return $data
}

proc ::fileutil::_ensureParentDir {path} {
    set dir [file dirname $path]
    if {$dir ne "" && $dir ne "."} {
        file mkdir $dir
    }
}

proc ::fileutil::writeFile {args} {
    if {[llength $args] < 2} {
        error "wrong # args: should be \"::fileutil::writeFile ?options? file data\""
    }
    lassign [_parseOpenOptions {*}$args] opts rest
    if {[llength $rest] != 2} {
        error "wrong # args: should be \"::fileutil::writeFile ?options? file data\""
    }
    lassign $rest path data
    _ensureParentDir $path
    set ch [_openConfigured $path w $opts]
    try {
        puts -nonewline $ch $data
    } finally {
        close $ch
    }
    return
}

proc ::fileutil::appendToFile {args} {
    if {[llength $args] < 2} {
        error "wrong # args: should be \"::fileutil::appendToFile ?options? file data\""
    }
    lassign [_parseOpenOptions {*}$args] opts rest
    if {[llength $rest] != 2} {
        error "wrong # args: should be \"::fileutil::appendToFile ?options? file data\""
    }
    lassign $rest path data
    _ensureParentDir $path
    set ch [_openConfigured $path a $opts]
    try {
        puts -nonewline $ch $data
    } finally {
        close $ch
    }
    return
}

proc ::fileutil::stripPath {base path} {
    set base [file normalize $base]
    set path [file normalize $path]
    set baseParts [file split $base]
    set pathParts [file split $path]
    set n [llength $baseParts]
    if {$n == 0 || [llength $pathParts] < $n} {
        return $path
    }
    if {[lrange $pathParts 0 [expr {$n - 1}]] ne $baseParts} {
        return $path
    }
    set rel [lrange $pathParts $n end]
    if {[llength $rel] == 0} {
        return .
    }
    return [file join {*}$rel]
}

proc ::fileutil::_matchName {name patterns style} {
    foreach pattern $patterns {
        if {$style eq "regexp"} {
            if {[regexp -- $pattern $name]} {
                return 1
            }
        } elseif {[string match $pattern $name]} {
            return 1
        }
    }
    return 0
}

proc ::fileutil::_findByPatternWalk {basedir patterns style resultsVar visitedVar} {
    upvar 1 $resultsVar results $visitedVar visited
    if {[catch {set dir [file normalize $basedir]}]} {
        return
    }
    if {[info exists visited($dir)]} {
        return
    }
    set visited($dir) 1
    foreach entry [glob -nocomplain -directory $basedir *] {
        set name [file tail $entry]
        if {[_matchName $name $patterns $style]} {
            lappend results $entry
        }
        if {[file isdirectory $entry]} {
            _findByPatternWalk $entry $patterns $style results visited
        }
    }
}

proc ::fileutil::findByPattern {basedir args} {
    set style glob
    if {[llength $args] > 0} {
        set first [lindex $args 0]
        if {$first eq "-regexp"} {
            set style regexp
            set args [lrange $args 1 end]
        } elseif {$first eq "-glob"} {
            set args [lrange $args 1 end]
        }
        if {[llength $args] > 0 && [lindex $args 0] eq "--"} {
            set args [lrange $args 1 end]
        }
    }
    if {[llength $args] == 0} {
        error "wrong # args: should be \"::fileutil::findByPattern basedir ?-regexp|-glob? ?--? patterns\""
    }
    set results [list]
    array set visited [list]
    _findByPatternWalk $basedir $args $style results visited
    return $results
}

package provide fileutil 1.0
