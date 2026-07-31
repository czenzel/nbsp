#!/usr/bin/tclsh

source ../src/ssh.tcl

::ssh::connect -t tclsh8.6 -- diablo
foreach c [list {puts [exec uname -m]} {puts [info hostname]} {exit}] {
    ::ssh::push diablo $c;
}
::ssh::send diablo;
ssh::pop_all diablo output;
puts $output;
::ssh::disconnect diablo;
