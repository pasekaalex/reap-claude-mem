# reap-claude-mem

A tiny stopgap that reaps leaked worker subprocesses spawned by the
[claude-mem](https://github.com/thedotmack/claude-mem) plugin's `9.x` daemon.

## Background

[claude-mem](https://github.com/thedotmack/claude-mem) is a memory plugin for
Claude Code. On the `9.x` worker daemon, it could leak headless `claude`
summarizer subprocesses (and duplicate `chroma` processes) that never exit,
slowly eating RAM. On a long-lived machine these orphans accumulate over days
and can consume gigabytes.

This script kills **only** those leaked children of the claude-mem worker
daemon. It identifies the daemon process, then targets:

- its `stream-json` summarizer children, and
- its `chroma-mcp` children (and their own children).

It **never touches your interactive Claude Code sessions** — those are not
children of the daemon, so they are never in the kill set. The script prints
`free -h` before and after so you can see the RAM reclaimed.

## Usage

```sh
sh reap-claude-mem.sh
```

Safe to run anytime. If no claude-mem daemon is running, or nothing is leaked,
it exits cleanly without touching anything. It sends `SIGTERM` first, waits a
short grace period, then `SIGKILL`s any survivors.

## The real fix

> **This is a stopgap.** The actual fix is upgrading **claude-mem to `13.x` or
> newer**, where the leak is resolved. Once you're on a fixed version you no
> longer need this script. Keep it around only if you are still pinned to the
> `9.x` daemon for some reason.

## License

MIT — see [LICENSE](LICENSE).
