# path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# history
export HISTSIZE=10000
export SAVEHIST=10000
export HISTFILE="$HOME/.zsh_history"
export HIST_STAMPS="yyyy-mm-dd"

# locales
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export LANGUAGE=en_US.UTF-8

# config directory
export XDG_CONFIG_HOME="$HOME/.config"

# preferred editor for local and remote sessions
export EDITOR='vim'

# theme (https://github.com/ohmyzsh/ohmyzsh/wiki/Themes)
ZSH_THEME="kevin-de-benedetti" # gnzh

# plugins
plugins=(
  aliases
  brew
  colored-man-pages
  direnv
  docker
  docker-compose
  gh
  git
  gitignore
  rsync
  sudo
)

# proto (https://moonrepo.dev/proto) — toolchain version manager
# PROTO_HOME/shims: intercepts tool invocations to dispatch the pinned version
# PROTO_HOME/bin:   makes the proto CLI itself available
export PROTO_HOME="$HOME/.proto"
export PATH="$PROTO_HOME/shims:$PROTO_HOME/bin:$PATH"

# user-local binaries (pipx, uv, etc.)
export PATH="$HOME/.local/bin:$PATH"

# brew settings
# Homebrew is not on the default PATH on Apple Silicon (/opt/homebrew).
if ! type brew &>/dev/null; then
  for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$_brew" ]]; then eval "$("$_brew" shellenv)"; break; fi
  done
  unset _brew
fi
if type brew &>/dev/null; then
  # brew shellenv exports HOMEBREW_PREFIX; ask brew (a Ruby process) only when
  # it was put on PATH another way.
  : "${HOMEBREW_PREFIX:=$(brew --prefix)}"

  # configure brew fpath
  FPATH="$HOMEBREW_PREFIX/share/zsh/site-functions:${FPATH}"

  # aliases
  alias bcu="brew outdated --cask --greedy | awk '{print \$1}' | xargs brew reinstall --cask"

  # use homebrew packages instead of default system packages (supports both Intel /usr/local and ARM /opt/homebrew)
  export PATH="$HOMEBREW_PREFIX/bin:$HOMEBREW_PREFIX/sbin:$PATH"

  # lesspipe.sh
  [[ -x "$HOMEBREW_PREFIX/bin/lesspipe.sh" ]] && export LESSOPEN="|$HOMEBREW_PREFIX/bin/lesspipe.sh %s"
fi

# add common completion
export COMPLETION_DIR=$HOME/.oh-my-zsh/completions
# zsh-completions, once `init.sh -c` cloned it (before compinit, run by oh-my-zsh)
[[ -d ${ZSH_CUSTOM:-${ZSH:-~/.oh-my-zsh}/custom}/plugins/zsh-completions/src ]] && fpath+=(${ZSH_CUSTOM:-${ZSH:-~/.oh-my-zsh}/custom}/plugins/zsh-completions/src)

# fzf key bindings and completion (CTRL-T, CTRL-R, ALT-C). Added here, once
# PATH is complete, and only where fzf is installed: without it the plugin
# prints an error at every shell start.
(( $+commands[fzf] )) && plugins+=(fzf)

source $ZSH/oh-my-zsh.sh

# Starship prompt (config/starship/starship.toml), in place of the oh-my-zsh
# theme above, which stays where starship is not installed.
(( $+commands[starship] )) && eval "$(starship init zsh)"

# aliases
(( $+commands[gsed] )) && alias sed=gsed
alias cs="cheat_glow"
alias dc="docker compose"
alias dcu="docker compose up -d"
alias dcd="docker compose down"
alias dcl="docker compose logs -f"
alias docker-nuke='docker stop $(docker ps -aq) 2>/dev/null; \
  docker rm -f $(docker ps -aq) 2>/dev/null; \
  docker rmi -f $(docker images -aq) 2>/dev/null; \
  docker volume rm $(docker volume ls -q) 2>/dev/null; \
  docker network prune -f; \
  docker system prune -af --volumes'
alias dsp="docker system prune -a -f"
alias dvp="docker volume prune -a -f"
alias hs="history | grep"
alias hsi="history | grep -i"
alias k="kubectl"
alias kc="kubectx"
alias kcert="kubectl-cert_manager"
alias kcnpg="kubectl-cnpg"
alias kd="kubectl delete"
alias kdesc="kubectl describe"
alias kdfpv="kubectl-df_pv"
alias ke="kubectl exec"
alias kexp="kubectl explain"
alias kescape="kubectl-kubescape"
alias kg="kubectl get"
alias kgpw="watch 'kubectl get pod'"
alias kgr="kubectl get pod -o custom-columns='NAME:.metadata.name,CPU_REQ:spec.containers[].resources.requests.cpu,CPU_LIM:spec.containers[].resources.limits.cpu,MEM_REQ:spec.containers[].resources.requests.memory,MEM_LIM:spec.containers[].resources.limits.memory'"
alias kkrew="kubectl-krew"
alias kktop="kubectl-ktop"
alias kkyverno="kubectl-kyverno"
alias kl="kubectl logs"
alias kn="kubens"
alias kneat="kubectl-neat"
alias kstern="kubectl-stern"
alias kvs="kubectl-view_secret"
alias lad="lazydocker"
alias lag="lazygit"
alias pubip="dig +short txt ch whoami.cloudflare @1.0.0.1 | tr -d '\"'"
alias vup="vpn up"
alias vdown="vpn down"
alias vpns="vpn status"

if [ "$(uname)" = "Darwin" ]; then
  # intel/arm switch aliases for osx
  alias arm="env /usr/bin/arch -arm64 /bin/zsh --login"
  alias intel="env /usr/bin/arch -x86_64 /bin/zsh --login"
  alias gs="git status"
fi

# load custom env vars
[ -f "$HOME/.config/dotfiles/env.sh" ] && source "$HOME/.config/dotfiles/env.sh"

# utility functions
[ -f "$HOME/.config/dotfiles/functions.sh" ] && source "$HOME/.config/dotfiles/functions.sh"
[ -f "$HOME/.config/dotfiles/functions-completion.sh" ] && source "$HOME/.config/dotfiles/functions-completion.sh"
[ -f "$HOME/.config/dotfiles/functions-dso.sh" ] && source "$HOME/.config/dotfiles/functions-dso.sh"

# tldr++: the pages of the running OS
case "$(uname)" in
  Darwin) export TLDR_OS=osx ;;
  *) export TLDR_OS=linux ;;
esac

# cheat
export CHEAT_USE_FZF=true

# Local overrides — machine-specific config, not tracked by git
# Place aliases, exports, functions, path additions, etc. in these files.
[ -f "$HOME/.config/dotfiles/env.local.sh" ] && source "$HOME/.config/dotfiles/env.local.sh"
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
