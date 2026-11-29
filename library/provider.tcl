package require ttrek-web-ai::manifest 0.1.0
package require ttrek-web-ai::handler 1.0
package require openai 0.1.0

# The prefix declares the capability. Generated routes provide the app's UI.
proc ::ttrek::web::ai::mount {router args} {
    ::ttrek::web::core::options {-prefix /ai} {*}$args
    return {}
}

proc ::ttrek::web::ai::complete {provider model key messages} {
    set endpoints [dict create openai https://api.openai.com/v1 deepseek https://api.deepseek.com anthropic https://api.anthropic.com/v1]
    if {![dict exists $endpoints $provider] || $model eq {} || $key eq {}} {
        throw {TTREK DATA 503} "AI provider setup is incomplete."
    }
    set tokenLimit [expr {$provider eq "openai" ? "max_completion_tokens" : "max_tokens"}]
    try {
        set client [::openai::Client new -api_key $key -base_url [dict get $endpoints $provider] \
            -timeout 18000 -timeout_connect 2500 -max_response_bytes 262144 \
            -cafile [expr {[info exists ::env(SSL_CERT_FILE)] ? $::env(SSL_CERT_FILE) : {}}]]
        set response [$client chat_completions -model $model -messages $messages -parameters [dict create $tokenLimit {N 2048}]]
        set text [dict get [lindex [dict get $response choices] 0] message content]
        if {[string trim $text] eq {}} {error "Empty completion"}
        return $text
    } trap {OPENAI HTTP} {message options} {
        switch -- [lindex [dict get $options -errorcode] 2] {
            400 - 401 - 402 - 403 - 404 {throw {TTREK DATA 503} "The AI provider rejected the request. Check the model, API key and account in App settings."}
            429 {throw {TTREK DATA 503} "The AI provider's quota or rate limit was reached."}
            default {throw {TTREK DATA 503} "The AI provider is temporarily unavailable."}
        }
    } on error {} {
        throw {TTREK DATA 503} "The AI provider could not return a text reply."
    } finally {
        if {[info exists client]} {$client destroy}
    }
}

package provide ttrek-web-ai 0.1.0
