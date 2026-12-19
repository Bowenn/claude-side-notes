# side-notes: open your Claude side-session notes folder

**Where are my Claude side-session notes?** The Claude desktop app saves the notes and handover files that side sessions write in a hidden `side-session-notes` folder deep inside its app data, one `local_<session-id>` subfolder per session. The app has no button that opens it.

This Claude Code plugin adds **`/side-notes`**, which opens the right folder in Finder, Explorer or your Linux file manager in one step:

- It opens **the current session's notes folder**.
- If the session was started from another session, it has no folder of its own: its notes are in the folder of the session that started it. `/side-notes` follows that chain up to the nearest session that has notes.
- Agents can use it too. If you ask Claude "where are my side-session notes?" or "read the handover notes", it can find the folder without opening a window.

Works on **macOS, Windows and Linux**. It only reads: it never creates, changes or deletes anything.

## Install

In Claude Code (including the Code tab of the Claude desktop app):

```
/plugin marketplace add Bowenn/claude-side-notes
/plugin install side-notes@claude-side-notes
```

Or from a terminal:

```bash
claude plugin marketplace add Bowenn/claude-side-notes
claude plugin install side-notes@claude-side-notes
```

Then start a new session.

## Use

| Command | What it does |
| --- | --- |
| `/side-notes` | Opens this session's notes, else the nearest parent session's, else the top folder |
| `/side-notes path` | Prints that same folder's path; opens nothing |
| `/side-notes root` | Opens the top `side-session-notes` folder |
| `/side-notes latest` | Opens the most recently modified session folder |
| `/side-notes list` | Lists every session's notes folder, newest first; opens nothing |
| `/side-notes <id>` | Opens one session's folder, by full id, without `local_`, or by its first few characters |

You can also just ask, for example "open my side-session notes" or "where does this session keep its notes?"

## Where the folder is

If you'd rather go there by hand, it's `side-session-notes` inside the Claude app's data folder:

| OS | Folder |
| --- | --- |
| macOS | `~/Library/Application Support/Claude/side-session-notes` (in Finder: ⌘⇧G, then paste the path) |
| Windows | `%APPDATA%\Claude\side-session-notes` (paste into Explorer's address bar). Microsoft Store installs: `%LOCALAPPDATA%\Packages\Claude_*\LocalCache\Roaming\Claude\side-session-notes` |
| WSL | the Windows folder above, found through `cmd.exe` |
| Linux | `~/.config/Claude/side-session-notes` (or under `$XDG_CONFIG_HOME`) |

If your app data is somewhere else, set `SIDE_NOTES_APP_DIR` to the folder that holds `side-session-notes`.

## How it works

The skill runs one bash script, [`skills/side-notes/scripts/side-notes.sh`](skills/side-notes/scripts/side-notes.sh). It needs nothing besides bash 3.2 or later, so it runs wherever Claude Code does. On Windows, Claude Code runs commands in Git Bash.

1. It reads the current session's id from `CLAUDE_CODE_HOST_SESSION_ID`, which the desktop app sets.
2. If `side-session-notes/<id>` exists, it opens it.
3. If not, it reads the session's metadata file (`claude-code-sessions/<account>/<org>/<id>.json`) to find the session that started it (`spawnedFrom`), and tries again, up to 10 levels.
4. If nothing is found, it opens the top folder.

## Caveats

- It's for the Claude **desktop app**. The plain `claude` CLI doesn't make side-session notes.
- The session id variable and the `spawnedFrom` field are internal to the desktop app, not documented interfaces, so an app update could break the parent lookup. If that happens, `/side-notes` falls back to the top folder.
- Tested on macOS. Windows and Linux paths were tested with simulated folders. If something's wrong on your system, please open an issue.

## License

MIT
