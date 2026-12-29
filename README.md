# Claude Switch

A menu bar button for moving the Claude desktop app between your accounts, with the same Code tab chats on each.

Click the person icon, pick an account. Claude closes and reopens on it.

<p align="center">
  <img src="assets/menu.png" width="360" alt="The Claude Switch menu in the Mac menu bar, listing two example accounts">
  <br><em>The addresses shown are examples.</em>
</p>

**Source and credit:** switching and syncing are done by [**cc-same**](https://github.com/songkeys/cc-same) by Songkeys (MIT). It keeps each account's sign-in, keeps the session lists identical, and restarts Claude on the account you pick. Claude Switch only adds the convenience: a menu bar button and a one-step installer.

> cc-same also ships its own desktop app with one-click switching, plan usage and many more features. If you want all that, use it directly. Claude Switch is for people who only want a tiny button that shows which account they are on, in a few short files they can read.

## Install

Needs macOS, the Claude desktop app, and Apple's Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/ghosharnab00/claude-switch.git
cd claude-switch
./install.sh
```

The installer:

1. Uses your cc-same if you have it. If not, it downloads cc-same 0.1.16 from its GitHub releases, checks the file against a pinned SHA-256, and runs `cc-same install` (background sync that starts at login).
2. Builds `Claude Switch.app` from source into `~/Applications` and opens it.

If background sync is not on yet, `cc-same` shows what it will do and asks. Type `y` and press Return.

## Add your second account

Click the icon and choose **Add another account**. Claude reopens signed out. Sign in once. After that, switching is one click.

**Do not use Log out inside Claude.** It ends that sign-in for good, and you would have to add the account again.

Switching and adding restart Claude, so anything still running in it stops. You are asked first.

## What carries over

| | |
|---|---|
| Code tab chats, archive state, scheduled tasks | Synced |
| `CLAUDE.md`, settings, skills, transcripts on your Mac | Already shared |
| claude.ai chats, projects and memory | Not synced |
| Cowork tasks, cloud sessions | Not synced |
| Connectors, pins, sidebar groups | Not synced |
| Plan limits and credits | Stay with each account |

## Before you use it

- **Chats show up in every account.** If one account is for work and one is personal, each will list the other's Code sessions. To keep an account separate: `cc-same config --exclude <account-id>`. Check your employer's rules.
- **Scheduled tasks run on whichever account is open**, with that account's connectors.
- cc-same keeps your sign-ins on your Mac so it can switch without asking again.

## FAQ

**Wouldn't `CLAUDE.md` or `AGENTS.md` plus a handoff file do the same thing?**

Partly. Those files carry a summary of your rules and progress, and any account or tool that can read them can use them. Claude Switch, through cc-same, keeps the actual Code chats, so you can reopen one and carry on, and it switches the account without logging out by hand.

They work well together. Continuing a very long chat makes Claude read all of it again, so a fresh chat with a short handoff can be lighter on your usage limit.

## Uninstall

```bash
./uninstall.sh
```

To stop syncing as well: `cc-same uninstall`. Every account keeps its full copy.

## Tested on

macOS 27 on Apple silicon, Claude desktop 20.3155.2, cc-same 0.1.15. A fresh install, including the real cc-same 0.1.16 download, was run on Apple silicon in a clean home folder. The app builds for Intel (macOS 13 and later) but has not been run on an Intel Mac. Issues welcome.

## Credits and license

Sync and switching: [cc-same](https://github.com/songkeys/cc-same), MIT, by Songkeys.

Claude Switch is MIT licensed. It is an unofficial project, not made or endorsed by Anthropic. Claude is a trademark of Anthropic.
