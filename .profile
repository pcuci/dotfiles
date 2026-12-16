# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists.
# see /usr/share/doc/bash/examples/startup-files for examples.
# the files are located in the bash-doc package.

# the default umask is set in /etc/profile; for setting the umask
# for ssh logins, install and configure the libpam-umask package.
#umask 022

# if running bash
if [ -n "$BASH_VERSION" ]; then
    # include .bashrc if it exists
    if [ -f "$HOME/.bashrc" ]; then
        . "$HOME/.bashrc"
    fi
fi

# User bins, in priority order (dedupe-safe; missing dirs are skipped).
# Cargo/Rust is needed for git hooks and non-interactive shells.
if [ -n "$BASH_VERSION" ]; then
  path_prepend "$HOME/bin" "$HOME/.local/bin" "$HOME/.cargo/bin"
else
  # POSIX sh has no path_prepend (it lives in .bashrc).
  for _p in "$HOME/bin" "$HOME/.local/bin" "$HOME/.cargo/bin"; do
    if [ -d "$_p" ]; then
      case ":$PATH:" in *":$_p:"*) ;; *) PATH="$_p:$PATH" ;; esac
    fi
  done
  unset _p
fi

# Only auto-launch Byobu on SSH logins, and not if we're already inside tmux
if [[ -n "$SSH_CONNECTION" && -z "$TMUX" ]]; then
  byobu_sourced=1 . /usr/bin/byobu-launch 2>/dev/null || true
fi

if [ -n "$DISPLAY" ] && printf %s "$DISPLAY" | grep -qE '^127\.'; then export DISPLAY=:0; fi
[ -z "$XAUTHORITY" ] && export XAUTHORITY="$HOME/.Xauthority"

# Re-run the final PATH pass from .bashrc: the prepends above run after
# .bashrc in login shells.
if [ -n "$BASH_VERSION" ]; then
  path_prepend /usr/local/go/bin
fi
if [ -x /usr/local/go/bin/go ]; then
  export GOROOT=/usr/local/go
fi
