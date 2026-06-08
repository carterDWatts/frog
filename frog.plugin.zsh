# frog - drop a task you keep putting off, get nagged until it's done.
#
#   frog <thing>                 add a frog (random 30–60 min nag timer)
#   frog <thing> -n <note>       add a frog with an attached note
#   frog list                    list pending frogs + time left on each
#   frog done [id|all]           clear newest frog, a specific id, or all
#   frog help                    show usage

: ${FROG_DIR:=$HOME/.frog}
: ${FROG_MIN:=30}   # earliest nag, minutes
: ${FROG_MAX:=60}   # latest nag, minutes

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

_frog_add() {
  # parse: everything is the "thing" until -n/--note, then the rest is the note
  local thing="" note="" seen_note=0
  while (( $# )); do
    case "$1" in
      -n|--note) seen_note=1; shift ;;
      *) if (( seen_note )); then note+="${note:+ }$1"; else thing+="${thing:+ }$1"; fi; shift ;;
    esac
  done
  if [[ -z "$thing" ]]; then echo "usage: frog <thing> [-n <note>]"; return 1; fi

  # random nag delay in [FROG_MIN, FROG_MAX] minutes
  local span=$(( FROG_MAX - FROG_MIN ))
  local mins=$(( FROG_MIN + RANDOM % (span + 1) ))
  local now=$(date +%s)
  local id="${now}-${RANDOM}"   # unique even for frogs added in the same second
  local due=$(( now + mins*60 ))

  # store: line1=due epoch, line2=thing, line3=note
  print -r -- "$due"   >  "$FROG_DIR/$id.frog"
  print -r -- "$thing" >> "$FROG_DIR/$id.frog"
  print -r -- "$note"  >> "$FROG_DIR/$id.frog"

  # detached watcher: wait until due, then nag every 10 min (max 3) while still pending
  nohup zsh -c "
    while [[ -f '$FROG_DIR/$id.frog' ]] && (( \$(date +%s) < $due )); do sleep 15; done
    for i in 1 2 3; do
      [[ -f '$FROG_DIR/$id.frog' ]] || exit 0
      t=\$(sed -n 2p '$FROG_DIR/$id.frog')
      n=\$(sed -n 3p '$FROG_DIR/$id.frog')
      msg=\"\$t\"; [[ -n \"\$n\" ]] && msg=\"\$t — \$n\"
      osascript -e \"display notification \\\"\$msg\\\" with title \\\"🐸 FROG — do it now\\\" sound name \\\"Frog\\\"\"
      sleep 600
    done
  " >/dev/null 2>&1 &
  disown

  echo "🐸 frog set (~${mins}m): $thing${note:+  [note: $note]}"
  echo "   id $id · clear with: frog done"
}

_frog_list() {
  setopt local_options null_glob
  local files=("$FROG_DIR"/*.frog)
  if (( ${#files} == 0 )); then echo "no pending frogs 🐸"; return 0; fi
  local now=$(date +%s)
  local f id due thing note left label
  printf "%-18s  %-9s  %s\n" "ID" "TIME LEFT" "FROG"
  for f in "${files[@]}"; do
    id=${${f:t}:r}
    due=$(sed -n 1p "$f"); thing=$(sed -n 2p "$f"); note=$(sed -n 3p "$f")
    left=$(( due - now ))
    if (( left <= 0 )); then label="DUE NOW"; else label="$(( (left+59)/60 ))m"; fi
    printf "%-18s  %-9s  %s\n" "$id" "$label" "$thing${note:+ — $note}"
  done
}

_frog_done() {
  setopt local_options null_glob
  local arg="$1"
  if [[ "$arg" == "all" ]]; then
    rm -f "$FROG_DIR"/*.frog
    echo "🐸✅ all frogs cleared"
    return 0
  fi
  local target
  if [[ -n "$arg" ]]; then
    target="$FROG_DIR/$arg.frog"
    [[ -f "$target" ]] || { echo "no frog with id $arg"; return 1; }
  else
    # newest pending frog
    local files=("$FROG_DIR"/*.frog(om))
    (( ${#files} )) || { echo "no pending frogs"; return 0; }
    target="${files[1]}"
  fi
  echo "🐸✅ done: $(sed -n 2p "$target")"
  rm -f "$target"
}

_frog_help() {
  cat <<'USAGE'
frog — capture a short task you must do soon, get nagged until it's done.

  frog <thing>                add a frog (random 30–60 min nag timer)
  frog <thing> -n <note>      add a frog with an attached note
  frog list                   list pending frogs + time left
  frog done [id|all]          clear newest frog, a specific id, or all
  frog help                   show this
USAGE
}
