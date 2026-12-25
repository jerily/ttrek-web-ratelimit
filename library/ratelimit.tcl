# All procedures in this file run in the safe interpreter.
proc ::app::rule {values} {
    set rule {window_seconds 60 ip_limit 0 session_limit 0}
    dict for {name value} $values {
        if {![dict exists $rule $name]} {error "Invalid rate limit setting: $name"}
        dict set rule $name $value
    }
    foreach {key min max} {window_seconds 1 86400 ip_limit 0 5000 session_limit 0 5000} {
        set n [dict get $rule $key]
        if {![string is entier -strict $n] || $n < $min || $n > $max} {error "Invalid rate limit $key"}
        dict set rule $key [expr {$n + 0}]
    }
    return $rule
}

proc ::app::mount {settings} {
    set config [dict merge {ip_limit 100} $settings]
    set raw [dict getdef $config route_limits {{}}]
    lassign [json json_to_typed $raw] type routes
    if {$type ne "M"} {error "route_limits must be a JSON object"}
    dict set rules global [rule [dict remove $config route_limits]]
    dict for {name entry} $routes {
        if {![regexp {^(GET|HEAD|POST|PUT|PATCH|DELETE|OPTIONS) /[^[:space:]]*$} $name]} {error "Invalid rate limit route: $name"}
        lassign $entry type fields
        if {$type ne "M"} {error "Expected a route limit object"}
        set values {}
        dict for {key field} $fields {
            if {[lindex $field 0] ne "N"} {error "Invalid rate limit $key"}
            dict set values $key [lindex $field 1]
        }
        dict set rules $name [rule $values]
    }
    return $rules
}

proc ::app::enter {rules route} {
    set scopes {global}
    if {[dict exists $rules $route]} {lappend scopes $route}
    foreach scope $scopes {
        set rule [dict get $rules $scope]
        set window [dict get $rule window_seconds]
        foreach kind {ip session} {
            set count [dict get $rule ${kind}_limit]
            if {!$count} continue
            set key [request_bucket $scope $kind]
            if {$key ne {} && ![cache sliding_window_consume $key [expr {1000 * $window}] $count]} {
                return [dict create statusCode 429 headers [dict create Content-Type text/plain \
                    Retry-After $window Cache-Control no-store] body {Too Many Requests}]
            }
        }
    }
    return {}
}

proc ::app::fields {rules} {
    set rows {}
    dict for {name rule} $rules {
        set row [dict create name [list S $name]]
        dict for {key value} $rule {dict set row $key [list S $value]}
        lappend rows [list M $row]
    }
    dict create rules [list L $rows]
}
