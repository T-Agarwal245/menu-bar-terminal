import Foundation

/// Installed only in the temporary startup directory; terminal output is never parsed as control data.
enum ShellIntegration {
    static let script = #"""
    zmodload zsh/system || return
    zmodload zsh/parameter || return
    typeset -gi __mbt_fd
    sysopen -w -o cloexec,nonblock -u __mbt_fd -- "$__mbt_root/activity" || return
    typeset -g __mbt_token="${__mbt_root:t}"
    typeset -g __mbt_command=''
    typeset -gi __mbt_sequence=0
    function __mbt_event {
      local kind=$1 result=$2 command=$3 jobs='' state
      if (( ! ${+jobstates} )); then kind=uncertain; fi
      for state in ${(v)jobstates}; do jobs+="$state;"; done
      builtin printf '%s\0' "$__mbt_token" "$kind" "$$" "$result" "$PWD" "$command" "$jobs" >&$__mbt_fd 2>/dev/null
      return 0
    }
    function __mbt_preexec {
      local result=$?
      __mbt_command=$1
      __mbt_event start "$result" "$1"
      builtin printf '\e]133;C\a' >&$__mbt_display_fd
      return 0
    }
    function __mbt_precmd {
      local result=$?
      (( ++__mbt_sequence ))
      __mbt_event "prompt:$__mbt_sequence" "$result" "$__mbt_command"
      builtin printf '\e]133;P;k=i\a\e]777;mbt;%s;%s\a' "$__mbt_token" "$__mbt_sequence" >&$__mbt_display_fd
      __mbt_command=''
      return 0
    }
    # Existing functions and arrays keep their order; do not replace user hooks.
    typeset -ga preexec_functions precmd_functions
    preexec_functions+=(__mbt_preexec)
    precmd_functions+=(__mbt_precmd)
    autoload -Uz add-zle-hook-widget
    function __mbt_input {
      local state=nonempty
      [[ -z $BUFFER && -z $PREBUFFER ]] && state=empty
      __mbt_event "input:$state" 0 ''
    }
    add-zle-hook-widget line-init __mbt_input
    add-zle-hook-widget line-pre-redraw __mbt_input
    # A separate request FIFO keeps draft text out of per-keystroke activity events.
    # Capture happens only before a save, and the nonce prevents stale replies.
    typeset -gi __mbt_request_fd
    if sysopen -rw -o cloexec,nonblock -u __mbt_request_fd -- "$__mbt_root/requests"; then
      function __mbt_capture {
        local request
        IFS= builtin read -r -u $1 request || return 0
        [[ ${#request} == 36 && $request != *[^A-Fa-f0-9-]* ]] || return 0
        (umask 077; builtin printf '%s\0%s\0' "$((${#PREBUFFER} + CURSOR))" "$PREBUFFER$BUFFER" > "$__mbt_root/capture-$request") || return 0
        __mbt_event "capture:$request" 0 ''
      }
      zle -N __mbt_capture
      zle -F -w $__mbt_request_fd __mbt_capture
    fi
    function __mbt_restore {
      local cursor buffer
      if [[ -f $__mbt_root/restore ]]; then
        {
          IFS= builtin read -r -d $'\0' cursor
          IFS= builtin read -r -d $'\0' buffer
        } < "$__mbt_root/restore"
        if [[ $cursor == <-> ]]; then
          BUFFER=$buffer
          CURSOR=$cursor
        fi
        command rm -f -- "$__mbt_root/restore"
      fi
      __mbt_input
    }
    add-zle-hook-widget line-init __mbt_restore
    __mbt_event ready 0 ''
    """#
}

public enum ShellActivity: Equatable, Sendable {
    case starting, idle, running, uncertain
}

public struct CommandRecord: Equatable, Sendable {
    public let text: String
    public let directory: String
    public let exitStatus: Int32
}
