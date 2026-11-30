#!/usr/bin/env bash

hash git > /dev/null || {
  echo "❌ Please install git first!"
  return 1
}

echo "🔗 Linking dotfiles..."
configs=(bashrc bash_profile bash_aliases vimrc gvimrc vim gitconfig gitignore tmux.conf rgignore functions.sh key_bindings.sh)
for config in "${configs[@]}"; do
  echo "linking $config"
  ln -nfs "$HOME/.dotfiles/$config" "$HOME/.$config"
done

if [ -L "$HOME/.agignore" ] && [ "$(readlink "$HOME/.agignore")" = "$HOME/.dotfiles/agignore" ]; then
  unlink "$HOME/.agignore"
fi

echo "📁 Creating directories..."
mkdir -p "$HOME/.tmp"
mkdir -p "$HOME/.undo"
mkdir -p "$HOME/.tmux/plugins"

# Vim plugin installation
if hash vim > /dev/null; then
  echo '📦 Installing Vim plugins...'
  vim '+PlugInstall --sync' +qall
fi

# Claude Code config symlink
echo "🔗 Linking Claude Code config"
mkdir -p "$HOME/.claude"
claude_settings="$HOME/.dotfiles/claude/settings.json"
if [ -f "$HOME/.dotfiles/claude/settings.local.json" ]; then
  claude_settings="$HOME/.dotfiles/claude/settings.local.json"
fi
ln -nfs "$claude_settings" "$HOME/.claude/settings.json"
ln -nfs "$HOME/.dotfiles/claude/hooks" "$HOME/.claude/hooks"
ln -nfs "$HOME/.dotfiles/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
if [ ! -f "$HOME/.dotfiles/claude/CLAUDE.local.md" ]; then
  printf '# Local Claude Code memory\n\nPrivate notes for this machine. This file is ignored by git.\n' > "$HOME/.dotfiles/claude/CLAUDE.local.md"
fi
mkdir -p "$HOME/.claude/agents"
for agent_file in "$HOME/.dotfiles/claude/agents"/* "$HOME/.dotfiles/claude/local/agents"/*; do
  [ -f "$agent_file" ] || continue
  agent_name=$(basename "$agent_file")
  ln -nfs "$agent_file" "$HOME/.claude/agents/$agent_name"
done
mkdir -p "$HOME/.claude/skills"
claude_skill_skip=" auto-learn "
for skill_dir in "$HOME/.dotfiles/opencode/skills"/*/ "$HOME/.dotfiles/opencode/local/skills"/*/; do
  [ -d "$skill_dir" ] || continue
  [ ! -d "${skill_dir}.git" ] || continue
  skill_name=$(basename "$skill_dir")
  case "$claude_skill_skip" in *" $skill_name "*) continue ;; esac
  ln -nfs "${skill_dir%/}" "$HOME/.claude/skills/$skill_name"
done

# OpenCode config symlink
echo "🔗 Linking OpenCode config"
mkdir -p "$HOME/.config/opencode/agents"
mkdir -p "$HOME/.config/opencode/skills"
mkdir -p "$HOME/.config/opencode/plugins"
if [ ! -f "$HOME/.dotfiles/opencode/AGENTS.local.md" ]; then
  printf '# Local opencode memory\n\nPrivate project memory for this machine. This file is ignored by git.\n' > "$HOME/.dotfiles/opencode/AGENTS.local.md"
fi
if [ ! -f "$HOME/.dotfiles/opencode/decisions.local.md" ]; then
  printf '# Local decisions log\n\nPrivate decisions for this machine. This file is ignored by git.\n' > "$HOME/.dotfiles/opencode/decisions.local.md"
fi
opencode_config="$HOME/.dotfiles/opencode/opencode.json"
if [ -f "$HOME/.dotfiles/opencode/opencode.local.json" ]; then
  opencode_config="$HOME/.dotfiles/opencode/opencode.local.json"
fi
ln -nfs "$opencode_config" "$HOME/.config/opencode/opencode.json"
ln -nfs "$HOME/.dotfiles/opencode/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
ln -nfs "$HOME/.dotfiles/opencode/AGENTS.local.md" "$HOME/.config/opencode/AGENTS.local.md"
ln -nfs "$HOME/.dotfiles/opencode/decisions.md" "$HOME/.config/opencode/decisions.md"
ln -nfs "$HOME/.dotfiles/opencode/decisions.local.md" "$HOME/.config/opencode/decisions.local.md"
for agent_file in "$HOME/.dotfiles/opencode/agents"/* "$HOME/.dotfiles/opencode/local/agents"/*; do
  [ -f "$agent_file" ] || continue
  agent_name=$(basename "$agent_file")
  ln -nfs "$agent_file" "$HOME/.config/opencode/agents/$agent_name"
done
for plugin_file in "$HOME/.dotfiles/opencode/plugins"/* "$HOME/.dotfiles/opencode/local/plugins"/*; do
  [ -f "$plugin_file" ] || continue
  plugin_name=$(basename "$plugin_file")
  ln -nfs "$plugin_file" "$HOME/.config/opencode/plugins/$plugin_name"
done

# OpenCode skills — symlink every skill directory present in dotfiles
opencode_skill_setup_hints=()
for skill_dir in "$HOME/.dotfiles/opencode/skills"/*/ "$HOME/.dotfiles/opencode/local/skills"/*/; do
  [ -d "$skill_dir" ] || continue
  [ ! -d "${skill_dir}.git" ] || continue
  skill_name=$(basename "$skill_dir")
  ln -nfs "${skill_dir%/}" "$HOME/.config/opencode/skills/$skill_name"

  # Detect setup entrypoints and record a hint for the user
  if [ -x "${skill_dir}setup.sh" ]; then
    opencode_skill_setup_hints+=("  ${skill_name}: bash ~/.config/opencode/skills/${skill_name}/setup.sh")
  elif [ -f "${skill_dir}modes/bootstrap.md" ]; then
    opencode_skill_setup_hints+=("  ${skill_name}: run \`/${skill_name} bootstrap\` inside opencode")
  fi
done

echo "💡 Skills from other checkouts: link each one into ~/.config/opencode/skills and ~/.claude/skills"

if [ "${#opencode_skill_setup_hints[@]}" -gt 0 ]; then
  echo "💡 Some OpenCode skills need one-time setup:"
  printf '%s\n' "${opencode_skill_setup_hints[@]}"
fi

# Neovim config symlink
if hash nvim > /dev/null; then
  echo "🔗 Linking Neovim config from dotfiles"
  mkdir -p "$HOME/.config"
  ln -sfn "$HOME/.dotfiles/nvim" "$HOME/.config/nvim"
fi

# Neovim plugin install (Lazy.nvim)
if hash nvim > /dev/null; then
  echo "📦 Syncing Neovim plugins..."
  nvim --headless "+Lazy! restore" +qa
fi

# tmux plugin manager
if [ ! -d "$HOME/.tmux/plugins/tpm" ]; then
  echo "📥 Cloning tmux plugin manager..."
  git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
fi

# Install tmux plugins listed in .tmux.conf
if hash tmux > /dev/null; then
  echo "📦 Installing tmux plugins..."
  "$HOME/.tmux/plugins/tpm/bin/install_plugins"
fi

echo "🎨 Tip: Import Solarized iTerm colors manually if needed"
echo "💡 For italics in terminal, visit: https://weibeld.net/terminals-and-shells/italics.html"

echo "✅ Finished configuring your environment!"
