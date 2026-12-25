package require ttrek-web-ai::manifest 0.2.0
package require ttrek-web-ai::handler 1.2
package require openai 0.1.0
package require tjson 1.0.30

# The prefix declares the capability. Generated routes provide the app's UI.
proc ::ttrek::web::ai::mount {router context} {
    ::ttrek::web::core::options {-prefix /ai} {*}[::ttrek::web::core::mount_options $context]
    return [dict create service {}]
}

proc ::ttrek::web::ai::complete {provider model key messages {format text}} {
    set endpoints [dict create openai https://api.openai.com/v1 deepseek https://api.deepseek.com anthropic https://api.anthropic.com/v1]
    if {![dict exists $endpoints $provider] || $model eq {} || $key eq {}} {
        throw {TTREK DATA 503} "AI provider setup is incomplete."
    }
    set tokenLimit [expr {$provider eq "openai" ? "max_completion_tokens" : "max_tokens"}]
    set parameters [dict create $tokenLimit {N 2048}]
    if {$format eq "json"} {
        set turn [lindex $messages end]
        dict append turn content "\n\nReturn exactly one JSON object. Omit Markdown fences and surrounding text."
        lset messages end $turn
        if {$provider in {openai deepseek}} {
            dict set parameters response_format {M {type {S json_object}}}
        }
    }
    try {
        set client [::openai::Client new -api_key $key -base_url [dict get $endpoints $provider] \
            -timeout 18000 -timeout_connect 2500 -max_response_bytes 262144 \
            -cafile [expr {[info exists ::env(SSL_CERT_FILE)] ? $::env(SSL_CERT_FILE) : {}}]]
        set response [$client chat_completions -model $model -messages $messages -parameters $parameters]
        set choice [lindex [dict get $response choices] 0]
        set text [dict get $choice message content]
        if {$format eq "json"} {
            if {[dict get $choice finish_reason] ne "stop" ||
                ([dict exists $choice message refusal] && [dict get $choice message refusal] ne {})} {
                error "Incomplete JSON completion"
            }
            set node [::tjson::json_to_typed -maxbytes 65536 -maxdepth 16 $text]
            if {[lindex $node 0] ne "M"} {error "Expected a JSON object"}
            return $node
        }
        if {[string trim $text] eq {}} {error "Empty completion"}
        return $text
    } trap {OPENAI HTTP} {message options} {
        switch -- [lindex [dict get $options -errorcode] 2] {
            400 - 401 - 402 - 403 - 404 {throw {TTREK DATA 503} "The AI provider rejected the request. Check the model, API key and account in App settings."}
            429 {throw {TTREK DATA 503} "The AI provider's quota or rate limit was reached."}
            default {throw {TTREK DATA 503} "The AI provider is temporarily unavailable."}
        }
    } on error {} {
        if {$format eq "json"} {throw {TTREK DATA 503} "The AI provider could not return a complete JSON object."}
        throw {TTREK DATA 503} "The AI provider could not return a text reply."
    } finally {
        if {[info exists client]} {$client destroy}
    }
}

package provide ttrek-web-ai 0.2.0
