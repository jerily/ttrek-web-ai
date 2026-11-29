# AI in generated apps

The package declares the public command `ai` and its Tcl target `::ttrek::web::ai::safe_interp_ai` in the top-level `safeInterp` object.

Mount `ttrek-web-ai` and `ttrek-web-user` in the app manifest. For example:

```json
"mounts": [
  {"package": "ttrek-web-user", "prefix": "/user"},
  {"package": "ttrek-web-ai", "prefix": "/ai"}
]
```

The editor shows a setup bar until the project owner saves a provider, model ID and API key in **App settings**. Choose a text model that supports chat completions. For Anthropic, use a workspace-scoped API key. Calls use the selected provider account and may incur charges.

| Handler command | Result |
| --- | --- |
| `ai availability` | Boolean indicating whether this preview has a saved AI connection. |
| `ai request $prompt` | Assistant reply as plain text for a single user prompt. |
| `ai chat $thread` | Assistant reply as plain text for the supplied conversation. |
| `ai request -format json $prompt` | One validated JSON object as a tjson typed node. |
| `ai chat -format json $thread` | The same typed object for the supplied conversation. |

Use a signed-in, same-origin POST on the current preview for a provider call. Verify the form's CSRF token and authorize the caller to read any records included in the prompt. Use `ai availability` when rendering the form to show an unavailable state.

```tcl
set messages [list [dict create role system content "Answer in French."]]
lappend messages [dict create role user content $question]
set reply [ai chat [dict create messages $messages]]
lappend messages [dict create role assistant content $reply]
```

The thread contains one ordered `messages` list. Each message has a `role` and plain-text `content`. An optional opening `system` message can precede the conversation. Begin and end the conversation with a `user` message and include earlier `assistant` replies in order. The app controls history and its persistence. Render the reply as escaped text.

For structured output, describe the fields you need in the prompt. The result is an `M` node whose values retain their JSON types. Check required fields before using them. A handler can also return the whole object directly.

```tcl
set result [ai request -format json "Suggest a title and an array of tags for this article: $article"]
return [respond_json 200 $result]
```

The default format is `text`. JSON mode accepts one complete object up to 64 KiB and 16 levels deep. A truncated reply, a refusal, or an invalid object yields HTTP 503. OpenAI and DeepSeek use the model's JSON object mode. Anthropic uses a prompt instruction on its chat completions endpoint. Each request makes at most one provider call. Offline validation returns an empty typed object (`M {}`) for JSON mode.

A handler can make one provider call. A thread accepts up to 64 messages and 32 KiB of combined UTF-8 text. Replies have a 2,048-token generation budget and the provider request times out after 18 seconds. A disconnected or unavailable provider yields HTTP 503. Generation-time validation uses a sample reply.
