# .dotfiles

Linux and macOS dotfiles, stowed from one repo laid out as `common/`, `linux/` and `macos/`.

## Quick install

```bash
git clone --recurse-submodules https://github.com/razvanalex/.dotfiles.git ~/.dotfiles
~/.dotfiles/install
```

The installer provisions the components the host needs: with a graphical session it also
installs the desktop, terminal and font packages; in a container or a plain ssh shell it
stops at the shell tools. A plain run only fills gaps — `--update` also upgrades what is
already there.

Prefer not to clone first? The script is pipe-safe and clones the repository itself, so the
one-liner works too. Flags go after `bash -s --`, and `-f`/`-s` keep a failed download from
being executed:

```bash
curl -fsSL https://raw.githubusercontent.com/razvanalex/.dotfiles/main/install | bash -s -- --components core shell mux
```

Stow never overwrites a real file. When one is in the way the run ends with `stow conflicts in 1
package(s)` and exit 1, naming the package — a fresh Ubuntu has its own `.bashrc`, which is the
usual case. Move those files aside, or re-run with `ADOPT=1`: stow then moves them into the repo,
so `git checkout --` whatever you did not mean to change.

## Components

| component | provides |
|---|---|
| `core` | system CLI packages (apt, dnf, or Homebrew on macOS) |
| `shell` | oh-my-zsh, plugins, powerlevel10k |
| `mux` | tmux, TPM, herdr |
| `editor` | neovim (`update_nvim` when present, else the distribution package) |
| `fzf` | fzf from source |
| `desktop` | Wayland/Hyprland packages (Linux only) |
| `terminal` | kitty |
| `fonts` | Nerd fonts |
| `apps` | Flatpaks and snaps (macOS: the casks named in `BREW_CASKS`) |
| `ai` | AI models and services |
| `hardware` | libinput quirks (mouse) and liquidctl driver patches (fan controller) |

```bash
./install --components core shell mux   # explicit selection
./install --without desktop apps        # drop from the detected set
./install --update                      # also upgrade the tools
./install --dotfiles                    # only pull, stow and enable the units
./install --write-config                # remember this host's selection
```

The selection is kept per host in `~/.config/dotfiles/install.conf`; command-line flags
win over it, and it wins over detection. GUI apps belong there too — `BREW_CASKS` on macOS,
with `BREW_APP_DIR` defaulting to `~/Applications` so nothing needs admin rights. Most apps
on a Mac are hand-installed anyway, which brew cannot see, so no cask list ships by default.

Stowing is complete regardless of the components, because config files are inert and the
binaries are what differ between machines. `~/.local/bin` is stowed without folding: other
installers drop their own shims there.

Systemd user units ship in `linux/systemd`, and stowing only links them — so the installer
also enables every unit the repository ships and starts the ones a session needs (bar applets,
clipboard, shell, locker) when a graphical session is present. A unit this host masked stays
masked. Units the host owns are not in the repository: the security checks, and `t3code`'s
unit, which the app rewrites on every update with a new runtime path.

`linux/ai`, `linux/libinput` and `linux/liquidctl` are payloads rather than stow packages:
the first is provisioned by the `ai` component, the other two by `hardware`, because their
files belong in `/etc` or behind a driver patch rather than in `$HOME`.

## Manual installation

```bash
git clone --recurse-submodules https://github.com/razvanalex/.dotfiles.git
cd .dotfiles
stow -d common -t ~ herdr kitty tmux zsh
stow --no-folding -d common -t ~ bin
stow -d linux  -t ~ bash hypr quickshell systemd    # linux only
```

Each group is its own stow root. You still need a Nerd Font and the system packages.

Neovim here is the `/opt` release build driven by `update_nvim`, not the package of the
same name: the package would install a second binary that the `/usr/local/bin` one shadows.

## Local configs

Use `.profile` or `.zprofile` to set local environment variables.
