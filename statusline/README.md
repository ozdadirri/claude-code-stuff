# Block status line for Claude Code

One line of colored blocks at the bottom of Claude Code:

![Status line screenshot](statusline-tokens.png)

As plain text:

```
[ ctx ████░░░░░░ 42% of 1M ][ Opus 5.5 ][ medium ][ my-project ][ main ][ kv 99% 56k ][ tok 50.7k in 123 out ][ 5h 12% ][ 7d 55% ]
```

| Block | Shows | Background |
|---|---|---|
| Context | 10-step bar, % of the context window used, window size | green < 50%, gold 50–80%, red > 80% |
| Model | model display name | purple |
| Effort | current thinking effort level | burnt orange |
| Folder | current directory name | deep blue |
| Branch | git branch, or short commit ID if detached (hidden outside git) | teal |
| KV cache | prompt cache hit rate for the last request, tokens read from cache | blue |
| Tokens | total input and output tokens for the session (hidden until Claude Code reports them) | dark grey |
| 5h / 7d | usage-limit percentages (shown when Claude Code provides them) | brown / slate |

## Requirements

- `bash`, `jq` and `git`
- A terminal with 256-color support and a font that has `█` and `░`

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/ozdadirri/claude-code-stuff/main/statusline/statusline.sh \
  -o ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh
```

Then add this to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline.sh"
  }
}
```

The new status line appears on the next refresh.

## Try it without installing

```sh
echo '{"workspace":{"current_dir":"'"$PWD"'"},"effort":{"level":"medium"},"model":{"display_name":"Opus"},"context_window":{"context_window_size":1000000,"total_input_tokens":50712,"total_output_tokens":123,"used_percentage":42,"current_usage":{"input_tokens":4,"cache_creation_input_tokens":25,"cache_read_input_tokens":56879}},"rate_limits":{"five_hour":{"used_percentage":12},"seven_day":{"used_percentage":55}}}' \
  | bash statusline/statusline.sh
```

## Customize

Each block is one `block BG FG "text"` call near the bottom of the script. `BG` and `FG` are
[256-color codes](https://en.wikipedia.org/wiki/ANSI_escape_code#8-bit). Reorder the lines to reorder the blocks,
or delete a line to hide a block.
