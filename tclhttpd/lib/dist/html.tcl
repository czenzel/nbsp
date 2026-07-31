#
# Minimal html package for bundled TclHttpd.
#

namespace eval ::html {}

proc ::html::extractParam {params key varName} {
    upvar 1 $varName value
    foreach {name val} $params {
        if {$name eq $key} {
            set value $val
            return 1
        }
    }
    return 0
}

proc ::html::tableFromList {rows} {
    set html "<table>\n"
    foreach row $rows {
        append html "<tr>"
        foreach cell $row {
            append html "<td>$cell</td>"
        }
        append html "</tr>\n"
    }
    append html "</table>\n"
    return $html
}

proc ::html::head {title} {
    return "<html><head><title>$title</title></head><body>"
}

proc ::html::footer {} {
    return "</body></html>"
}

proc ::html::bodyTag {{args {}}} {
    return "<body>"
}

proc ::html::cell {args} {
    if {[llength $args] == 1} {
        return "<td>[lindex $args 0]</td>"
    }
    if {[llength $args] == 2} {
        return "<td [lindex $args 0]>[lindex $args 1]</td>"
    }
    return "<td></td>"
}

proc ::html::quoteFormValue {value} {
    regsub -all {&} $value {\&amp;} value
    regsub -all {<} $value {\&lt;} value
    regsub -all {>} $value {\&gt;} value
    regsub -all {"} $value {\&quot;} value
    return $value
}

proc ::html::textInput {name args} {
    set value ""
    if {[llength $args] > 0} {
        set value [lindex $args end]
    }
    return "<input type=\"text\" name=\"$name\" value=\"[quoteFormValue $value]\">"
}

proc ::html::textarea {name params value} {
    return "<textarea name=\"$name\" $params>[quoteFormValue $value]</textarea>"
}

proc ::html::h1 {text} {
    return "<h1>$text</h1>"
}

proc ::html::foreach {var list body} {
    set result ""
    foreach $var $list {
        append result [uplevel 1 [list subst $body]]
    }
    return $result
}

package provide html 1.0
