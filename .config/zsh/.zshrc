autoload -U colors && colors

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
    source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export LANG=en_US.UTF-8
export DEFAULT_AI_CLI="claude"

# Configs
source $ZDOTDIR/config/options.zsh
source $ZDOTDIR/config/aliases.zsh
if [[ -f $ZDOTDIR/config/custom.zsh ]]; then
    source $ZDOTDIR/config/custom.zsh
fi

# tmux messes up LS colors, reset to default
[[ ! -z $TMUX ]] && unset LS_COLORS

# Completions
if type brew &>/dev/null; then
    FPATH=$HOMEBREW_PREFIX/share/zsh-completions:$FPATH
fi

# Site functions
fpath=("$HOME/.local/share/zsh/site-functions" $fpath)

# History
HISTFILE=$ZDOTDIR/.zsh_history
HISTSIZE=1100000000
SAVEHIST=1000000000
bindkey "^[[A" history-search-backward
bindkey "^[[B" history-search-forward

# Disable the highlighting of text pasted into the terminal.
zle_highlight=('paste:none')

autoload -U +X compinit
# zstyle ':completion:*' menu select
# zmodload zsh/complist
compinit
# _comp_options+=(globdots)
# bindkey '^[[Z' reverse-menu-complete # Accept S-Tab to cycle backwards between completion items

# disable sort when completing `git checkout`
zstyle ':completion:*:git-checkout:*' sort false
# set descriptions format to enable group support
zstyle ':completion:*:descriptions' format '[%d]'
# force zsh not to show completion menu, which allows fzf-tab to capture the unambiguous prefix
zstyle ':completion:*' menu no
# preview directory's content with eza when completing cd
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath'
# custom fzf flags
zstyle ':fzf-tab:*' fzf-flags --color=fg:1,fg+:2 --bind=tab:accept
# To make fzf-tab follow FZF_DEFAULT_OPTS.
# NOTE: This may lead to unexpected behavior since some flags break this plugin. See Aloxaf/fzf-tab#455.
zstyle ':fzf-tab:*' use-fzf-default-opts yes
# switch group using `<` and `>`
zstyle ':fzf-tab:*' switch-group '<' '>'

# # Use vim keys in tab complete menu (2nd tab press):
# bindkey -M menuselect 'h' vi-backward-char
# bindkey -M menuselect 'k' vi-up-line-or-history
# bindkey -M menuselect 'l' vi-forward-char
# bindkey -M menuselect 'j' vi-down-line-or-history

# By default backspace (^?) is bound to `vi-backward-delete-char`
# we want it to have the same bahvior as vim/nvim (i.e. backspace=del)
# without the below we will get stuck unable to backspace after Esc-k-A
bindkey -v '^?' backward-delete-char

# Better searching in vi command mode
bindkey -M vicmd '/' history-incremental-search-forward
bindkey -M vicmd '?' history-incremental-search-backward
bindkey -M vicmd '^r' history-incremental-search-backward
bindkey -M viins '^r' history-incremental-search-backward

# Start tmux-sessionizer:
# Terminal binds cmd+s to Ctrl-f+s. This binds Ctrl-f+s to `s<CR>` which is an
# alias for tmux-sessionizer)
bindkey -s "^FS" "s\n"

source $HOMEBREW_PREFIX/share/powerlevel10k/powerlevel10k.zsh-theme

# To customize prompt, run `p10k configure` or edit ~/.config/zsh//.p10k.zsh.
if [[ -f $ZDOTDIR/.p10k.zsh ]]; then
    source $ZDOTDIR/.p10k.zsh
fi

# Load bun
if [[ -s "$HOME/.config/bun/_bun" ]]; then
    source "$HOME/.config/bun/_bun"
fi

# Load rust
if [[ -s "$XDG_CONFIG_HOME/rust/.cargo/env" ]]; then
    source "$XDG_CONFIG_HOME/rust/.cargo/env"
fi

# pnpm global binaries (`pnpm add -g` refuses to run if this isn't on PATH)
export PNPM_HOME="$HOME/Library/pnpm"
path=("$PNPM_HOME/bin" $path)

source $HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# Zoxide
eval "$(zoxide init zsh)"

# Fzf
# source $ZDOTDIR/fzf
source <(fzf --zsh) # $ZDOTDIR/fzf already does the same as this line

# Edit command line in vim
autoload -U edit-command-line
zle -N edit-command-line
bindkey "^X^E" edit-command-line

# autoload -U compinit; compinit
source $HOMEBREW_PREFIX/share/fzf-tab/fzf-tab.zsh

# Use fzf for history search
# bindkey '^R' fzf-history-widget

# Loading syntax highlighting last on purpose
source $HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Load nvm if present
if [ -s "$NVM_DIR/nvm.sh" ]; then
    source "$NVM_DIR/nvm.sh"
fi

# Functions
source $ZDOTDIR/functions

# bun completions
[ -s "/Users/gonzalo.stoll/.dotfiles/.config/bun/_bun" ] && source "/Users/gonzalo.stoll/.dotfiles/.config/bun/_bun"

# ccmux
eval "$(ccmux completion zsh)"

# Rex completes commands but not session names, so `rex kill <tab>` lists them here.
# Loading _rex up front keeps its autoload stub from re-registering itself over the wrapper.
if command -v rex &>/dev/null; then
    eval "$(rex completion zsh)"
    _rex_with_sessions() {
        if [[ ${words[2]} == kill ]] && (( CURRENT > 2 )); then
            local -a sessions
            local IFS=$'\n'
            sessions=($(rex ls --json 2>/dev/null | jq -r '.sessions[].label'))
            compadd -a sessions
        else
            _rex
        fi
    }
    compdef _rex_with_sessions rex
fi

# Keeps ~/.config/rex/session_watcher.lua running, which records the sessions
# Rex shows for its last_session action. It exits with the Rex server, and the
# next Rex shell starts it again. lockf lets only one run, so the shells Rex
# opens at once on startup don't start several
if [[ -n $REX_SESSION ]]; then
    (lockf -s -t 0 ~/.local/state/rex-session-watcher.lock \
        rex --autostart=false do --all ~/.config/rex/session_watcher.lua \
        </dev/null >/dev/null 2>&1 &)
fi

# `kill-wt <tab>` lists the current repo's worktrees, with their branch as the description
_kill_wt() {
    local -a worktrees
    local line name
    local IFS=$'\n'
    for line in $(kill-wt --list 2>/dev/null); do
        name=${line%%$'\t'*}
        worktrees+=("${name//:/\\:}:${line#*$'\t'}")
    done
    _describe -t worktrees worktree worktrees
}
compdef _kill_wt kill-wt
