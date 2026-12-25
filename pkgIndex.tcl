package ifneeded ttrek-web-ai 0.2.0 [list source [file join $dir library provider.tcl]]
package ifneeded ttrek-web-ai::handler 1.2 [list source [file join $dir library handler.tcl]]
package ifneeded ttrek-web-ai::manifest 0.2.0 [list apply {{dir} {
    package require ttrek-web-core 0.3.0
    ::ttrek::web::core::register ttrek-web-ai $dir
    package provide ttrek-web-ai::manifest 0.2.0
}} $dir]
