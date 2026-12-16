#!/usr/bin/env bash
# Author: Evan Wise
# Purpose: Run Claude Code inside a dev container ("gloves") with the current
#          directory mounted. Aliased to `claude`. A .devcontainer in the
#          current project (or a parent, up to $HOME) takes priority over the
#          default sandbox in ~/.config/gloves.
#
# Requires docker and mise on the host.
#
# Set GLOVES_OFF=1 to run the host's claude binary instead.
# All arguments are passed through to claude, e.g.:
#   claude --permission-mode auto
#
# Your real ~/.claude and ~/.claude.json are bind-mounted into the container at
# the same paths, so the login, settings and plugins are shared with any local
# install. ~/.gitconfig and ~/.gitconfig-common are mounted too (the devcontainer
# CLI has no read-only mount option), and so is ~/.config/nvim, read-only in the
# default sandbox.
# Note: a container can read the Claude credentials.
#
# The default sandbox can reach the internet but not the LAN. To let it reach
# services on the docker host (as host.docker.internal), list their TCP ports:
#   GLOVES_HOST_PORTS=5432,8000-8100 claude
# The services must listen on the docker bridge or 0.0.0.0, not only 127.0.0.1.
# Each launch reapplies the list, also for sessions sharing the container.
#
# If ~/.config/gloves/token exists (mode 600, not tracked) its contents are
# passed in as GH_TOKEN for the gh CLI and HTTPS git pushes.

set -o errexit
set -o nounset
set -o pipefail

echoerr() {
    echo "$@" 1>&2
}

if [ -n "${GLOVES_OFF:-}" ] || [ -n "${DEVCONTAINER:-}" ]; then
    if ! command -v claude &> /dev/null; then
        echoerr "No local claude installed."
        exit 1
    fi
    exec claude "$@"
fi

for cmd in docker mise; do
    if ! command -v "$cmd" &> /dev/null; then
        echoerr "'$cmd' not found. Install docker and mise (see bin/install.sh)"
        echoerr "(or set GLOVES_OFF=1 to run claude on the host)"
        exit 1
    fi
done

# Run the dev container CLI on Node LTS, whatever version the current project
# pins. -C keeps mise from reading (or installing) the project's tool versions.
# mise installs the CLI and Node LTS here if either is missing.
devcontainer=(mise -C "$HOME" exec node@lts devcontainer-cli@latest -- devcontainer)
if ! "${devcontainer[@]}" --version > /dev/null; then
    echoerr "Could not run the dev container CLI through mise."
    echoerr "(set GLOVES_OFF=1 to run claude on the host)"
    exit 1
fi

mkdir -p "$HOME/.claude"
[ -e "$HOME/.claude.json" ] || echo '{}' > "$HOME/.claude.json"

# Look for an existing dev container config in this directory or a parent.
dir="$PWD"
project=""
while [ "$dir" != "/" ] && [ "$dir" != "$HOME" ]; do
    if [ -f "$dir/.devcontainer/devcontainer.json" ] || [ -f "$dir/.devcontainer.json" ]; then
        project="$dir"
        break
    fi
    dir=$(dirname "$dir")
done

extra_mounts=()

# Git config (identity plus the shared settings it includes).
gitconfig_mounts=()
for f in .gitconfig .gitconfig-common; do
    if [ -f "$HOME/$f" ]; then
        gitconfig_mounts+=(--mount "type=bind,source=$HOME/$f,target=$HOME/$f")
    fi
done
# Neovim config. Plugins install into the container's own ~/.local/share/nvim.
# The default sandbox mounts it read-only from devcontainer.json (the source
# must exist); project containers get a read-write --mount below.
nvim_mounts=()
if [ -n "$project" ]; then
    if [ -d "$HOME/.config/nvim" ]; then
        nvim_mounts+=(--mount "type=bind,source=$HOME/.config/nvim,target=$HOME/.config/nvim")
    fi
else
    mkdir -p "$HOME/.config/nvim"
fi
if [ -n "$project" ]; then
    workspace="$project"
    config_args=()
    echoerr "Using dev container from $project"
