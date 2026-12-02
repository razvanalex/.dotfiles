# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"

# Make vim mode work with fzf
ZVM_INIT_MODE=sourcing

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
	git
	zsh-autosuggestions
	zsh-vi-mode
	zsh-syntax-highlighting
)

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Local completions (_herdr, ...). Must sit in $fpath before oh-my-zsh runs
# compinit. Regenerate after a herdr update:
#   herdr completion zsh > ~/.dotfiles/common/zsh/.config/zsh/completions/_herdr
fpath=("${XDG_CONFIG_HOME:-$HOME/.config}/zsh/completions" $fpath)

source $ZSH/oh-my-zsh.sh

# User configuration

# GPG: only meaningful with a terminal.
if [[ -t 0 ]]; then
    export GPG_TTY=$(tty)
fi

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
#
# Load the widget
autoload -U edit-command-line
zle -N edit-command-line

edit-command-line-and-execute() {
    zle edit-command-line
    # CURSOR=$#BUFFER # To move the cursor to the end of the line after editing
    zle accept-line # To execute the command after editing
}
zle -N edit-command-line-and-execute

bindkey '^A' vi-beginning-of-line
bindkey '^E' vi-end-of-line
bindkey "^X^E" edit-command-line-and-execute

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias rmv='/usr/bin/rm -i'
if command -v trash-put >/dev/null 2>&1; then
    alias rm='trash-put'
elif command -v trash >/dev/null 2>&1; then
    alias rm='trash'
fi
alias docker=podman

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Load fzf
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# API keys
[[ -f ~/.zsh_secrets ]] && source ~/.zsh_secrets

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
CONDA_ROOT="${CONDA_ROOT:-$HOME/miniconda3}"
__conda_setup="$("$CONDA_ROOT/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$CONDA_ROOT/etc/profile.d/conda.sh" ]; then
        . "$CONDA_ROOT/etc/profile.d/conda.sh"
    else
        # Only on a real install: a missing conda must not leave a dead PATH entry.
        [ -d "$CONDA_ROOT/bin" ] && export PATH="$CONDA_ROOT/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

# For tmux, when closing a session restore to the default one instead of
# closing the terminal
function __trap_exit_tmux() {
    [ $(tmux list-windows | wc -l) -eq 1 ] || return
    [ $(tmux list-panes | wc -l) -eq 1 ] || return

    DEFAULT_SESSION="default"
    [ $(tmux display-message -p '#S' | grep "^${DEFAULT_SESSION}"| wc -l) -eq 0 ] || return
    
    default_session=$(tmux ls | grep -v "(attached)" | cut -d ":" -f 1 | grep "^${DEFAULT_SESSION}" | awk 'NF' | sort | head -n 1)
    [ -n "${default_session}" ] || return

    tmux switch-client -t "${default_session}"
}

if [[ $- == *i* && -n "${TMUX:-}" ]]; then
    trap __trap_exit_tmux EXIT
fi

export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"
[[ -f "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"

export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
    . "$NVM_DIR/nvm.sh" --no-use
    __nvm_alias=$(<"$NVM_DIR/alias/default")
    __nvm_bin=$(ls -d "$NVM_DIR"/versions/node/v${__nvm_alias}*/bin 2>/dev/null | sort -V | tail -1)
    if [ -n "$__nvm_bin" ]; then
        PATH="$__nvm_bin:$PATH"
    else
        nvm use default >/dev/null   # alias is not a plain version: let nvm decide
    fi
    unset __nvm_alias __nvm_bin

    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
fi
