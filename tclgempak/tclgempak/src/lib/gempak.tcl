#
# $Id$
#
# Copyright (c) 2009 Jose F. Nieves <nieves@ltp.uprrp.edu>
#
# Permission to use, copy, modify, and distribute this software for any
# purpose with or without fee is hereby granted, provided that the above
# copyright notice and this permission notice appear in all copies.
#
# THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
# WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
# MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
# ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
# WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
# ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
# OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

package provide gempak 1.0;
package require cmdline;

namespace eval gempak {

    variable gempak;
    
    array set gempak {};

    set gempak(_supported_programs) \
    {^(gp(front|map)|sf(cntr|map|list)|gd(cntr|stream|wind|plot|plot2|map))$};
}

proc gempak::init {args} {
	
    variable gempak;

    set usage {::gempak::init [-k] [-l <logfile>] [-v] <program>};
    set optlist {{k} {l.arg "/dev/null"} {v}};
 
   array set option [::cmdline::getoptions args $optlist $usage];

    if {[llength $args] == 0} {
	return -code error $usage;
    }
    set program [lindex $args 0];

    if {[regexp $gempak(_supported_programs) $program] == 0} {
	return -code error "Only $gempak(_supported_programs) are supported.";
    }

    if {$option(v)} {
	set F [open "|$program" w];
    } else {
	set F [open "|$program > $option(l)" w];
    }
    fconfigure $F -translation binary -encoding binary -buffering none;

    set gempak(F) $F;

    set gempak(progname) $program;
    set gempak(option_k) $option(k);

    return 0;
}

proc gempak::end {} {

    variable gempak;

    set status [catch {
	puts $gempak(F) "exit";
	close $gempak(F);
    } errmsg];

    catch {exec gpend};
    if {$gempak(option_k) == 0} {
	catch {file delete last.nts gemglb.nts};
    }
    
    if {$status != 0} {
	return -code error $errmsg;
    }

    return 0;
}

proc gempak::define {var value} {

    variable gempak;

    set gempak(param,$var) $value;
}

proc gempak::run {} {

    variable gempak;

    # Build script
    foreach a [array names gempak param,*] {
	if {[regexp {\.} $a]} {
	    continue;
	}
	set k [lindex [split $a ","] 1];
	append script "[::gempak::_script_translate $k] = $gempak($a)" "\n";
    }
    append script "run\n";

    set status [catch {
	puts $gempak(F) $script;
    } errmsg];

    if {$status != 0} {
	catch ::gempak::end;
	return -code error $errmsg;
    }

    return 0;
}

proc gempak::get {param_name} {

    variable gempak;

    return $gempak(param,$param_name);
}

#
# User defined variables
#
proc gempak::set_var {var_name var_val} {
	
    variable gempak;

    set gempak(var,$var_name) $var_val;
}

proc gempak::get_var {var_name} {

    variable gempak;

    return $gempak(var,$var_name);
}
#
# $Id$
#
# colors utility functions (used, for example, with sfparm)
#
# colors = color;...
#
proc gempak::colors {args} {

    variable gempak;

    set gempak(param,colors) [join $args ";"];
}

proc gempak::get_colors {} {

    return [::gempak::get "colors"];
}

proc gempak::get_colors_list {} {

    return [split [::gempak::get_colors] ";"];
}

proc gempak::append_colors {color} {

    set current [::gempak::get_colors];
    if {$current eq ""} {
	set current $color;
    } else {
	append current ";" $color;
    }
    ::gempak::define "colors" $current;    
}
#
# $Id$
#
# Contours may be displayed as lines or as a color fill.
# If CTYPE is C, contour lines are drawn using input from CINT
# and LINE.  If CTYPE is F, filled contours are drawn using
# specifications from FINT and FLINE. Both contour lines and
# filled contours are drawn if CTYPE is F/C.
#
# For gdplo2
#    
# TYPE specifies the processing type for the GDPLOT2 GDPFUN parameter.
# The TYPE list does not need separators, however slashes could be
# used for clarity:
#
#                type 1 / type 2 / ... / type n
#

#
# ctype
#
proc gempak::ctype_fill {} {

    variable gempak;

    set gempak(param,ctype) "f";
}

proc gempak::ctype_contour {} {

    variable gempak;

    set gempak(param,ctype) "c";
}

proc gempak::ctype_fc {} {

    variable gempak;

    set gempak(param,ctype) "f/c";
}

#
# line
#
proc gempak::line_color {color} {

    variable gempak;

    set gempak(param,line.color) $color;
}

proc gempak::line_type {type} {

    variable gempak;

    set gempak(param,line.type) $type;
}

proc gempak::line_width {width} {

    variable gempak;

    set gempak(param,line.witdh) $width;
}

proc gempak::line_label {label} {

    variable gempak;

    set gempak(param,line.label) $label;
}

proc gempak::line_smth {smth} {

    variable gempak;

    set gempak(param,line.smth) $smth;
}

proc gempak::line_fltr {fltr} {

    variable gempak;

    set gempak(param,line.fltr) $fltr;
}

proc gempak::line_scfflg {scflg} {

    variable gempak;

    set gempak(param,line.scflg) $scflg;
}

proc gempak::set_line {} {

    variable gempak;

    # All
    set parts [list color type width label smth fltr scflg];
    ::gempak::_set_param "line" "/" $parts;
}

proc gempak::get_line {} {

    return [::gempak::get "line"];
}

proc gempak::get_line_list {} {

    return [split [::gempak::get_line] "/"];
}

proc gempak::append_cint {} {
#
# gdplot2 can have several of these
#
    set current [::gempak::get_line];
    ::gempak::set_line;
    if {$current ne ""} {
	append current "!" [::gempak::get_line];
	::gempak::define "line" $current;
    }
}

#
# contour interval
#
proc gempak::cint_interval {interval} {

    variable gempak;

    set gempak(param,cint.interval) $interval;
}

proc gempak::cint_min {min} {

    variable gempak;

    set gempak(param,cint.min) $min;
}

proc gempak::cint_max {max} {

    variable gempak;

    set gempak(param,cint.max) $max;
}

