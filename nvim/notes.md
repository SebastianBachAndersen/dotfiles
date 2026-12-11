
# Font fix
The terminal font is JetBrainsMono Nerd Font, size 11. `install-packages` installs it and sets it in Ptyxis.
By hand: download JetBrainsMono.tar.xz from https://github.com/ryanoasis/nerd-fonts/releases,
unpack it to ~/.local/share/fonts/JetBrainsMono/, run `fc-cache -f` and pick the font in the terminal.

# Phpactor
install missing dependencies
## Instant reindex
use following command to install filewatcher for phpactor: https://phpactor.readthedocs.io/en/master/reference/indexer.html#indexer
```
sudo dnf install inotify-tools
```


# Ripgrep
for fuzzy finder <leader>g
```
sudo dnf install ripgrep -y
```

# Delta
used for lazygit diff
```
sudo dnf install git-delta
```

## Always how php syntax
For delta to show php syntax highlighting, it needs to see the php opening tag to know it's php
Use this link: https://github.com/dandavison/delta/issues/162#issuecomment-625952288 to always show php highlighting if it's a php file

# Format on save (PhpStorm)
In projects with a `.idea` folder, saving does what PhpStorm's on-save settings say (`lua/user/phpstorm.lua`):
- "Reformat code" in Actions on Save: runs PhpStorm's `format.sh` with the project's code style, after the save, in the background (~3 s).
- File Watchers (`.idea/watcherTasks.xml`, e.g. SPY's CodeHelper): run with the local PHP from the project's interpreter setting, never Docker.
Git worktrees without `workspace.xml` use the main checkout's `.idea`. Needs PhpStorm installed through Toolbox.
The formatter uses its own config folder in `~/.cache/nvim/phpstorm-format`, so it does not share (and lock) the config folder of a running PhpStorm.
