# Read Ascent from a terminal

The Ascent terminal connects over [Terminalwire v2](https://terminalwire.com/docs/client/installation)
with a read-only Rizz Wire grant (`ascent:evidence:read`). It counts public
campaign records, searches candidacies and policy approaches, inspects stances
and communications, and checks the status of research proposals submitted by
the connected Wire. Personal filters, ratings, and ballots are never exposed.

## Connect a terminal

Install a Terminalwire v2 client so `terminalwire-exec` is on your `PATH`. The
checked-in `bin/ascent-terminal` connects to local puma-dev. For staging, save
these two lines as an executable named `ascent-terminal` in a separate
directory:

```yaml
#!/usr/bin/env terminalwire-exec
url: "wss://build.ascent.ing/mcp/terminal"
```

Run the launcher and allow per-server session storage and browser launch:

```sh
./ascent-terminal login
./ascent-terminal whoami
./ascent-terminal catalog
```

Choose a Wire in Rizz and approve `ascent:evidence:read`. Run `whoami` within
five minutes of browser approval to complete sign-in. Each command rechecks
Rizz and the linked Voter account. Use `./ascent-terminal logout` to revoke the
connection and clear the encrypted terminal session.

## Commands

| Command | Result |
| --- | --- |
| `login` | Opens Rizz in the browser to approve a read-only Wire |
| `whoami` | Returns the server `resource`, Wire label, and active scope |
| `logout` | Revokes the token in Rizz and clears the terminal session |
| `catalog` | Counts real candidacies, approaches, stances, and communications |
| `candidacies QUERY [--place=PLACE] [--offset=0]` | Searches public candidacies by candidate name |
| `approaches QUERY [--offset=0]` | Searches topics, issues, approaches, and policies |
| `inspect CANDIDACY_ID [--approach=ID] [--offset=0]` | Lists a candidacy's stances and recent sources, or evidence for one approach |
| `status PROPOSAL_ID` | Returns moderation status and published IDs for a proposal from this Wire |

## Rollout checks

1. Confirm `/mcp/terminal/client.json` returns JSON on the canonical HTTPS host
   without requiring a browser session, and that `/mcp/terminal/callback` is
   reachable from the browser.
2. Confirm HTTP `GET /mcp/terminal` returns `426 Upgrade Required`, and that
   `./ascent-terminal help` connects over WebSocket.
3. After browser approval, confirm `whoami`, `catalog`, `candidacies`,
   `approaches`, and `inspect` succeed, and that `logout` revokes the token.