proc gempak::set_cint {} {

    variable gempak;

    # All
    set parts [list interval min max];
    ::gempak::_set_param "cint" "/" $parts;
}

proc gempak::get_cint {} {

    return [::gempak::get "cint"];
}

proc gempak::get_cint_list {} {

    return [split [::gempak::get_cint] "/"];
}

proc gempak::append_cint {} {
#
# gdplot2 can have several of these
#
    set current [::gempak::get_cint];
    ::gempak::set_cint;
    if {$current ne ""} {
	append current "!" [::gempak::get_cint];
	::gempak::define "cint" $current;
    }
}

#
# fint
#
proc gempak::fint_interval {interval} {

    variable gempak;

    set gempak(param,fint.interval) $interval;
}

proc gempak::fint_min {min} {

    variable gempak;

    set gempak(param,fint.min) $min;
}

proc gempak::fint_max {max} {

    variable gempak;

    set gempak(param,fint.max) $max;
}

proc gempak::set_fint {} {

    variable gempak;

    # All
    set parts [list interval min max];
    ::gempak::_set_param "fint" "/" $parts;
}

proc gempak::get_fint {} {

    return [::gempak::get "fint"];
}

proc gempak::get_fint_list {} {

    return [split [::gempak::get_fint] "/"];
}

proc gempak::append_fint {} {
#
# gdplot2 can have several of these
#
    set current [::gempak::get_fint];
    ::gempak::set_fint;
    if {$current ne ""} {
	append current "!" [::gempak::get_fint];
	::gempak::define "fint" $current;
    }
}

#
# fline
#
proc gempak::fline_color {color} {

    variable gempak;

    set gempak(param,fline.color) $color;
}

proc gempak::fline_type {type} {

    variable gempak;

    set gempak(param,fline.type) $type;
}

proc gempak::set_fline {} {

    variable gempak;

    # All
    set parts [list color type];
    ::gempak::_set_param "fline" "/" $parts;
}

proc gempak::get_fline {} {

    return [::gempak::get "fline"];
}

proc gempak::get_fline_list {} {

    return [split [::gempak::get_fline] "/"];
}

proc gempak::append_fline {} {
#
# gdplot2 can have several of these
#
    set current [::gempak::get_fline];
    ::gempak::set_fline;
    if {$current ne ""} {
	append current "!" [::gempak::get_fline];
	::gempak::define "fline" $current;
    }
}

#
# for gdplot2
#
proc gempak::gdpfun {name} {

    variable gempak;

    set gempak(param,gdpfun) $name;
}

proc gempak::append_gdpfun {name} {

    variable gempak;

    set current [::gempak::get "gdpfun"];
    ::gempak::gdpfun $name;
    if {$current ne ""} {
	append current "!" [::gempak::get "gdpfun"];
	::gempak::gdpfun $current;
    }
}

proc gempak::get_gdpfun {} {

    variable gempak;

    return $gempak(param,gdpfun);
}

proc gempak::get_gdpfun_list {} {

    return [split [::gempak::get_gdpfun] "!"];
}

#
# type
#
proc gempak::type {args} {
#
# For gdplot2, the type can have more flags than just f/c, and also there
# is one type parameter for each gdpfun variable, which requires introducing
# the "append" function below.
#
    variable gempak;

    set gempak(param,type) [join $args "/"];
}

proc gempak::append_type {args} {

    variable gempak;

    set current [::gempak::get "type"];
    ::gempak::type $args;
    if {$current ne ""} {
	append current "!" [::gempak::get "type"];
	::gempak::define "type" $current;
    }
}
#
# $Id$
#
# Device functions
#
proc gempak::device_device {device} {

    variable gempak;

    set gempak(param,device.device) $device;
}

proc gempak::device_name {name} {

    variable gempak;

    set gempak(param,device.name) $name;
}

proc gempak::device_size {xsize ysize} {

    ::gempak::_join_param_parts "device.size" ";" $xsize $ysize;
}

proc gempak::device_color {color} {

    variable gempak;

    set gempak(param,device.color) $color;
}

proc gempak::set_device {} {

    set parts [list device name size color];
    ::gempak::_set_param "device" "|" $parts;
}

proc gempak::get_device {} {

    return [::gempak::get "device"];
}

proc gempak::get_device_list {} {

    return [split [::gempak::get_device] "|"];
}
#
# $Id$
#
# ffa utility functions
#

proc gempak::ffa_end_time {end_time} {

    variable gempak;

    set gempak(param,ffa.end_time) $end_time;
}

proc gempak::ffa_color_ff {color} {

    variable gempak;

    set gempak(param,ffa.color_ff) $color;
}

proc gempak::ffa_color_fa {color} {

    variable gempak;

    set gempak(param,ffa.color_fa) $color;
}

proc gempak::ffa_time_flag {flag} {

    variable gempak;

    set gempak(param,ffa.time_flag) $flag;
}

proc gempak::ffa_label_flag {flag} {

    variable gempak;

    set gempak(param,ffa.label_flag) $flag;
}

proc gempak::ffa_immediate_cause_flag {flag} {

    variable gempak;

    set gempak(param,ffa.immediate_cause_flag) $flag;
}

proc gempak::ffa_outline_flag {flag} {

    variable gempak;

    set gempak(param,ffa.outline_flag) $flag;
}

proc gempak::ffa_outline_width_ff {linewidth} {

    variable gempak;

    set gempak(param,ffa.outline_width_ff) $linewidth;
}

proc gempak::ffa_outline_width_fa {linewidth} {

    variable gempak;

    set gempak(param,ffa.outline_width_fa) $linewidth;
}

proc gempak::set_ffa {} {

    variable gempak;

    # Join the colors
    set gempak(param,ffa.color) \
	[::gempak::_join_subparam "ffa" "color" ";" [list ff fa]];

    # Join the outline widths and the join it with the outline flag
    set gempak(param,ffa.outline_width) \
	[::gempak::_join_subparam "ffa" "outline_width" ";" [list ff fa]];

    set gempak(param,ffa.outline) \
	[::gempak::_join_subparam "ffa" "outline" "/" [list flag width]];

    # All
    set parts [list end_time color time_flag label_flag immediate_cause_flag \
		   outline];
    ::gempak::_set_param "ffa" "|" $parts;
}

