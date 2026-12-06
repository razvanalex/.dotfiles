# Paths
export PATH="${HOME}/.opencode/bin:$PATH"
export PATH="${HOME}/.local/bin:$PATH"

# Duplicated in linux/env for GUI apps and units; keep the two in sync.
if [ -d "/mnt/data/razvanalex-local/huggingface/" ]; then
    export HF_HOME="/mnt/data/razvanalex-local/huggingface/"
fi

# Editor
export VISUAL=nvim
export EDITOR=nvim
export SYSTEMD_EDITOR=nvim

# FZF
export FZF_DEFAULT_COMMAND="rg --hidden --no-ignore --follow --files --no-messages"
export FZF_DEFAULT_OPTS="--color=bg+:#313244,fg+:#cdd6f4,hl+:#f38ba8,border:#b4befe"

# Neovim
export TRANSPARENT=true

# Rust
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# Pip
export PIP_REQUIRE_VIRTUALENV=true
