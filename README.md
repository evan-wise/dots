# dots

Another exceptionally unremarkable dotfile repository.

This basically just exists for my own sanity, but if you see anything useful
feel free to steal it. I stole most of this stuff. Also, if you see anything
obviously or obscurely stupid, please let me know. Use at your own risk.

## Installation

Before installing, make sure your environment at least has bash, curl and git.

### Scripted Install

You can run the bootstrap script using the following command, but beware, it
will overwrite local versions of your dotfiles so back these up beforehand.

```bash
curl -s https://raw.githubusercontent.com/evan-wise/dots/main/bin/bootstrap.sh | bash
```

After creating the local copy of the repo with the bootstrap script, you can
interact with it using the `.git` alias.

To attempt to install system packages you can now run the install script by
typing `install.sh`. This script requires elevated permissions to install
packages using your operating system's package manager. It supports Arch,
Debian/Ubuntu and macOS. On Debian/Ubuntu and macOS, install
[Homebrew](https://brew.sh) first.

### Other Operating Systems

I haven't tested this on any other operating systems. Have fun!

## Contents

The repo stores the exact layout of the dotfiles which will go in the user's
`$HOME` directory. This greatly simplifies management and allows new files to
be added seamlessly. The setup, an alias and a bare repo with a work tree in a
different location, is based on
[this article](https://www.atlassian.com/git/tutorials/dotfiles).

### Dotfiles

- `.bash_profile`: login profile for bash shell.
- `.bashrc`: config file for bash shell.
- `.zprofile`: login profile for zsh shell.
- `.zshrc`: config file for zsh shell.
- `.gitconfig-common`: shared git configuration, included by `.gitconfig`.
- `.gitignore`: ignore rules for this repo, which keep local state in `$HOME`
  out of it.
- `.tmux.conf`: config file for tmux terminal multiplexer.
- `.wezterm.lua`: config file for WezTerm terminal emulator.
- `.config/nvim/init.lua`: entry point for NeoVim configuration.
- `.config/nvim/lua/plugins/`: split plugin configs loaded by `lazy.nvim`.
  - `core.lua`: colorscheme, treesitter, telescope, and editing plugins.
  - `completions.lua`: LSP, snippets, and completion plugins.
  - `experimental.lua`: optional plugins that can be toggled (nvim-tree,
    neotest).
- `.config/nvim/lua/util.lua`: helper functions used by `init.lua`.
- `.config/hypr/hyprland.lua`: Hyprland compositor configuration.
- `.config/hypr/hyprlock.conf`: lock screen configuration for hyprlock.
- `.config/hypr/hypridle.conf`: idle daemon configuration for hypridle.
- `.config/waybar/config.jsonc`: waybar status bar layout and modules.
- `.config/waybar/style.css`: waybar status bar styling.
- `.config/dunst/dunstrc`: dunst notification daemon configuration.
- `.config/greetd/config.toml`: greetd login manager configuration.
- `.config/systemd/user/`: user systemd service and socket units for
  PipeWire, Bluetooth, Dropbox, dunst, flameshot, shades, hypridle, udiskie,
  waybar, hyprpolkitagent and gnome-keyring, plus the Hyprland session target.
- `.config/tlp/99-custom.conf`: TLP power management settings, copied to
  `/etc/tlp.d/` by `install.sh`.
- `.config/power-brightness/`: udev rule, systemd unit and script that adjust
  screen / keyboard brightness when the AC adapter changes; copied to system
  locations by `install.sh`.
- `.config/gloves/`: Dockerfile, dev container config and firewall script for
  the Claude Code sandbox (see `bin/gloves.sh`). The firewall leaves the
  internet open and blocks the LAN (DNS excepted) and the docker host, except
  for TCP ports listed in `GLOVES_HOST_PORTS` (e.g. `5432,8000-8100`). Reach
  those at `host.docker.internal`; the services must listen on the docker bridge
  or `0.0.0.0`, not only `127.0.0.1`.
- `.claude/settings.json`: Claude Code settings.
- `.claude/statusline-command.sh`: script for Claude Code status line.

### Directories

- `src/shades`: Rust source for `shades`, an animated shader wallpaper renderer
  (Wayland layer-shell + OpenGL ES) that replaces hyprpaper. Shadertoy-style
  fragment shaders live in `src/shades/shaders/` (flow, waves, metaballs,
  truchet, voronoi, stars) and share the Gruvbox palette and noise helpers in
  `src/shades/src/common.glsl`, so they stay color-harmonized. `shades` crossfades
  through all of them (every 15 minutes, set in `shades.service`) and manages
  power itself: 60 fps on AC, throttled to 20 fps on battery (`--battery pause`
  freezes it instead) and paused while hyprlock runs. It reads
  `/sys/class/power_supply` and listens for kernel uevents, so changes are
  noticed immediately.
- `.tmux/plugins`: directory for storing tmux plugins.
- `src`: directory for storing user authored source code and local copies of public repos.

### Scripts

- `bin/bootstrap.sh`: clones the bare repo and checks out dotfiles into `$HOME`.
- `bin/install.sh`: installs system packages via `pacman`/`paru` (Arch), `apt`
  and `brew` (Debian/Ubuntu) or `brew` (macOS).
- `bin/build-shades.sh`: builds `src/shades` with cargo and installs the binary
  as `bin/shades` (git-ignored).
- `bin/backup.sh`: backs up KeePass and Logs from Dropbox to `~/backup`.
- `bin/gloves.sh`: runs Claude Code in a sandboxed dev container with the
  current directory mounted (aliased to `claude`; set `GLOVES_OFF=1` to run the
  host binary). A project's own dev container config, if found, is used instead
  of the default sandbox. Requires docker and mise. The dev container CLI is a
  mise tool that always runs on Node LTS, whatever version the current project
  pins. To allow `gh` and `git push` inside the sandbox, put a fine-grained
  GitHub token (limited to chosen repos; Contents and Pull requests read/write)
  in `~/.config/gloves/token` (`chmod 600`); it is passed in as `GH_TOKEN` and
  `git@github.com:` remotes are rewritten to HTTPS.
- `bin/tmux-bell-focus.sh`: tmux bell hook that focuses the window that rang.

### tmux plugins

- [`tpm`][tpm]: plugin manager for tmux, manages other plugins below.
- [`tmux-sensible`][tmux-sensible]: sensible defaults for tmux.
- [`tmux-resurrect`][tmux-resurrect]: allows saving and restoring tmux sessions.

### NeoVim plugins

- [`lazy.nvim`][lazy.nvim]: plugin manager for NeoVim, manages other plugins below.
- [`ellisonleao/gruvbox.nvim`][gruvbox.nvim]: Gruvbox colorscheme for NeoVim.
- [`folke/lazydev.nvim`][lazydev.nvim]: types and completions for NeoVim config files.
- [`Bilal2453/luvit-meta`][luvit-meta]: types for `vim.uv`.
- [`telescope.nvim`][telescope.nvim]: fuzzy file finder.
- [`telescope-fzf-native`][telescope-fzf-native]: fast C implementation of fzf.
- [`nvim-treesitter`][nvim-treesitter]: parser based syntax highlighting.
- [`LuaSnip`][LuaSnip]: snippet engine, used by `nvim-cmp` and required for some LSPs.
- [`nvim-cmp`][nvim-cmp]: completion plugin for NeoVim.
- [`nvim-lspconfig`][nvim-lspconfig]: common configurations for LSPs.
- [`cmp-nvim-lsp`][cmp-nvim-lsp]: `nvim-cmp` source for LSPs.
- [`nvim-surround`][nvim-surround]: insert / modify / delete surrounding characters and tags.
- [`Comment.nvim`][Comments.nvim]: easily add and remove line and block comments.
- [`nvim-highlight-colors`][nvim-highlight-colors]: inline color previews in the editor.
- [`neotest`][neotest]: test runner framework with adapters for Python, Jest, and Vitest.

The following plugins are configured in `experimental.lua` and disabled by default:

- [`nvim-tree`][nvim-tree]: filesystem tree viewer.

### Other

- `LICENSE.txt`: License for this repository.

- `README.md`: this file.

## Removal

This is manual. If I am exactly the right amount of lazy I will add options to
the setup scripts to do this automatically.

## TODO

- [ ] Consider scripts to manage theming.

<!-- References -->

[tpm]: https://github.com/tmux-plugins/tpm
[tmux-sensible]: https://github.com/tmux-plugins/tmux-sensible
[tmux-resurrect]: https://github.com/tmux-plugins/tmux-resurrect
[lazy.nvim]: https://github.com/folke/lazy.nvim
[gruvbox.nvim]: https://github.com/ellisonleao/gruvbox.nvim
[lazydev.nvim]: https://github.com/folke/lazydev.nvim
[luvit-meta]: https://github.com/Bilal2453/luvit-meta
[telescope.nvim]: https://github.com/nvim-telescope/telescope.nvim
[telescope-fzf-native]: https://github.com/nvim-telescope/telescope-fzf-native.nvim
[nvim-treesitter]: https://github.com/nvim-treesitter/nvim-treesitter
[LuaSnip]: https://github.com/L3MON4D3/LuaSnip
[nvim-cmp]: https://github.com/hrsh7th/nvim-cmp
[nvim-lspconfig]: https://github.com/neovim/nvim-lspconfig
[cmp-nvim-lsp]: https://github.com/hrsh7th/cmp-nvim-lsp
[nvim-surround]: https://github.com/kylechui/nvim-surround
[Comments.nvim]: https://github.com/numToStr/Comment.nvim
[nvim-highlight-colors]: https://github.com/brenoprata10/nvim-highlight-colors
[neotest]: https://github.com/nvim-neotest/neotest
[nvim-tree]: https://github.com/nvim-tree/nvim-tree.lua

