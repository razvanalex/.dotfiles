if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="powerlevel10k/powerlevel10k"

ZVM_INIT_MODE=sourcing

plugins=(
	git
	zsh-autosuggestions
	zsh-vi-mode
	zsh-syntax-highlighting
)

[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

fpath=("${XDG_CONFIG_HOME:-$HOME/.config}/zsh/completions" $fpath)

source $ZSH/oh-my-zsh.sh

if [[ -t 0 ]]; then
    export GPG_TTY=$(tty)
fi

autoload -U edit-command-line
zle -N edit-command-line

edit-command-line-and-execute() {
    zle edit-command-line
    zle accept-line # To execute the command after editing
}
zle -N edit-command-line-and-execute

bindkey '^A' vi-beginning-of-line
bindkey '^E' vi-end-of-line
bindkey "^X^E" edit-command-line-and-execute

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

alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

[[ -f ~/.zsh_secrets ]] && source ~/.zsh_secrets

CONDA_ROOT="${CONDA_ROOT:-$HOME/miniconda3}"
__conda_setup="$("$CONDA_ROOT/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$CONDA_ROOT/etc/profile.d/conda.sh" ]; then
        . "$CONDA_ROOT/etc/profile.d/conda.sh"
    else
        [ -d "$CONDA_ROOT/bin" ] && export PATH="$CONDA_ROOT/bin:$PATH"
    fi
fi
unset __conda_setup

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
