namespace eval ::ttrek::web::ai {}

proc ::ttrek::web::ai::invalid {message} {throw {TTREK DATA 422} $message}

# Both hosted requests and offline validation pass through this command.
proc ::ttrek::web::ai::safe_interp_ai {prefix member services operation args} {
    set backend [dict get $services default]
    if {$operation eq "availability" && ![llength $args]} {return [{*}$backend availability]}
    set format text
    if {[llength $args] == 3 && [lindex $args 0] eq "-format"} {
        set args [lassign $args option format]
    }
    if {$operation ni {request chat} || [llength $args] != 1 || $format ni {text json}} {
        invalid "Use ai availability, ai request ?-format text|json? prompt, or ai chat ?-format text|json? thread."
    }
    if {$member eq {}} {throw {TTREK DATA 403} "Sign in to use AI."}
    set input [lindex $args 0]
    if {$operation eq "request"} {
        set messages [list [dict create role user content $input]]
    } else {
        if {[catch {dict keys $input} keys] || $keys ne "messages"} {
            invalid "Supply a thread dictionary with a messages list."
        }
        set messages [dict get $input messages]
    }
    if {[catch {llength $messages} count] || $count < 1 || $count > 64} {
        invalid "Supply between 1 and 64 chat messages."
    }
    set bytes 0
    set roles {}
    foreach message $messages {
        if {[catch {dict keys $message} keys] || [lsort $keys] ne {content role}} {
            invalid "Each chat message requires role and content."
        }
        set role [dict get $message role]
        set content [dict get $message content]
        if {$role ni {system user assistant} || ($role eq "system" && [llength $roles]) ||
            ([lindex $roles end] in {{} system} && $role eq "assistant")} {
            invalid "Start with an optional system message followed by a user message."
        }
        if {[string trim $content] eq {} || [string first "\x00" $content] >= 0} {
            invalid "Supply nonempty text for each message."
        }
        if {[incr bytes [string length [encoding convertto utf-8 $content]]] > 32768} {
            invalid "Chat text exceeds 32 KiB."
        }
        lappend roles $role
    }
    if {[lindex $roles end] ne "user"} {invalid "End the thread with the current user message."}
    if {$format eq "json"} {return [{*}$backend complete $messages json]}
    return [{*}$backend complete $messages]
}

proc ::ttrek::web::ai::safe_interp_ai_sample {prefix writable operation {messages {}} {format text}} {
    if {$operation eq "availability"} {return true}
    if {!$writable} {throw {TTREK DATA 403} "AI requires a signed-in, same-origin POST on the current preview."}
    if {$format eq "json"} {return {M {}}}
    return "Sample AI reply"
}

package provide ttrek-web-ai::handler 1.2