else
    workspace="$PWD"
    if top=$(git rev-parse --show-toplevel 2>/dev/null); then
        workspace="$top"
    fi
    config_args=(--config "$HOME/.config/gloves/devcontainer.json")
fi

# For a linked git worktree the shared git dir lives in the main repo, outside
# the workspace; mount it too so git works inside the container.
if common=$(cd "$workspace" && git rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
    case "$common" in
        "$workspace"/*) ;;
        *) extra_mounts+=(--mount "type=bind,source=$common,target=$common") ;;
    esac
fi

up_result=$("${devcontainer[@]}" up --workspace-folder "$workspace" ${config_args[@]+"${config_args[@]}"} \
    --mount "type=bind,source=$HOME/.claude,target=$HOME/.claude" \
    --mount "type=bind,source=$HOME/.claude.json,target=$HOME/.claude.json" \
    ${gitconfig_mounts[@]+"${gitconfig_mounts[@]}"} \
    ${nvim_mounts[@]+"${nvim_mounts[@]}"} \
    ${extra_mounts[@]+"${extra_mounts[@]}"})

# Apply the firewall to the default sandbox before claude starts.
if [ -z "$project" ]; then
    container=$(sed -n 's/.*"containerId":"\([0-9a-f]*\)".*/\1/p' <<< "$up_result")
    if [ -z "$container" ]; then
        echoerr "Could not find the dev container id, not starting without a firewall."
        exit 1
    fi
    docker exec --user root --env "GLOVES_HOST_PORTS=${GLOVES_HOST_PORTS:-}" \
        "$container" /usr/local/bin/init-firewall.sh
fi

dc_exec() {
    "${devcontainer[@]}" exec --workspace-folder "$workspace" ${config_args[@]+"${config_args[@]}"} "$@"
}

# Project containers may use a different user/home than the host. The mounts
# sit at the host paths, so link them into the container user's home.
dc_exec sh -c '
    for f in .claude .claude.json .gitconfig .gitconfig-common; do
        if [ -e "$1/$f" ] && [ ! -e "$HOME/$f" ] && [ "$HOME" != "$1" ]; then
            ln -s "$1/$f" "$HOME/$f" || echo "warning: could not link ~/$f" >&2
        fi
    done
    if [ -d "$1/.config/nvim" ] && [ ! -e "$HOME/.config/nvim" ] && [ "$HOME" != "$1" ]; then
        mkdir -p "$HOME/.config" && ln -s "$1/.config/nvim" "$HOME/.config/nvim" ||
            echo "warning: could not link ~/.config/nvim" >&2
    fi' sh "$HOME"

# Project dev containers may not ship Claude Code; install the native build.
if ! dc_exec sh -c 'PATH="$HOME/.local/bin:$PATH"; command -v claude' &> /dev/null; then
    echoerr "claude not found in the dev container, installing..."
    dc_exec sh -c 'curl -fsSL https://claude.ai/install.sh | bash'
fi

# Optional GitHub access: a fine-grained personal access token scoped to the
# repos you want Claude to touch (Contents + Pull requests read/write). It
# powers the gh CLI and HTTPS git pushes; SSH keys are never exposed.
token_file="$HOME/.config/gloves/token"
env_args=()
if [ -s "$token_file" ]; then
    env_args+=(
        --remote-env "GH_TOKEN=$(tr -d '[:space:]' < "$token_file")"
        --remote-env "GIT_CONFIG_COUNT=2"
        --remote-env "GIT_CONFIG_KEY_0=url.https://github.com/.insteadOf"
        --remote-env "GIT_CONFIG_VALUE_0=git@github.com:"
        --remote-env "GIT_CONFIG_KEY_1=credential.https://github.com.helper"
        --remote-env "GIT_CONFIG_VALUE_1=!gh auth git-credential"
    )
fi

# Run from the directory we were launched in (mounted at the same path).
exec "${devcontainer[@]}" exec --workspace-folder "$workspace" ${config_args[@]+"${config_args[@]}"} \
    ${env_args[@]+"${env_args[@]}"} \
    sh -c 'cd "$1" && shift && PATH="$HOME/.local/bin:$PATH" && exec claude "$@"' sh "$PWD" "$@"