proc gempak::get_ffa {} {

    return [::gempak::get "ffa"];
}

proc gempak::get_ffa_list {} {

    return [split [::gempak::get_ffa] "|"];
}
#
# $Id$
#
# garea utility functions
#

proc gempak::garea_lat1 {lat} {

    variable gempak;

    set gempak(param,garea.lat1) $lat;
}

proc gempak::garea_lon1 {lon} {

    variable gempak;

    set gempak(param,garea.lon1) $lon;
}

proc gempak::garea_lat2 {lat} {

    variable gempak;

    set gempak(param,garea.lat2) $lat;
}

proc gempak::garea_lon2 {lon} {

    variable gempak;

    set gempak(param,garea.lon2) $lon;
}

proc gempak::set_garea {} {

    set parts [list lat1 lon1 lat2 lon2];

    ::gempak::_set_param "garea" ";" $parts;
}

proc gempak::get_garea {} {

    return [::gempak::get "garea"];
}

proc gempak::get_garea_list {} {

    return [split [::gempak::get_garea] ";"];
}
#
# $Id$
#
# imcbar utility functions
#

proc gempak::imcbar_color {color} {

    variable gempak;

    set gempak(param,imcbar.color) $color;
}

proc gempak::imcbar_orientation {orientation} {

    variable gempak;

    set gempak(param,imcbar.orientation) $orientation;
}

proc gempak::imcbar_anchor {anchor} {

    variable gempak;

    set gempak(param,imcbar.anchor) $anchor;
}

proc gempak::imcbar_xy {x y} {

    ::gempak::_join_param_parts "imcbar.xy" ";" $x $y;
}

proc gempak::imcbar_lengthwidth {length width} {

    ::gempak::_join_param_parts "imcbar.lengthwidth" ";" $length $width;
}

proc gempak::imcbar_frequency {frequency} {

    variable gempak;

    set gempak(param,imcbar.frequency) $frequency;
}

proc gempak::set_imcbar {} {

    set parts [list color orientation anchor xy lengthwidth frequency];

    ::gempak::_set_param "imcbar" "/" $parts;
}

proc gempak::get_imcbar {} {

    return [::gempak::get "imcbar"];
}

proc gempak::get_imcbar_list {} {

    return [split [::gempak::get_imcbar] "/"];
}
#
# $Id$
#
# latlon utility functions
#

proc gempak::latlon_color {color} {

    variable gempak;

    set gempak(param,latlon.color) $color;
}

proc gempak::latlon_linetype {linetype} {

    variable gempak;

    set gempak(param,latlon.linetype) $linetype;
}

proc gempak::latlon_linewidth {linewidth} {

    variable gempak;

    set gempak(param,latlon.linewidth) $linewidth;
}

proc gempak::latlon_freq {xfreq yfreq} {

    ::gempak::_join_param_parts "latlon.freq" ";" $xfreq $yfreq;
}

proc gempak::latlon_incr {xincr yincr} {

    ::gempak::_join_param_parts "latlon.incr" ";" $xincr $yincr;
}

proc gempak::latlon_label {latlabel lonlabel} {

    ::gempak::_join_param_parts "latlon.label" ";" $latlabel $lonlabel;
}

proc gempak::latlon_format {format} {

    variable gempak;

    set gempak(param,latlon.format) $format;
}

proc gempak::set_latlon {} {

    set parts [list color linetype linewidth freq incr label format];

    ::gempak::_set_param "latlon" "/" $parts;
}

proc gempak::get_latlon {} {

    return [::gempak::get "latlon"];
}

proc gempak::get_latlon_list {} {

    return [split [::gempak::get_latlon] "/"];
}
#
# $Id$
#
# map utility functions
#

proc gempak::map_color {color} {

    variable gempak;

    set gempak(param,map.color) $color;
}

proc gempak::map_dash {dash} {

    variable gempak;

    set gempak(param,map.dash) $dash;
}

proc gempak::map_width {width} {

    variable gempak;

    set gempak(param,map.width) $width;
}

proc gempak::map_filterflag {filterflag} {

    variable gempak;

    set gempak(param,map.filterflag) $filterflag;
}

proc gempak::set_map {} {

    set parts [list color dash width filterflag];

    ::gempak::_set_param "map" "/" $parts;
}

proc gempak::get_map {} {

    return [::gempak::get "map"];
}

proc gempak::get_map_list {} {

    return [split [::gempak::get_map] "+"];
}


proc gempak::append_map {} {
#
# Called instead of ::gempak::set_map to append a map rather than resetting it.
# Save current value, reset and join the new value with the old.
#    
    set current [::gempak::get_map];
    ::gempak::set_map;
    if {$current ne ""} {
	append current "+" [::gempak::get_map];
	::gempak::define "map" $current;
    }
}
#
# $Id$
#
# title utility functions
#

proc gempak::title_color {color} {

    variable gempak;

    set gempak(param,title.color) $color;
}

proc gempak::title_location {location} {

    variable gempak;

    set gempak(param,title.location) $location;
}

proc gempak::title_string {string {shorttitle ""}} {

    ::gempak::_join_param_parts "title.string" "/" $string $shorttitle;
}

proc gempak::set_title {} {

    set parts [list color location string];

    ::gempak::_set_param "title" "/" $parts;
}

proc gempak::get_title {} {

    return [::gempak::get "title"];
}

proc gempak::get_title_list {} {

    return [split [::gempak::get_title] "/"];
}
#
# $Id$
#
# warn utility functions
#

proc gempak::warn_end_time {end_time} {

    variable gempak;

    set gempak(param,warn.end_time) $end_time;
}

proc gempak::warn_color_tstorm {color} {

    variable gempak;

    set gempak(param,warn.color_tstorm) $color;
}

proc gempak::warn_color_tornado {color} {

    variable gempak;

    set gempak(param,warn.color_tornado) $color;
}

proc gempak::warn_color_flash_flood {color} {

    variable gempak;

    set gempak(param,warn.color_flash_flood) $color;
}

