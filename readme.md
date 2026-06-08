# Frog

Drop a task you keep putting off. Get nagged until it's done.

## What it does

Add a quick task, the kind that comes up mid-day and gets forgotten. A notification fires at a random time between 30 and 60 minutes later. If you haven't cleared it, it keeps nagging.

The random delay is on purpose. A timer you can predict is a timer you wait out.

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
- Notifications use macOS `osascript`, no dependencies
- The timer runs detached, so it survives closing the terminal
- Override the nag window with `FROG_MIN` and `FROG_MAX` (minutes) before sourcing
- macOS may ask for notification permission the first time a nag fires
