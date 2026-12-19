---
name: side-notes
description: Find, open or locate the Claude desktop app's side-session notes (the side-session-notes folder of local_<session-id> subfolders holding notes and handover files that side sessions write). Use when the user types /side-notes, or asks to open, show, find or locate their side-session notes, session notes folder, handover notes, or the notes a side session or parent session left, or asks where those notes are stored. Also use when you need that folder's path to read the notes yourself (the `path` argument prints it without opening anything). Opens the folder in Finder, Explorer or the Linux file manager; macOS, Windows and Linux.
argument-hint: "[current|path|root|latest|list|<session-id>]"
---

# Open side-session-notes

The Claude desktop app keeps notes from side sessions in a `side-session-notes` folder inside its app data, with one `local_<session-id>` subfolder per session. A side session usually has no folder of its own: its notes go in the folder of the session that started it. Most people don't know where this folder is, and it is hidden inside app data on every OS.

Run the bundled script with one Bash call. It is in this skill's base directory (shown above as "Base directory for this skill"), at `scripts/side-notes.sh`. Pass the user's argument through, if there is one:

```
bash "<base directory>/scripts/side-notes.sh" <argument>
```

Arguments:

- *(none)* or `current`: open this session's notes folder. If it has none, the script walks up the chain of sessions that started it and opens the nearest one that has a folder, else the top folder.
- `path`: find the same folder as `current`, but only print its path. Use this when you, not the user, need the folder (to read or summarize the notes), or when the user only asked where the notes are.
- `root` or `all`: open the top `side-session-notes` folder.
- `latest`: open the most recently modified session folder.
- `list`: list the session folders, newest first, without opening anything.
- a session id (`local_…`, without the prefix, or just its first characters): open that session's folder. If several match, the script lists them; show the list and ask which one.

Choosing: if the user asked to open or show the notes, open them (no argument, or the one they gave). If they only asked where the notes are, or you need to read them, use `path`. Don't open a window the user didn't ask for.

Then tell the user in one line what was opened (or the path), from what the script printed, including the chain when it shows one. If the script prints an error (no app data found, no notes yet, not running in the desktop app), pass it on as is.

The script only reads. Never create, change or delete anything in these folders.