proc gempak::warn_time_flag {flag} {

    variable gempak;

    set gempak(param,warn.time_flag $flag;
}

proc gempak::warn_label_flag {flag} {

    variable gempak;

    set gempak(param,warn.label_flag $flag;
}

proc gempak::warn_outline_flag {flag} {

    variable gempak;

    set gempak(param,warn.outline_flag) $flag;
}

proc gempak::warn_poly_flag {flag} {

    variable gempak;

    set gempak(param,warn.poly_flag) $flag;
}

proc gempak::set_warn {} {

    variable gempak;

    # Join the colors
    set gempak(param,warn.color) [::gempak::_join_subparam "warn" "color" ";" \
				      [list tstorm tornado flash_flood]];

    # All
    set parts [list \
		   end_time color time_flag label_flag outline_flag poly_flag];
    ::gempak::_set_param "warn" "|" $parts;
}

proc gempak::get_warn {} {

    return [::gempak::get "warn"];
}

proc gempak::get_warn_list {} {

    return [split [::gempak::get_warn] "|"];
}
#
# $Id$
#
# wcn utility functions
#

proc gempak::wcn_end_time {end_time} {

    variable gempak;

    set gempak(param,wcn.end_time) $end_time;
}

proc gempak::wcn_outline_color_thunderstorm {color} {

    variable gempak;

    set gempak(param,wcn.outline_color_thunderstorm) $color;
}

proc gempak::wcn_outline_color_tornado {color} {

    variable gempak;

    set gempak(param,wcn.outline_color_tornado) $color;
}

proc gempak::wcn_time_flag {flag} {

    variable gempak;

    set gempak(param,wcn.time_flag $flag;
}

proc gempak::wcn_label_flag {flag} {

    variable gempak;

    set gempak(param,wcn.label_flag $flag;
}

proc gempak::wcn_watch_number {watch_number} {

    variable gempak;

    set gempak(param,wcn.watch_number $watch_number;
}

proc gempak::wcn_color_code_flag {flag} {

    variable gempak;

    set gempak(param,wcn.color_code_flag $flag;
}

proc gempak::wcn_marker_flag {flag} {

    variable gempak;

    set gempak(param,wcn.marker_flag) $flag;
}

proc gempak::wcn_outline_flag {flag} {

    variable gempak;

    set gempak(param,wcn.outline_flag) $flag;
}

proc gempak::wcn_fill_flag {flag} {

    variable gempak;

    set gempak(param,wcn.fill_flag) $flag;
}

proc gempak::wcn_fill_color_thunderstorm {color} {

    variable gempak;

    set gempak(param,wcn.fill_color_thunderstorm) $color;
}

proc gempak::wcn_fill_color_tornado {color} {

    variable gempak;

    set gempak(param,wcn.fill_color_tornado) $color;
}

proc gempak::wcn_union_flag {flag} {

    variable gempak;

    set gempak(param,wcn.union_flag) $flag;
}

proc gempak::set_wcn {} {

    variable gempak;

    # Join the outline colors
    set gempak(param,wcn.outline_color) [::gempak::_join_subparam \
        "wcn" "outline_color" ";" [list thunderstorm tornado]];

    # Join the fill colors amd join it with the fill flag
    set gempak(param,wcn.fill_color) [::gempak::_join_subparam \
        "wcn" "fill_color" ";" [list thunderstorm tornado]];

    set gempak(param,wcn.fill) [::gempak::_join_subparam \
        "wcn" "fill" "/" [list flag color]];

    # All
    set parts [list end_time outline_color time_flag label_flag \
		   watch_number color_code_flag marker_flag outline_flag \
		   fill union_flag];
    ::gempak::_set_param "wcn" "|" $parts;
}

proc gempak::get_wcn {} {

    return [::gempak::get "wcn"];
}

proc gempak::get_wcn_list {} {

    return [split [::gempak::get_wcn] "|"];
}
#
# $Id$
#
# wou utility functions
#

proc gempak::wou_end_time {end_time} {

    variable gempak;

    set gempak(param,wou.end_time) $end_time;
}

proc gempak::wou_outline_color_thunderstorm {color} {

    variable gempak;

    set gempak(param,wou.outline_color_thunderstorm) $color;
}

proc gempak::wou_outline_color_tornado {color} {

    variable gempak;

    set gempak(param,wou.outline_color_tornado) $color;
}

proc gempak::wou_time_flag {flag} {

    variable gempak;

    set gempak(param,wou.time_flag $flag;
}

proc gempak::wou_label_flag {flag} {

    variable gempak;

    set gempak(param,wou.label_flag $flag;
}

proc gempak::wou_watch_number {watch_number} {

    variable gempak;

    set gempak(param,wou.watch_number $watch_number;
}

proc gempak::wou_color_code_flag {flag} {

    variable gempak;

    set gempak(param,wou.color_code_flag $flag;
}

proc gempak::wou_marker_flag {flag} {

    variable gempak;

    set gempak(param,wou.marker_flag) $flag;
}

proc gempak::wou_outline_flag {flag} {

    variable gempak;

    set gempak(param,wou.outline_flag) $flag;
}

proc gempak::wou_fill_flag {flag} {

    variable gempak;

    set gempak(param,wou.fill_flag) $flag;
}

proc gempak::wou_fill_color_thunderstorm {color} {

    variable gempak;

    set gempak(param,wou.fill_color_thunderstorm) $color;
}

proc gempak::wou_fill_color_tornado {color} {

    variable gempak;

    set gempak(param,wou.fill_color_tornado) $color;
}

proc gempak::wou_union_flag {flag} {

    variable gempak;

    set gempak(param,wou.union_flag) $flag;
}

proc gempak::set_wou {} {

    variable gempak;

    # Join the outline colors
    set gempak(param,wou.outline_color) [::gempak::_join_subparam \
        "wou" "outline_color" ";" [list thunderstorm tornado]];

    # Join the fill colors amd join it with the fill flag
    set gempak(param,wou.fill_color) [::gempak::_join_subparam \
        "wou" "fill_color" ";" [list thunderstorm tornado]];

    set gempak(param,wou.fill) [::gempak::_join_subparam \
        "wou" "fill" "/" [list flag color]];

    # All
    set parts [list end_time outline_color time_flag label_flag \
		   watch_number color_code_flag marker_flag outline_flag \
		   fill union_flag];
    ::gempak::_set_param "wou" "|" $parts;
}

proc gempak::get_wou {} {

    return [::gempak::get "wou"];
}

proc gempak::get_wou_list {} {

    return [split [::gempak::get_wou] "|"];
}
#
# $Id$
#
# watch utility functions
#
proc gempak::watch_end_time {end_time} {

    variable gempak;

    set gempak(param,watch.end_time) $end_time;
}

proc gempak::watch_color_thunderstorm {thunderstorm_color} {

    variable gempak;

    set gempak(param,watch.color_thunderstorm) $thunderstorm_color;
}

proc gempak::watch_color_tornado {tornado_color} {

    variable gempak;

    set gempak(param,watch.color_tornado) $tornado_color;
}

proc gempak::watch_color_status {status_color} {

    variable gempak;

    set gempak(param,watch.color_status) $status_color;
}

proc gempak::watch_time_flag_watch_box {flag} {

    variable gempak;

    set gempak(param,watch.time_flag_watch_box) $flag;
}

proc gempak::watch_time_flag_status_line {flag} {

    variable gempak;

    set gempak(param,watch.time_flag_status_line) $flag;
}

proc gempak::watch_number_flag_watch_box {flag} {

    variable gempak;

    set gempak(param,watch.number_flag_watch_box) $flag;
}

proc gempak::watch_number_flag_status_line {flag} {

    variable gempak;

    set gempak(param,watch.number_flag_status_line) $flag;
}

proc gempak::watch_color_code_flag {flag} {

    variable gempak;

    set gempak(param,watch.color_code_flag) $flag;
}

proc gempak::watch_most_recent_status_line_flag {flag} {

    variable gempak;

    set gempak(param,watch.most_recent_status_line_flag) $flag;
}

proc gempak::set_watch {} {

    variable gempak;

    # Join the colors
    set gempak(param,watch.color) [::gempak::_join_subparam \
       "watch" "color" ";" [list thunderstorm tornado status]];
				       
    # Join the time flags
    set gempak(param,watch.time_flag) [::gempak::_join_subparam \
	"watch" "time_flag" ";" [list watch_box status_line]];

    # Join the number flags
    set gempak(param,watch.number_flag) [::gempak::_join_subparam \
	 "watch" number_flag" ";" [list watch_box status_line]];

    # All
    set parts [list end_time color time_flag number_flag color_code_flag \
		   most_recent_status_line_flag];
    ::gempak::_set_param "watch" "|" $parts;
}

proc gempak::get_watch {} {

    return [::gempak::get "watch"];
}

proc gempak::get_watch_list {} {

    return [split [::gempak::get_watch] "|"];
}
#
# $Id$
#
# wcp utility functions
#

proc gempak::wcp_end_time {end_time} {

    variable gempak;

    set gempak(param,wcp.end_time) $end_time;
}

proc gempak::wcp_color_thunderstorm {thunderstorm_color} {

    variable gempak;

    set gempak(param,wcp.color_thunderstorm) $thunderstorm_color;
}

proc gempak::wcp_color_tornado {tornado_color} {

    variable gempak;

    set gempak(param,wcp.color_tornado) $tornado_color;
}

proc gempak::wcp_time_flag {flag} {

    variable gempak;

    set gempak(param,wcp.time_flag) $flag;
}

proc gempak::wcp_watch_number_flag {flag} {

    variable gempak;

    set gempak(param,wcp.watch_number_flag) $flag;
}

proc gempak::wcp_color_code_flag {flag} {

    variable gempak;

    set gempak(param,wcp.color_code_flag) $flag;
}

proc gempak::set_wcp {} {

    variable gempak;

    # Join the colors
    set gempak(param,wcp.color) [::gempak::_join_subparam \
        "wcp" "color" ";" [list thunderstorm tornado]];

    # All
    set parts [list \
        end_time color time_flag watch_number_flag color_code_flag];
    ::gempak::_set_param "wcp" "|" $parts;
}

proc gempak::get_wcp {} {

    return [::gempak::get "wcp"];
}

proc gempak::get_wcp_list {} {

    return [split [::gempak::get_wcp] "|"];
}
#
# $Id$
#
# wstm utility functions
#

proc gempak::wstm_end_time {end_time} {

    variable gempak;

    set gempak(param,wstm.end_time) $end_time;
}

proc gempak::wstm_color_warn {warn_color} {

    variable gempak;

    set gempak(param,wstm.color_warn) $warn_color;
}

proc gempak::wstm_color_watch {watch_color} {

    variable gempak;

    set gempak(param,wstm.color_watch) $watch_color;
}

proc gempak::wstm_color_advisory {advisory_color} {

    variable gempak;

    set gempak(param,wstm.color_advisory) $advisory_color;
}

proc gempak::wstm_time_flag {time_flag} {

    variable gempak;

    set gempak(param,wstm.time_flag) $time_flag;
}

proc gempak::wstm_label_flag {label_flag} {

    variable gempak;

    set gempak(param,wstm.label_flag $label_flag;
}

proc gempak::wstm_outline_flag {outline_flag} {

    variable gempak;

    set gempak(param,wstm.outline_flag) $outline_flag;
}

proc gempak::wstm_outline_width_warn {warn_linewidth} {

    variable gempak;

    set gempak(param,wstm.outline_width_warn) $warn_linewidth;
}

proc gempak::wstm_outline_width_watch {watch_linewidth} {

    variable gempak;

    set gempak(param,wstm.outline_width_watch) $watch_linewidth;
}

proc gempak::wstm_outline_width_advisory {advisory_linewidth} {

    variable gempak;

    set gempak(param,wstm.outline_width_advisory) $advisory_linewidth;
}

proc gempak::set_wstm {} {

    variable gempak;

    # Join the colors
    set gempak(param,wstm.color) [::gempak::_join_subparam \
        "wstm" "color" ";" [list warn watch advisory]];

    # Join the linewidth and then join with the outline
    set gempak(param,wstm.outline_width) [::gempak::_join_subparam \
        "wstm" "outline_width" ";" [list warn watch advisory]];

    set gempak(param,wstm.outline) [::gempak::_join_subparam \
        "wstm" "outline" "/" [list flag width]];

    # All
    set parts [list end_time color time_flag label_flag outline];
    ::gempak::_set_param "wstm" "|" $parts;
}

proc gempak::get_wstm {} {

    return [::gempak::get "wstm"];
}

proc gempak::get_wstm_list {} {

    return [split [::gempak::get_wstm] "|"];
}
#
# $Id$
#
# svrl utility functions
#

proc gempak::svrl_end_time {end_time} {

    variable gempak;

    set gempak(param,svrl.end_time) $end_time;
}

proc gempak::svrl_color_thunderstorm {thunderstorm_color} {

    variable gempak;

    set gempak(param,svrl.color_thunderstorm) $thunderstorm_color;
}

proc gempak::svrl_color_tornado {tornado_color} {

    variable gempak;

    set gempak(param,svrl.color_tornado) $tornado_color;
}

proc gempak::svrl_time_flag {flag} {

    variable gempak;

    set gempak(param,svrl.time_flag) $flag;
}

proc gempak::svrl_label_flag {flag} {

    variable gempak;

    set gempak(param,svrl.label_flag) $flag;
}

proc gempak::svrl_outline_flag {flag} {

    variable gempak;

    set gempak(param,svrl.outline_flag) $flag;
}

proc gempak::svrl_color_code_flag {flag} {

    variable gempak;

    set gempak(param,svrl.color_code_flag_flag) $flag;
}

proc gempak::set_svrl {} {

    variable gempak;

    # Join the colors
    set gempak(param,svrl.color) [::gempak::_join_subparam "svrl" "color" ";" \
				      [list thunderstorm tornado]];

    # All
    set parts [list end_time color time_flag label_flag outline_flag \
		   color_code_flag];
    ::gempak::_set_param "svrl" "|" $parts;
}

proc gempak::get_svrl {} {

    return [::gempak::get "svrl"];
}

proc gempak::get_svrl_list {} {

    return [split [::gempak::get_svrl] "|"];
}
#
# $Id$
#
# REFVEC specifies the size and location on the screen of the
# reference arrow using the following format:
#
# Magnitude; x; y; text size/font/width/HW; string

proc gempak::refvec_magnitude {magnitude} {

    variable gempak;

    set gempak(param,refvec.magnitude) $magnitude;
}

proc gempak::refvec_xy {x y} {

    variable gempak;

    set gempak(param,refvec.x) $x;
    set gempak(param,refvec.y) $y;
}

proc gempak::refvec_text_size {size} {

    variable gempak;

    set gempak(param,refvec.text_size) $size;
}

proc gempak::refvec_text_font {font} {

    variable gempak;

    set gempak(param,refvec.text_font) $width;
}

proc gempak::refvec_text_width {width} {

    variable gempak;

    set gempak(param,refvec.text_width) $width;
}

proc gempak::refvec_text_hwflag {flag} {

    variable gempak;

    set gempak(param,refvec.text_hwflag) $flag;
}

proc gempak::refvec_string {string} {

    variable gempak;

    set gempak(param,refvec.string) $string;
}

proc gempak::set_refvec {} {

    variable gempak;

    # The text parts
    set gempak(param,refvec.text) [::gempak::_join_subparam \
        "refvec" "text" "/" [list size font width hwflag]];

    # All
    set parts [list magnitude x y text string];
    ::gempak::_set_param "refvec" ";" $parts;
}

proc gempak::get_refvec {} {

    return [::gempak::get "refvec"];
}

proc gempak::get_refvec_list {} {

    return [split [::gempak::get_refvec] ";"];
}
#
# $Id$
#
# stnplt utility functions
#

proc gempak::stnplt_text_color {color} {

    variable gempak;

    set gempak(param,stnplt.text_color) $color;
}

proc gempak::stnplt_text_size {size} {

    variable gempak;

    set gempak(param,stnplt.text_size) $size;
}

proc gempak::stnplt_text_font {font} {

    variable gempak;

    set gempak(param,stnplt.text_font) $font;
}

proc gempak::stnplt_text_width {width} {

    variable gempak;

    set gempak(param,stnplt.text_width) $width;
}

proc gempak::stnplt_text_border {border} {

    variable gempak;

    set gempak(param,stnplt.text_border) $border;
}

proc gempak::stnplt_text_rotation {rotation} {

    variable gempak;

    set gempak(param,stnplt.text_rotation) $rotation;
}

proc gempak::stnplt_text_justification {justification} {

    variable gempak;

    set gempak(param,stnplt.text_justification) $justification;
}

proc gempak::stnplt_text_hwflag {hwflag} {

    variable gempak;

    set gempak(param,stnplt.text_hwflag) $hwflag;
}

proc gempak::stnplt_marker_color {color} {

    variable gempak;

    set gempak(param,stnplt.marker_color) $color;
}

proc gempak::stnplt_marker_type {type} {

    variable gempak;

    set gempak(param,stnplt.marker_type) $type;
}

proc gempak::stnplt_marker_size {size} {

    variable gempak;

    set gempak(param,stnplt.marker_size) $size;
}

proc gempak::stnplt_marker_width {width} {

    variable gempak;

    set gempak(param,stnplt.marker_width) $width;
}

proc gempak::stnplt_marker_hwflag {hwflag} {

    variable gempak;

    set gempak(param,stnplt.marker_hwflag) $hwflag;
}

proc gempak::stnplt_stnfile_name {stnfile_name} {

    variable gempak;

    set gempak(param,stnplt.stnfile_name) $stnfile_name;
}

proc gempak::stnplt_stnfile_column {stnfile_column} {

    variable gempak;

    set gempak(param,stnplt.stnfile_column) $stnfile_column;
}

proc gempak::set_stnplt {} {

    # Join text
    set parts [list \
		   color size font width border rotation justification hwflag];
    ::gempak::_join_subparam "stnplt" "text" "/" $parts;

    # Join marker
    set parts [list color type size width hwflag];
    ::gempak::_join_subparam "stnplt" "marker" "/" $parts;

    # Join stnfile
    set parts [list name column];
    ::gempak::_join_subparam "stnplt" "stnfile" "#" $parts;

    # All
    set parts [list text marker stnfile];
    ::gempak::_set_param "stnplt" "|" $parts;
}

proc gempak::get_stnplt {} {

    return [::gempak::get "stnplt"];
}

proc gempak::get_stnplt_list {} {

    return [split [::gempak::get_stnplt] "|"];
}
#
# $Id$
#
# These funcions exist to emphasize that the mapfil parameter
# is treated in the library as any other paramater. The library
# function that build script takes care of making the translation
# to the $mapfil gempak variable prior.
#
proc gempak::mapfil {args} {

    variable gempak;

    if {[llength $args] == 0} {
	return -code error "Usage: ::gempak::mapfil <map1> <map2> ...";
    }

    set gempak(param,mapfil) [join $args "+"];
}

proc gempak::get_mapfil {} {

    return [::gempak::get "mapfil"];
}
#
# $Id$
#
# sfparm utility functions
#
# The sfmpap settings are:
#
# sfparm = param:size:width[:type:headsiz];...
# colors = color;...
#
# These functions sfparm. The colors functions are in colors.tcl.
#
proc gempak::sfparm_name {name} {

    variable gempak;

    set gempak(param,sfparm.name) $name;
}

proc gempak::sfparm_size {size} {

    variable gempak;

    set gempak(param,sfparm.size) $size;
}

proc gempak::sfparm_width {width} {

    variable gempak;

    set gempak(param,sfparm.width) $width;
}

proc gempak::sfparm_type {type} {

    variable gempak;

    set gempak(param,sfparm.type) $type;
}

proc gempak::sfparm_headsiz {headsiz} {

    variable gempak;

    set gempak(param,sfparm.headsiz) $headsiz;
}

proc gempak::set_sfparm {} {

    set parts [list name size width type headsiz];

    ::gempak::_set_param "sfparm" ":" $parts;
}

proc gempak::get_sfparm {} {

    return [::gempak::get "sfparm"];
}

proc gempak::get_sfparm_list {} {

    return [split [::gempak::get_sfparm] ";"];
}

proc gempak::append_sfparm {} {
#
# Called instead of ::gempak::set_sfparm to append a map rather
# than resetting it. Save current value, reset and join the new
# value with the old.
#    
    set current [::gempak::get_sfparm];
    ::gempak::set_sfparm;
    if {$current ne ""} {
	append current ";" [::gempak::get_sfparm];
	::gempak::define "sfparm" $current;
    }
}

#
# $Id$
#
proc gempak::skip_contour {skip_contour} {

    variable gempak;

    set gempak(param,skip.contour) $skip_contour
}

proc gempak::skip_plot_xy {skip_x skip_y} {

    variable gempak;

    set gempak(param,skip.plot_x) $skip_x;
    set gempak(param,skip.plot_y) $skip_y
}

proc gempak::set_skip {} {

    variable gempak;

    # The skip_plot parts
    set gempak(param,skip.plot) [::gempak::_join_subparam \
        "skip" "plot" ";" [list x y]];

    # All
    set parts [list contour plot];
    ::gempak::_set_param "skip" "/" $parts;
}

proc gempak::get_skip {} {

    return [::gempak::get "skip"];
}

proc gempak::get_skip_list {} {

    return [split [::gempak::get_skip] "/"];
}
#
# $Id$
#

proc gempak::ijskip_i {args} {
#
# args should be in the order: start stop skip
#
    variable gempak;

    set gempak(param,ijskip.i) [join $args ";"];
}

proc gempak::ijskip_j {args} {
#
# args should be in the order: start stop skip
#
    variable gempak;

    set gempak(param,ijskip.j) [join $args ";"];
}

proc gempak::ijskip {iskip {jskip ""}} {

    variable gempak;

    set gempak(param,ijskip) $iskip;
    if {$jskip ne ""} {
	append gempak(param,ijskip) "/" $jskip;
    }
}

proc gempak::set_ijskip {} {

    variable gempak;

    # All parts
    set parts [list i j];
    ::gempak::_set_param "ijskip" "/" $parts;
}

proc gempak::get_ijskip {} {

    return [::gempak::get "ijskip"];
}

proc gempak::get_ijskip_list {} {

    return [split [::gempak::get_ijskip] "/"];
}
#
# $Id$
#

# This function accepts all arguments (or a partial list) at once.
# The functions to set the various pieces individually follow below.
proc gempak::text {args} {

    variable gempak;

    set gempak(param,text) [join $args "/"];
}

proc gempak::text_size {size} {

    variable gempak;

    set gempak(param,text.size) $size;
}

proc gempak::text_font {font} {

    variable gempak;

    set gempak(param,text.font) $font;
}

proc gempak::text_width {width} {

    variable gempak;

    set gempak(param,text.witdh) $width;
}

proc gempak::text_border {border} {

    variable gempak;

    set gempak(param,text.border) $border;
}

proc gempak::text_rotation {value} {

    variable gempak;

    set gempak(param,text.rotation) $value;
}

proc gempak::text_justification {value} {

    variable gempak;

    set gempak(param,text.justification) $value;
}

proc gempak::text_hwflag {value} {

    variable gempak;

    set gempak(param,text.hwflag) $value;
}

proc gempak::set_text {} {

    variable gempak;

    # All
    set parts [list color font width border roration justification hwflag];
    ::gempak::_set_param "text" "/" $parts;
}

proc gempak::get_text {} {

    return [::gempak::get "text"];
}

proc gempak::get_text_list {} {

    return [split [::gempak::get_text] "/"];
}
#
# $Id$
#
# The STREAM parameter controls several parameters dealing with 
# the overall streamline calculation and display (gdstream)
#
proc gempak::stream_lines {lines} {

    variable gempak;

    set gempak(param,stream.lines) $lines;
}

proc gempak::stream_arrows {arrows} {

    variable gempak;

    set gempak(param,stream.arrows) $arrows;
}

proc gempak::stream_stop {stop} {

    variable gempak;

    set gempak(param,stream.stop) $stop;
}

proc gempak::stream_slow {slow} {

    variable gempak;

    set gempak(param,stream.slow) $slow;
}

proc gempak::stream_scale {scale} {

    variable gempak;

    set gempak(param,stream.scale) $scale;
}

proc gempak::set_stream {} {

    variable gempak;

    # All
    set parts [list lines arrows stop slow scale];
    ::gempak::_set_param "stream" "/" $parts;
}

proc gempak::get_stream {} {

    return [::gempak::get "stream"];
}

proc gempak::get_stream_list {} {

    return [split [::gempak::get_stream] "/"];
}
#
# $Id$
#
# WIND specifies the wind symbol, size, width, type, and head size 
# separated by slashes: wind symbol / size / width / type / arrow head size
# The wind symbol contains a letter for symbol type, a letter for symbol 
# units and a color number with no separators.  The character meanings are:
#        TYPE:   B = BARB        A = ARROW               D = DIRECTIONAL ARROW
#       UNITS:   K = KNOTS       M = m/s
#       COLOR:   Color number    0 = no wind plotted
#
proc gempak::wind_symbol_type {type} {

    variable gempak;

    set gempak(param,wind.symbol_type) $type;
}

proc gempak::wind_symbol_units {units} {

    variable gempak;

    set gempak(param,wind.symbol_units) $units;
}

proc gempak::wind_symbol_color {color} {

    variable gempak;

    set gempak(param,wind.symbol_color) $color;
}

proc gempak::wind_size {size} {

    variable gempak;

    set gempak(param,wind.size) $size
}

proc gempak::wind_width {width} {

    variable gempak;

    set gempak(param,wind.width) $width;
}

proc gempak::wind_type {type} {

    variable gempak;

    set gempak(param,wind.type) $type;
}

proc gempak::wind_arrow_head_size {size} {

    variable gempak;

    set gempak(param,wind.arrow_head_size) $size;
}

proc gempak::set_wind {} {

    variable gempak;

    # The wind symbol
    set gempak(param,wind.symbol) [::gempak::_join_subparam \
        "wind" "symbol" "" [list type units color]];

    # All
    set parts [list symbol size width type arrow_head_size];
    ::gempak::_set_param "wind" "/" $parts;
}

proc gempak::get_wind {} {

    return [::gempak::get "wind"];
}

proc gempak::get_wind_list {} {

    return [split [::gempak::get_wind] "/"];
}
#
# $Id$
#
# Auxiliary functions
#
proc gempak::_set_param {param separator parts_list} {

    variable gempak;

    set l [list];
    foreach k $parts_list {
	set p "param,";
	append p $param "." $k;
	if {[info exists gempak($p)] == 0} {
	    set gempak($p) "";
	}
	lappend l $gempak($p);
    }

    # If the last field is "" trim the ending "separator".
    set gempak(param,$param) \
	[string trimright [join $l $separator] $separator];
}

proc gempak::_join_subparam {param subparam separator subparts_list} {
#
# Used to join several parts of a subparameter in the set_<param>
# functions. For example (ffa.tcl)
#
#   set gempak(param,ffa.color) [_join_subparam "ffa" "color" ";" [list ff fa]]
#
# joins the values of "ffa.color_ff" and "ffa.color.ff" into "ffa.color",
#
# separated by a semicolon.

    variable gempak;

    set l [list];
    foreach k $subparts_list {
	set p "param,";
	append p $param "." $subparam "_" $k;
	if {[info exists gempak($p)] == 0} {
	    set gempak($p) "";
	}
	lappend l $gempak($p);
    }

    # If the last field is "" trim the ending "separator".
    set gempak(param,${param}.${subparam}) \
	[string trimright [join $l $separator] $separator];
}

proc gempak::_join_param_parts {param separator args} {
#
# Used to join sevaral parts of a parameter whose values are passed
# as arguments to a function. For example (latlon.tcl)
#
# ::gempak::_join_param_parts "latlon.freq" ";" $xfreq $yfreq;
#
    variable gempak;

    if {[llength $args] == 0} {
	set gempak(param,$param) "";
	return;
    }

    # If the last field is "" trim the ending "separator".
    set gempak(param,$param) \
	[string trimright [join $args $separator] $separator];

}

proc gempak::_script_translate {varname} {
#
# The "mapfil" parameter is a gempak variable and must appear in
# in the script as $mapfil. We have two options: Use $mapfil
# as the parameter name everywhere in the library and be careful
# about quoting it, or use it as just "mapfil" everywhere in the library
# just translate it just before inserting in the script. We have decided
# to the do the latter and encapsulate the translation in this function.
#
    set v [string tolower $varname];
    if {$v eq "mapfil"} {
	append r {$} $varname;
	return $r;
    }
    return $varname;
}
#
# $Id$
#
proc gempak::param_names {} {
#
# Return the names of the main parameters (garea, imcbar, latlon, ...)
#
    variable gempak;

    array set a {};

    set l [list];
    foreach index [array names gempak "param,*"] {
	# Select the portion between the "," and ".", and add it to the list
	# if it has not been seen.
	regexp {param,([^.]+)\..+} $index match name;
	if {[info exists a($name)] == 0} {
	    set a($name) 1;  
	    lappend l $name;
	}
    }

    return $l;
}

proc gempak::param_vars {param_name} {
#
# Returns all the variables associated with a given parameter.
#
    variable gempak;

    set l [list];
    foreach index [array names gempak "param,${param_name}.*"] {
	set name [lindex [split $index ","] 1];
	lappend l $name;
    }

    return $l;
}

proc gempak::puts_param_vars {param} {

    foreach q [lsort [::gempak::param_vars $param]] {
	puts "$q = [::gempak::get $q]";
    }
}

proc gempak::puts_all_param_vars {} {

    foreach p [::gempak::param_names] {
	puts "$p = [::gempak::get $p]";
	::gempak::puts_param_vars $p;
    }
}
