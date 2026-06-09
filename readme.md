# Frog

Drop a task you keep putting off. Get nagged until it's done.

## What it does

Nags you to finish a quick task wether its easily forgotten or something you don't want to do. A notification fires at a random time between 30 and 60 minutes later. If you haven't cleared it, it keeps nagging every 10 minutes.

```
$ frog "reply to the ORR thread"
frog set (~43m): reply to the ORR thread
  clear with: frog done "reply to the ORR thread"

  ...later, if still pending...
  [notification] FROG: reply to the ORR thread
```

## Commands

```bash
frog <name>                 # Add a frog
frog <name> -n <note>       # Add a frog with a note
frog list                   # List pending frogs with time left
frog done                   # Clear the newest frog
frog done <name>            # Clear a frog by name
frog done <#>               # Clear a frog by its list number (checked before name)
frog done all               # Clear every frog
frog help                   # Show usage
```

## Installation

### Oh My Zsh
```bash
git clone https://github.com/carterdwatts/frog.git ~/.oh-my-zsh/plugins/frog
```

Add `frog` to your plugins list in `~/.zshrc`:
```bash
plugins=(git frog)
```

**Manual:**
```bash
git clone https://github.com/carterdwatts/frog.git ~/frog
echo 'source ~/frog/frog.plugin.zsh' >> ~/.zshrc
```

Restart your shell after installation.

## Examples

```bash
frog "ping Sarah about the durability doc" -n "she's out til Thu, use Slack"
frog list                  # See what's pending and how long is left
frog done                  # Cleared it, no more nags
```

## Notes

- Frogs stored in `~/.frog`
- `frog done` checks for a list number before a name: an all-digit argument is matched against the list position first, and only if it's out of range is it tried as a name. So a frog named "2" is cleared by `frog done 2` only when there's no list entry #2.
- The timer runs detached, so it survives closing the terminal
- Override the nag window with `FROG_MIN` and `FROG_MAX` (minutes) before sourcing
- Override the repeat gap with `FROG_REPEAT` (seconds, default 600)
- macOS may ask for notification permission the first time a nag fires
