# GitLab CI Local completions
###-begin-gitlab-ci-local-completions-###
_gitlab-ci-local_yargs_completions() {
    local cur_word args type_list
    cur_word="${COMP_WORDS[COMP_CWORD]}"
    args=("${COMP_WORDS[@]}")
    type_list=$(gitlab-ci-local --get-yargs-completions "${args[@]}")
    COMPREPLY=( $(compgen -W "${type_list}" -- "${cur_word}") )
    if [ ${#COMPREPLY[@]} -eq 0 ]; then
      COMPREPLY=()
    fi
    return 0
}
complete -o bashdefault -o default -F _gitlab-ci-local_yargs_completions gitlab-ci-local
###-end-gitlab-ci-local-completions-###

# Use 1Password SSH agent (if available)
[[ -S ~/.1password/agent.sock ]] && export SSH_AUTH_SOCK=~/.1password/agent.sock

# Set GOPATH
export GOPATH=$HOME/go

# Set WIN_IP from resolv.conf
export WIN_IP=$(awk '/nameserver / {print $2; exit}' /etc/resolv.conf)

export BUN_INSTALL="$HOME/.bun"
export PNPM_HOME="$HOME/.local/share/pnpm"

# PATH helpers (dedupe-safe).
# path_prepend DIR...: move each existing DIR to the front of PATH, in the
# given order (first argument ends up first). Missing directories are skipped,
# and every DIR ends up in PATH only once.
path_prepend() {
  local dir entry result="" _noglob=0
  for dir in "$@"; do
    [ -d "$dir" ] || continue
    result="${result:+$result:}$dir"
  done
  case $- in *f*) _noglob=1 ;; esac
  set -f
  local IFS=:
  for entry in $PATH; do
    case ":$result:" in
      *":$entry:"*) ;;
      *) result="${result:+$result:}$entry" ;;
    esac
  done
  [ "$_noglob" -eq 1 ] || set +f
  [ -n "$result" ] && PATH="${result%:}"
  export PATH
}

# Add custom paths to PATH
paths_to_add=(
  "$HOME/.local/bin"
  "$PNPM_HOME/bin"
  "$HOME/.pulumi/bin"
  "${KREW_ROOT:-$HOME/.krew}/bin"
  "$HOME/.linkerd2/bin"
  "/usr/local/go/bin"
  "$GOPATH/bin"
  "$HOME/.cargo/bin"
  "/snap/bin"
  "$HOME/.dotfiles/bin"
  "$BUN_INSTALL/bin"
)
for path in "${paths_to_add[@]}"; do
  if [[ ":$PATH:" != *":$path:"* ]]; then
    export PATH="$PATH:$path"
  fi
done

# Homebrew
if [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv bash)"
fi

# Ensure /usr/local/bin takes precedence over Homebrew
path_prepend /usr/local/bin


# Configure no_proxy for Kubernetes
if [[ ":$no_proxy:" != *":kubernetes.docker.internal:"* ]]; then
  export no_proxy="$no_proxy,kubernetes.docker.internal"
fi

# Disable update prompts
export DISABLE_UPDATE_PROMPT=true

# Set DISPLAY for WSL X11
# --- WSL-only DISPLAY setup (safe with/without WSLg) ---
is_wsl() {
  # True if running under WSL1/WSL2
  grep -qiE 'microsoft|wsl' /proc/sys/kernel/osrelease 2>/dev/null
}

if is_wsl; then
  # Don’t override when using ssh -X/-Y inside WSL
  if [ -z "$SSH_CONNECTION" ]; then
    # If WSLg is present, DISPLAY/WAYLAND are already set correctly
    if [ -d /mnt/wslg ] || [ -n "$WAYLAND_DISPLAY" ]; then
      : # do nothing – WSLg handles DISPLAY/Wayland
    else
      # Legacy X server on Windows (VcXsrv/X410/etc.)
      host_ip="$(awk '/^nameserver /{print $2; exit}' /etc/resolv.conf 2>/dev/null)"
      if [ -n "$host_ip" ] && { [ -z "$DISPLAY" ] || echo "$DISPLAY" | grep -qE '^(|127\.)'; }; then
        export DISPLAY="${host_ip}:0"
        # Optional: helps some OpenGL-on-WSL1 setups
        export LIBGL_ALWAYS_INDIRECT=1
      fi
    fi
  fi
