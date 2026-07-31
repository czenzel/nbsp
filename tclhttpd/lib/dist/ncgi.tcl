#
# Minimal ncgi package for bundled TclHttpd.
#

namespace eval ::ncgi {
    variable query ""
    variable url ""
    variable type ""
    variable varlist {}
    variable value
}

proc ::ncgi::reset {{q ""} {contentType ""}} {
    variable query
    variable type
    variable varlist
    variable value
    set query $q
    set type $contentType
    set varlist {}
    catch {unset value}
    array set value {}
    return
}

proc ::ncgi::parse {} {
    variable query
    variable varlist
    variable value
    foreach pair [split $query &] {
        if {$pair eq ""} {
            continue
        }
        if {[regexp {^([^=]+)=(.*)$} $pair -> name rawvalue]} {
            set name [decode $name]
            set rawvalue [decode $rawvalue]
        } else {
            set name [decode $pair]
            set rawvalue ""
        }
        if {[info exists value($name)]} {
            lappend value($name) $rawvalue
        } else {
            set value($name) [list $rawvalue]
            lappend varlist $name
        }
    }
    return $varlist
}

proc ::ncgi::urlStub {url} {
    variable url
    set url $url
    return $url
}

proc ::ncgi::query {} {
    variable query
    return $query
}

proc ::ncgi::decode {str} {
    regsub -all {\+} $str { } str
    regsub -all {%([0-9a-fA-F][0-9a-fA-F])} $str {[format %c 0x\1]} str
    return [subst $str]
}

proc ::ncgi::encode {str} {
    set out ""
    foreach ch [split $str ""] {
        scan $ch %c code
        if {($code >= 48 && $code <= 57) || ($code >= 65 && $code <= 90) || \
            ($code >= 97 && $code <= 122)} {
            append out $ch
        } elseif {$ch eq " "} {
            append out +
        } else {
            append out %[format %.2X $code]
        }
    }
    return $out
}

proc ::ncgi::value {name} {
    variable value
    if {[info exists value($name)]} {
        return [lindex $value($name) 0]
    }
    return ""
}

proc ::ncgi::valueList {name} {
    variable value
    if {[info exists value($name)]} {
        return $value($name)
    }
    return {}
}

proc ::ncgi::empty {name} {
    return [expr {[string length [value $name]] == 0}]
}

proc ::ncgi::nvlist {} {
    variable varlist
    set result {}
    foreach name $varlist {
        foreach v [valueList $name] {
            lappend result $name $v
        }
    }
    return $result
}

proc ::ncgi::header {{title ""}} {
    if {$title eq ""} {
        puts stdout "Content-Type: text/html\n"
    } else {
        puts stdout "Content-Type: text/html\n\n<html><head><title>$title</title></head><body>"
    }
}

proc ::ncgi::redirect {url} {
    puts stdout "Content-Type: text/html"
    puts stdout "Location: $url"
    puts stdout ""
    puts stdout "Please go to $url"
}

proc ::ncgi::parseMimeValue {value} {
    set parts [split $value ";"]
    set type [string trim [lindex $parts 0]]
    set opts {}
    foreach part [lrange $parts 1 end] {
        if {[regexp {^\s*([^=]+)=(.*)\s*$} $part -> name val]} {
            set name [string trim $name]
            set val [string trim $val]
            regsub -all {^"|"$} $val {} val
            lappend opts $name $val
        }
    }
    return [list $type $opts]
}

package provide ncgi 1.0
