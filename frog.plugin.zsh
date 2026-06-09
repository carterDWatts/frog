# frog - drop a task you keep putting off, get nagged until it's done.
#
#   frog <name>                  add a frog (random 30-60 min nag timer)
#   frog <name> -n <note>        add a frog with an attached note
#   frog list                    list pending frogs + time left on each
#   frog done [name|#|all]       clear newest frog, one by name/list number, or all
#   frog help                    show usage

: ${FROG_DIR:=$HOME/.frog}
: ${FROG_MIN:=30}    # earliest nag, minutes
: ${FROG_MAX:=60}    # latest nag, minutes
: ${FROG_REPEAT:=600} # gap between repeat nags, seconds

frog() {
  emulate -L zsh
  mkdir -p "$FROG_DIR"
  local cmd="$1"

  case "$cmd" in
    list|ls)        _frog_list ;;
    done|clear|rm)  shift; _frog_done "$@" ;;
    help|-h|--help) _frog_help ;;
    "" )            _frog_help ;;
    *)              _frog_add "$@" ;;
  esac
}

# turn a name into a safe, stable filename: lowercase, runs of non-alphanumerics -> single -
_frog_slug() {
  setopt local_options extendedglob
  local s="${(L)1}"
  s="${s//[^a-z0-9]##/-}"   # collapse non-alphanumeric runs to one hyphen
  s="${s##-}"               # trim leading hyphen
  s="${s%%-}"               # trim trailing hyphen
  print -r -- "$s"
}

_frog_add() {
  # parse: everything is the name until -n/--note, then the rest is the note
  local name="" note="" seen_note=0
  while (( $# )); do
    case "$1" in
      -n|--note) seen_note=1; shift ;;
      *) if (( seen_note )); then note+="${note:+ }$1"; else name+="${name:+ }$1"; fi; shift ;;
    esac
  done
  if [[ -z "$name" ]]; then echo "usage: frog <name> [-n <note>]"; return 1; fi

  local slug=$(_frog_slug "$name")
  local file="$FROG_DIR/$slug.frog"

  # random nag delay in [FROG_MIN, FROG_MAX] minutes
  local span=$(( FROG_MAX - FROG_MIN ))
  local mins=$(( FROG_MIN + RANDOM % (span + 1) ))
  local now=$(date +%s)
  local due=$(( now + mins*60 ))

  # store: line1=due epoch, line2=name, line3=note
  print -r -- "$due"  >  "$file"
  print -r -- "$name" >> "$file"
  print -r -- "$note" >> "$file"

  # pick a notifier: terminal-notifier is far more reliable than osascript
  local tn=$(command -v terminal-notifier)

  # detached watcher: wait until due, then nag every 10 min forever until the frog is cleared.
  # wrapped in a subshell so zsh job control doesn't print a "[job] pid" line.
  ( nohup zsh -c "
    while [[ -f '$file' ]] && (( \$(date +%s) < $due )); do sleep 15; done
    while [[ -f '$file' ]]; do
      t=\$(sed -n 2p '$file')
      n=\$(sed -n 3p '$file')
      msg=\"\$t\"; [[ -n \"\$n\" ]] && msg=\"\$t (\$n)\"
      if [[ -n '$tn' ]]; then
        '$tn' -title 'frog: do it now' -message \"\$msg\" -sound Frog
      else
        osascript -e \"display notification \\\"\$msg\\\" with title \\\"frog: do it now\\\" sound name \\\"Frog\\\"\"
      fi
      sleep $FROG_REPEAT
    done
  " >/dev/null 2>&1 & )

  echo "frog set (~${mins}m): $name${note:+  (note: $note)}"
  echo "  clear with: frog done \"$name\""
}

_frog_list() {
  setopt local_options null_glob
  # oldest-first so entry numbers are stable and count up from 1
  local files=("$FROG_DIR"/*.frog(Om))
  if (( ${#files} == 0 )); then echo "no pending frogs"; return 0; fi
  local now=$(date +%s)
  local i=0 f due name note left label
  printf "%-3s  %-9s  %s\n" "#" "TIME LEFT" "FROG"
  for f in "${files[@]}"; do
    (( i++ ))
    due=$(sed -n 1p "$f"); name=$(sed -n 2p "$f"); note=$(sed -n 3p "$f")
    left=$(( due - now ))
    if (( left <= 0 )); then label="DUE NOW"; else label="$(( (left+59)/60 ))m"; fi
    printf "%-3s  %-9s  %s\n" "$i" "$label" "$name${note:+ ($note)}"
  done
}

_frog_done() {
  setopt local_options null_glob
  local arg="$*"
  if [[ "$arg" == "all" ]]; then
    rm -f "$FROG_DIR"/*.frog
    echo "all frogs cleared"
    return 0
  fi
  local target
  # an all-digit arg is treated as a list number first; if it's out of range,
  # fall through and try it as a name (so a frog literally named "2" is reachable)
  if [[ "$arg" == <-> ]]; then
    local files=("$FROG_DIR"/*.frog(Om))
    if (( arg >= 1 && arg <= ${#files} )); then
      target="${files[arg]}"
    fi
  fi
  if [[ -z "$target" && -n "$arg" ]]; then
    target="$FROG_DIR/$(_frog_slug "$arg").frog"
    [[ -f "$target" ]] || { echo "no frog matching \"$arg\""; return 1; }
  elif [[ -z "$target" ]]; then
    # newest pending frog
    local files=("$FROG_DIR"/*.frog(om))
    (( ${#files} )) || { echo "no pending frogs"; return 0; }
    target="${files[1]}"
  fi
  echo "done: $(sed -n 2p "$target")"
  rm -f "$target"
}

_frog_help() {
  cat <<'USAGE'
frog - drop a task you keep putting off, get nagged until it's done.

  frog <name>                 add a frog (random 30-60 min nag timer)
  frog <name> -n <note>       add a frog with a note
  frog list                   list pending frogs with time left
  frog done [name|#|all]      clear newest frog, one by name or list number, or all
  frog help                   show this
USAGE
}