fi
# --- end WSL-only block ---


# Source FZF
source ~/.fzf.bash

# Initialize NVM (Node Version Manager)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" # This loads nvm
[ -s "$NVM_DIR/nvm.sh" ] && nvm use default --silent 2>/dev/null # Use default version

# Export private GitLab settings
export GOPRIVATE=gitlab-ncsa.ubisoft.org

# Set GPG_TTY
export GPG_TTY=$(tty)

# Source user-defined aliases
source ~/.bash_aliases

# Initialize direnv (auto-load .envrc on cd)
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook bash)"
fi

# Initialize Starship prompt (only in interactive, real terminals)
if [[ $- == *i* ]] && [[ -t 1 ]] && [[ "${TERM:-}" != "dumb" ]]; then
  eval "$(starship init bash)"
fi

export PYTHONUTF8=1
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion


# BEGIN ANSIBLE MANAGED BLOCK
# Created by markosamuli.gcloud Ansible role
if [ -d "$HOME/google-cloud-sdk" ]; then
  export CLOUDSDK_ROOT_DIR="$HOME/google-cloud-sdk"
  # Update PATH for the Google Cloud SDK.
  source $CLOUDSDK_ROOT_DIR/path.bash.inc
  # Enable bash completion for gcloud.
  source $CLOUDSDK_ROOT_DIR/completion.bash.inc
fi
# END ANSIBLE MANAGED BLOCK

# GVM — use $HOME so this works for any user (root, paul, etc.)
# GVM scripts reference ZSH_VERSION, GVM_NO_GIT_BAK, gvm_go_name, and
# GVM_DEBUG without defaults, so we must guard all of them and temporarily
# disable nounset (-u) around the source since we can't patch every file.
if [[ -s "$HOME/.gvm/scripts/gvm" ]]; then
  export GVM_DEBUG="${GVM_DEBUG:-}"
  export GVM_NO_GIT_BAK="${GVM_NO_GIT_BAK:-}"
  # gvm's scripts/function/_bash_pseudo_hash uses $HEXDUMP_PATH (and friends)
  # without sourcing scripts/function/tools, so on every cd it tries to run
  # the literal `-e` as a command and floods stderr with
  # `-e: command not found`. Pre-export the paths to silence it.
  export LS_PATH="${LS_PATH:-$(command -v ls)}"
  export TR_PATH="${TR_PATH:-$(command -v tr)}"
  export SED_PATH="${SED_PATH:-$(command -v sed)}"
  export GREP_PATH="${GREP_PATH:-$(command -v grep)}"
  export EGREP_PATH="${EGREP_PATH:-$(command -v egrep)}"
  export SORT_PATH="${SORT_PATH:-$(command -v sort)}"
  export HEAD_PATH="${HEAD_PATH:-$(command -v head)}"
  export HEXDUMP_PATH="${HEXDUMP_PATH:-$(command -v hexdump)}"
  _gvm_prev_opts="$(set +o)"; set +u
  source "$HOME/.gvm/scripts/gvm"
  eval "$_gvm_prev_opts"; unset _gvm_prev_opts
fi


# Added by Antigravity CLI installer
path_prepend "$HOME/.local/bin"

# opencode
path_prepend "$HOME/.opencode/bin"

# Final PATH pass, after every other PATH mutation above.
# Sun installs Go upgrade-in-place at /usr/local/go (my-ansible-role-go:
# go_install_root=/usr/local) and Starship at /usr/local/bin/starship
# (my-ansible-role-dev-tools: starship_install_path). Put the managed Go ahead
# of any stale /etc/profile.d file (e.g. golang.sh) that pins an old GOROOT,
# and drop repeated PATH entries.
path_prepend /usr/local/go/bin
if [ -x /usr/local/go/bin/go ]; then
  export GOROOT=/usr/local/go
fi

# Prefer Sun-managed Starship over an older copy in ~/.local/bin. Done with a
# function, not by reordering PATH, because ~/.local/bin also holds tools
# (devbox, just, nsc) that would otherwise be shadowed by /usr/local/bin.
if [ -x /usr/local/bin/starship ]; then
  starship() {
    /usr/local/bin/starship "$@"
  }
  # Export so scripts run from this shell (bash -c) see the managed Starship too.
  export -f starship
fi
