package ifneeded ttrek-web-ratelimit::manifest 0.4.0 [list apply {{dir} {
    package require ttrek-web-core 0.3.0
    ::ttrek::web::core::register ttrek-web-ratelimit $dir
    package provide ttrek-web-ratelimit::manifest 0.4.0
}} $dir]
package ifneeded ttrek-web-ratelimit 0.4.0 [list apply {{dir} {
    package require -exact ttrek-web-ratelimit::manifest 0.4.0
    package require ttrek-web-adapters 0.2.0
    ::ttrek::web::adapters::register_middleware ratelimit [file join $dir library ratelimit.tcl]
    package provide ttrek-web-ratelimit 0.4.0
}} $dir]
