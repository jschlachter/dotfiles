# Setup Neovim

#linux #neovim #nvim #claude

## Workflow

- Read the spec and implement only the step I name.  Add nothing beyond it.
- Check your work lightly:
  - Neovim starts without errors: `nvim --headless +qa`
  - New keymaps exist: `verbose map <key>`
- Don’t build test projects or dive into the UI.  I check the behavior myself after `ZR`.

## 0. Prerequisites

### 0.1 Neovim

- Neovim 0.12 or newer
  - The config relies on built-ins that landed in 0.12:
    - `vim.pack`, `vim.lsp.enable`, and the ui2 message UI.

### 0.2 CLI tools

- `git`: `vim.pack` clones plugins with it.
- `tree-sitter` CLI and a C compiler: `nvim-treesitter`’s main branch builds parsers locally.
- `curl` and `tar`: parser and blink.cmp binary downloads
- `Node.js` + npm: `Mason` installs most language servers through npm.
- `go`: `Mason` builds `gopls`, `goimports`, and `delve` with it, and the test runner calls it.
- `ripgrep` and `fd`: back the text search and file finder.
- `lazygit` and `git-delta`: the git UI and its diff renderer.
- `pngpaste` and ImageMagick: pasting and showing images in Markdown (step 8).

### 0.3 Font

- A Nerd Font, JetBrainsMono Nerd Font
- Icons appear in the tab line, status line, completion menu, and file explorer, so a plain font shows boxes

### 0.4 Git

- The config folder is a git repository
- `.gitignore` lists `nvim-pack-lock.json`

## 1. Foundation

### 1.1 Layout

`~/.config/nvim`: the config root folder

- `init.lua`: enables `vim.loader` for faster startup, then requires these files directly, in order:
  1. `west94.utils`, assigned to the global `West94`
  2. `west94.config.options`, `.keymaps`, `.autocmds`, `.commands`, `.workarounds`
  3. `west94.plugins`
- `lua/west94`: my configs live here
  - `utils`: shared helpers
    - `init.lua`: returns a table of helper modules, empty for now.  Later steps add modules like `utils/editor.lua`, exposed as `editor`
  - `config/`: plain Neovim settings, one file per name above
  - `plugins/`
    - `init.lua`: will install every plugin in one `vim.pack.add` call, then require each group file
    - each plugin group gets its own file next to it later (e.g., `ui.lua`), which configures its plugins with `require("<plugin>").setup({ … })`,
    - `keymaps.lua`: every keymap that uses a plugin, required last so all plugins are setup first.  Group files hold no keymaps.
  - Lua files are indented with tabs formatted by stylua with its defaults

### 1.2 Leader and basic

- Leader and local leader are **Space**
- Mouse is **off**.  Keyboard-only.
- Clipboard is `unnamedplus`, so yank and paste go through the system clipboard
- Indent is **2 spaces**: `tabstop`, `shiftwidth`, and `softtabstop` are all **2**, with `expandtab` and `smartindent` **on**
- `-` counts as part of a word so `foo-bar` is one word.
  - Fits CSS classes and kebab-case names

### 1.3 Look of the buffer

- **Hybrid** line numbers: `number` + `relativenumber` **on**, so the cursor line shows its real number
- `cursorline` **on**,  No wrap, `scrolloff` **10**, `sidescrolloff` **8**
- `signcolumn` **always on**
  - Text doesn’t jump when git or diagnostic marks appear.
- `cmdheight` **0** and one global statusline (`laststatus` **3**).
  - Maximizes vertical space.
- **Rounded** borders on every float (`winborder`).
- Popup menu: at most **10** rows slightly see-through (`pumheight` **10**, `pumblend` **10**).
- Matching brackets flash briefly (`showmatch` **on**, `matchtime` **2**).
- `title` **on** so the terminal tab shows the file name.
- Diagonal `/` fill in empty diff areas.

### 1.4 Search, files, undo

* `ignorecase` + `smartcase` **on**: case-insensitive until a capital letter is typed.
* `path` adds `**`, so `:find` searches subfolders.
* `:` completion:
  * `wildmode` is `longest:full,full`
  * `wildignore` skips `*/node_modules/*, *.o, *.obj, *.pyc, *.class, *.jar`
* `swapfile` and `writebackup` **off**.
* Persistent undo (`undofile` **on**) lives in `~/.cache/nvim/undodir`.
  * Undo survives closing the file. Swap files only get in the way.
* Snappier timing: `updatetime` **300**, `timeoutlen` **500**, `ttimeoutlen` **0**.
  * Faster CursorHold events, and key sequences resolve without lag.

### 1.5 Splits and folds

- New splits open **below** and to the **right**
- Folds come from **Treesitter**, with foldlevel **99**
  - Everything starts unfolded, and folds can still be closed by syntax

### 1.6 Messages
Neovim 0.12's experimental **ui2** handles messages. It's turned on at the end of `config/options.lua`.
* Short messages: corner popup up to **30%** of the screen tall, gone after **5 seconds**.
* Long output (errors, `:ls`, `:verbose`, shell commands, progress): a scrollable pager up to **half** the screen.
* Search count, search pattern, completion, : completion list, and confirm prompts stay in the command line.
* Output of a command I type goes to the command line too, whatever its kind.
  * It expands over the bottom of the screen until the next key.
  * Enter moves it into the pager.

~[tiny-cmdline.nvim](https://github.com/rachartier/tiny-cmdline.nvim?ref=devas.life)~ shows the `:` command line as a floating box, centered left to right, **20%** from the top. It's set up in `plugins/ui.lua`.

* With `cmdheight` 0, the command line needs somewhere to appear, and near the top is where the eyes already are.

### 1.7 Autocmds
* Yanked text flashes briefly.
* Only the active window shows the cursorline.
* `vim.hl.on_yank` is deprecated, use `vim.hl.hl_op` instead.

### 1.8 Core keymaps
| **KEYS** | **ACTION** | **NOTES** |
|---|---|---|
| `x` | Deletes without copying |  |
| `<leader>d`, `<leader>c`, `<leader>p` | Delete, change, and paste without touching the yank register | The yanked text stays safe while editing around it. |
| `dw` | Deletes the word backwards without copying |  |
| `+` / `-` | Increment and decrement numbers |  |
| `<C-a>` | Selects all |  |
| `te` | Opens a new tab |  |
| `Tab` / `Shift-Tab` | Cycle tabs |  |
| `ss` / `sv` | Split | Short, home-row window control. |
| `sh` `sj` `sk` `sl` | Move between windows | Short, home-row window control. |
| `<C-m>` | Jumps forward in the jump list | `<C-i>` is the same key as Tab in the terminal, and Tab is taken by tab switching. |
| `<leader>o` / `<leader>O` | Open a line below or above without continuing a comment (`o<Esc>^Da`) |  |

## 2. Look & Feel

### 2.1 Colorscheme
- [catppuccin](https://github.com/catppuccin/nvim) `mocha` variant, **transparent** background
  * The terminal's blur shows through, and the palette matches the Ghostty theme.

### 2.2 Icons
* ~[mini.icons](https://github.com/nvim-mini/mini.icons?ref=devas.life)~, also mocking ~[nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons?ref=devas.life)~.
  * One icon source for every plugin.

### 2.3 Tabline

A custom tabline in `utils/tabline.lua`, with no plugin

- Shown only when there are **2** or more tabs
- Each tab shows the active window’s file name with its icon, padded with **3** spaces, between slanted separators.
  - Both edges slant outward going down, so each tab is a trapezoid, wider at the bottom:
    ![](data:image/png;base64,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)
- Colors from the “catppuccin mocha” palette:
  - Choose a **bold** primary color for the active tab and appropriate complement for inactive tab
  - The icon takes the tab's text color.
  - The separators take the tab's color on a transparent background, and so does the empty area after the last tab.
- Names longer than **20** characters are cut to **17** plus ….
- Unsaved tabs show [+] before the icon.
- Terminals show [Terminal] and empty buffers [No Name], with no icon.

### 2.4 Statusline

~[lualine](https://github.com/nvim-lualine/lualine.nvim?ref=devas.life)~, one global bar, theme auto.

| **SECTION** | **CONTENT** |
|---|---|
| a | Mode |
| b | Git branch |
| c | Project root name (only when it differs from cwd), filetype icon, pretty path |
| x | Macro recording register, diagnostics, git diff counts |
| y | Progress |
| z | line:column |

* The project root is found by searching upward for `.git`, `lua`, `package.json`, `Makefile`, `Cargo.toml`, `go.mod`, or `pyproject.toml`.
* Refreshes on cursor move and macro start/stop.
  * The recording indicator replaces the hidden command line.
* The result would look like:
  ![](data:image/png;base64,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)

### 2.5 Window Labels

* ~[incline.nvim](https://github.com/b0o/incline.nvim?ref=devas.life)~ shows a filename tag with an icon in the top-right corner of each window, plus `[+]` when unsaved.
  * With a single global statusline, each split still needs to say which file it holds.
* The tag hides when the cursor reaches its line.

### 2.6 Snacks

~[snacks.nvim](https://github.com/folke/snacks.nvim?ref=devas.life)~ provides the notifier, indent guides, statuscolumn, and word highlighting. Later steps turn on more of it, like the picker and the lazygit integration.
* **Words**: the word under the cursor is highlighted everywhere. `]]` / `[[` jump between occurrences.
  * It needs a language server, so it works after step 5.1.
* **Smooth scroll** is **off**.
  * Scrolling should feel instant.

## 3. Navigating 

### 3.1 Picker

The *snacks.nvim* picker

| KEYS | ACTION                             | NOTES                                                        |
|------|------------------------------------|--------------------------------------------------------------|
| `;f` | Finds files, including hidden ones | Dotfiles like .github/ and .env.example are part of real projects |
| `;r` | Live-greps, including hidden files |                                                              |
| `;;` | Reopens the last picker            |                                                              |
| `\\` | Lists open buffers                 | Jumps to a window that already shows the buffer              |
| `;e` | Lists diagnostics                  |                                                              |
| `;n` | Shows notification history         |                                                              |
| `;h` | List git hunks                     |                                                              |

### 3.2 File explorer

~[oil.nvim](https://github.com/stevearc/oil.nvim?ref=devas.life)~ replaces netrw and shows hidden files.
* The directory is a buffer, so renaming, moving, and deleting files is plain text editing followed by `:w`.
* Columns: icon, permissions, size, modified time.
* Renaming a file asks the LSP to update imports and saves those edits automatically.
* In the tabline (2.3), an oil tab shows its directory (~/foo) with no icon.
  * Paths longer than **20** characters are cut from the left to … plus the last **17**.

| **KEYS** | **ACTION**                                        | **NOTES**                                           |
|----------|---------------------------------------------------|-----------------------------------------------------|
| `sf`     | Opens oil as a centered float with a live preview | At most **200** columns wide, with rounded corners. |
| `h`      | Goes to the parent directory                      |                                                     |
| `q`      | Closes oil                                        |                                                     |

## 4. Syntax
### 4.1 Treesitter
~[nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter?ref=devas.life)~, main branch.
* Ensures 42 parsers:
  * astro, bash, c, cmake, cpp, css, diff, fish, gitignore, go, gomod, gosum, gotmpl, gowork, graphql, html, http, java, javascript, jsdoc, json, lua, luadoc, luap, markdown, markdown_inline, php, printf, python, query, regex, rust, scss, sql, svelte, toml, tsx, typescript, vim, vimdoc, xml, yaml
* A FileType autocmd starts highlighting and Treesitter indent whenever a parser exists.
* `:TSUpdate` runs on the PackChanged event.
  * Parsers stay in sync with the plugin version.

### 4.2 Small highlights
* ~[todo-comments.nvim](https://github.com/folke/todo-comments.nvim?ref=devas.life)~ highlights `TODO`, `FIXME`, and the like, with defaults.
* ~[nvim-highlight-colors](https://github.com/brenoprata10/nvim-highlight-colors?ref=devas.life)~ paints hex, rgb, hsl, ANSI, and CSS variable colors as backgrounds. Tailwind is off.
  * Neovim's LSP document colors are turned off, so colors aren't painted twice.

## 5. Code smarts
### 5.1 Language servers
~[Mason](https://github.com/mason-org/mason.nvim?ref=devas.life)~ + ~[mason-tool-installer](https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim?ref=devas.life)~ install on start, and never auto-update:
* Servers: lua-language-server, vtsls, eslint-lsp, oxlint, tailwindcss-language-server, css-lsp, rust-analyzer, marksman, gopls, golangci-lint-langserver
* Formatters: prettier, prettierd, oxfmt, stylua, shfmt, goimports
* Linters: golangci-lint, run by golangci-lint-langserver
* Debuggers: delve (9.3)

~[nvim-lspconfig](https://github.com/neovim/nvim-lspconfig?ref=devas.life)~ supplies defaults.
* Servers are turned on with `vim.lsp.enable`: eslint, oxlint, lua_ls, cssls, vtsls, tailwindcss, rust_analyzer, marksman, gopls, golangci_lint_ls.
* Every server gets file-rename support (`didRename` / `willRename`).

### 5.2 Diagnostics look
* Underlined, not updated while typing, sorted by severity.
* Inline text: `● message`, with the source only when there are several.
* Gutter icons come from the shared icon set.

For example, typing `const x: number = 'a'` in a TSX file:
* The error is underlined, with `● Type 'string' is not assignable…` inline and an icon in the gutter.
* The line also has a "never read" hint, but the gutter shows the error icon, since they are sorted by severity.
* oxlint flags the unused `x` too, so each message shows its source (`ts`, `oxc`).

### 5.3 Per-server settings
Per-server settings live in `after/lsp/<name>.lua`. Neovim 0.12 merges these automatically, so there's no setup boilerplate.
* **vtsls**:
  * Uses the workspace TypeScript and updates imports on file move.
  * Server-side fuzzy matching and function-call completion.
  * Inlay hints are short: no variable types, **30** characters max.
* **lua_ls**: knows the Neovim runtime, shows param-type hints, silences a few noisy checks.
* **cssls**: ignores empty rules.
* **oxlint**: starts with `oxlint --lsp`.
* **gopls**:
  * Completing a function call fills in placeholders for its parameters.
  * Inlay hints show parameter names only.
  * `staticcheck` is **off**, since golangci-lint already runs it and each problem would show twice.
* **golangci_lint_ls**: no overrides. It picks up the project's `.golangci.yml` when there is one.

### 5.4 Completion
~[blink.cmp](https://github.com/saghen/blink.cmp?ref=devas.life)~, version `^1`, `enter` preset: Enter accepts.
* Every language server from 5.1 also gets *blink.cmp*'s completion capabilities.
* Auto-brackets after functions. Docs pop up after **200 ms**.
* Menu items are colorized by Treesitter, with kind icons from the shared icon set.
* Ghost text is **off**.
  * The menu already shows the suggestions.
* In the command line, the menu opens by itself for `:` commands only, with nothing preselected.

### 5.5 Pairs
* ~[mini.pairs](https://github.com/nvim-mini/mini.pairs?ref=devas.life)~ with defaults, in insert and command mode.

### 5.6 Formatting
~[conform.nvim](https://github.com/stevearc/conform.nvim?ref=devas.life)~ formats on save with a **1000 ms** timeout, falling back to the LSP.

| **FILETYPES** | **FORMATTER** |
|---|---|
| js, ts, jsx, tsx, json, css, scss, less, html, markdown, mdx, yaml | oxfmt, then prettierd, then prettier (first available) |
| lua | stylua |
| sh | shfmt |
| fish | fish_indent |
| go | goimports |

* oxfmt runs only when the project has an oxfmt config, like `.oxfmtrc.json` or a Vite+ `vite.config.ts`.
  * Projects using prettier keep their own formatter.
* goimports formats like `gofmt`, and also adds missing imports and removes unused ones.
* `:ToggleFormatter` turns format-on-save off or back on for the current buffer, with a notification.
  * The command lives in `config/commands.lua`.

### 5.7 LSP keymaps
| **KEYS** | **ACTION** | **NOTES** |
|---|---|---|
| `gd` | Goes to the definition | Through the picker, like `gD`, `gy`, and `gr`. |
| `gD` | Goes to the declaration |  |
| `gy` | Goes to the type definition |  |
| `gr` | Lists references |  |
| `gI` | Goes to the source definition in TypeScript, the implementation in other languages | Skips the .d.ts to reach the real code. |
| `;c` | Lists incoming calls |  |
| `K` | Shows hover docs |  |
| `gK` / `<C-k>` (insert) | Show signature help |  |
| `<C-j>` | Jumps to the next diagnostic with a float |  |
| `<leader>ca` | Shows code actions |  |
| `<leader>cr` | Renames the symbol |  |
| `<leader>cR` | Renames the file with import updates |  |
| `<leader>f` | Formats now |  |
| `<leader>cl` | Shows LSP info |  |

## 6. Git
Since I mostly review code written by my agent now, this is the part of the setup I use the most.

### 6.1 Signs and blame
~[gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim?ref=devas.life)~ with defaults.

| **KEYS**   | **ACTION**                                                   | **NOTES**                                                    |
|------------|--------------------------------------------------------------|--------------------------------------------------------------|
| `<leader>gb` | Blames the line                                              |                                                              |
| `<leader>gB` | Blames the buffer                                            |                                                              |
| `<leader>go` | Opens the file as of the commit that last touched the line, in a new tab | Shows the context of an old change without leaving the editor. |
| `<leader>gs` | Stages the buffer, or unstages it if nothing is left to stage |                                                              |
| `<leader>gh` | Stages or unstages the hunk                                  |                                                              |

### 6.2 Diff overlay
~[mini.diff](https://github.com/nvim-mini/mini.diff?ref=devas.life)~ from my fork (~[craftzdog/mini.diff](https://github.com/craftzdog/mini.diff/tree/feat/grouping?ref=devas.life)~, branch feat/grouping).
* The fork groups changes into whole hunks, the way git diff shows them.

| KEYS         | ACTION              |
|--------------|---------------------|
| `<leader>gd` | Toggles the overlay |
| `]c` / `[c`  | Jump between hunks  |

### 6.3 Diff view
~[codediff.nvim](https://github.com/esmuellert/codediff.nvim?ref=devas.life)~ for side-by-side diffs and history. I use it when my agent makes a lot of changes in the codebase.
* Explorer: **tree** view, **50** columns wide, opens files as the cursor moves, shows +/- line stats.
* Compact mode: only changes plus **8** context lines, with folds synced across panes.

| KEYS       | ACTIONS                          |
|------------|----------------------------------|
| `<leader>dv` | Toggles the diff view            |
| `<leader>dh` | Shows the current file's history |
| `<leader>dH` | Shows the repo history           |

### 6.4 Lazygit
`;g` opens ~[lazygit](https://github.com/jesseduffield/lazygit?ref=devas.life)~ in a float through *snacks.nvim*, with the theme synced and the active border in the WarningMsg color.
Pressing `e` on a file closes lazygit and opens the file in the window it was launched from, through `$NVIM` and `nvim --server --remote`.
* `;g` remembers the current window.
* `e` quits lazygit, focuses that window with `--remote-send`, then opens the file, so the cursor ends up in the file.
* Not a new tab and not a nested Neovim. Outside Neovim, it just runs `nvim <file>`.
* The edit command is written in zsh syntax.

Lazygit's own config lives in `~/.config/lazygit/config.yml`, outside the Neovim config. *snacks.nvim* loads it together with the synced theme. It holds:

* Diffs render with `delta --dark --paging=never --syntax-theme="Solarized (dark)"`.
* Mouse events are off and auto-fetch is off.
* `C` in the files panel commits with commitizen (`git cz`).

### 6.5 Links
* ~[gitlinker.nvim](https://github.com/linrongbin16/gitlinker.nvim?ref=devas.life)~: `:GitLink` copies a GitHub URL for the current line, or the selected range.

## 7. Agentic coding
These are small helpers for passing context from Neovim to an agent.

### 7.1 Copy paths for agents
| **KEYS**   | **ACTION**                                                   | **NOTES**                                |
|------------|--------------------------------------------------------------|------------------------------------------|
| `<leader>yf` | Copies the current file's path relative to cwd with `#L<line>` | e.g. `lua/west94/config/options.lua#L12` |
| `<leader>yp` | Copies the absolute path the same way                        |                                          |

* Both show the copied text in a notification.
  * Pasting the path into an agent's prompt points it at the exact line.

### 7.2 Helper keymaps
| **KEYS**            | **ACTION**                                                   | **NOTES**                                                    |
|---------------------|--------------------------------------------------------------|--------------------------------------------------------------|
| `<leader>cc` (visual) | Copies the selection as a Markdown code block with `filename="…"` and `line=…` attributes | The same format Inkdrop uses for code-block attributes. Short language names (tsx, jsx, ts, js). |
| `<leader>j`           | Opens the project's package.json in a centered **80%** float. `q` or `Esc` closes it. |                                                              |

## 8. Markdown
Writing notes in Neovim should feel like Obsidian: Markdown rendered in place, notes connected with `[[wikilinks]]`, and everything kept in a vault the Obsidian app can still open.

### 8.1 Vault
- The vault is `~/notes`, a plain folder of `.md` files.
  - Nothing Neovim-specific is stored in it, so the Obsidian app or git can use the same folder.
- Folders:
  - `daily/`: daily notes, named `YYYY-MM-DD.md`
  - `assets/`: pasted images and other attachments
- `.marksman.toml` at the vault root marks it as one project for Marksman (8.4).
- New notes are named after their title (`My idea.md`), not a generated ID, the same as Obsidian.

### 8.2 Editing feel
A FileType autocmd in `config/autocmds.lua` sets these for Markdown buffers only:
- `wrap`, `linebreak`, and `breakindent` **on**
  - Prose wraps at word boundaries and wrapped list items keep their indent. Code keeps the global no-wrap.
- `j` / `k` move by screen line when no count is given.
- `spell` **on**, `spelllang` **en_us**
- `conceallevel` **2**
  - Markup characters and link targets are hidden, and the rendering in 8.3 draws over them.
- If markdownlint is ever added, its MD013 rule (line length) is **off**.
  - Prose is soft-wrapped, so long lines are expected.

[bullets.vim](https://github.com/bullets-vim/bullets.vim) handles lists in Markdown and text buffers:
- Enter on a list item starts the next one: the same bullet, the next number, or an empty checkbox.
- Enter on an empty item ends the list.
- Tab / Shift-Tab in insert mode indent and outdent the item. Numbered lists renumber themselves.

### 8.3 Rendering
[render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim) draws Markdown in the buffer, like Obsidian's Live Preview.
- Renders in normal mode. The line under the cursor shows raw Markdown, so editing never fights the rendering.
- Headings: an icon and a full-width background per level, in catppuccin mocha colors.
- Code blocks: a shaded background with the language icon from mini.icons.
- Checkboxes: `[ ]`, `[x]`, and `[-]` (cancelled) as icons.
- Callouts: `> [!NOTE]`, `TIP`, `IMPORTANT`, `WARNING`, `CAUTION`, and Obsidian's other callout types, each with an icon and title.
- Tables get borders, bullets get an icon per level, and horizontal rules span the window.
- Wikilinks and URLs get a link icon.
- Hover docs (`K`) render the same way, since they are Markdown too.

The *snacks.nvim* image module is turned on.
- Images (`![](…)` and `![[…]]`) show inline in Ghostty, below their line.
- Formats other than PNG are converted with ImageMagick.

### 8.4 Notes and links
[Marksman](https://github.com/artempyanykh/marksman) is the Markdown language server. It's installed and enabled with the others in 5.1, so it gets *blink.cmp* completion and the LSP keymaps from 5.7.
- Typing `[[` completes note names, and `[[note#` completes that note's headings. Regular `[text](…)` links complete too.
- `gd` on a link opens the note or heading it points to. `K` on a link previews its target.
- `gr` on a note's title lists every link to that note (backlinks). `gr` on a heading lists links to that heading.
- Renaming a heading with `<leader>cr` updates every link to it across the vault.
- Broken links show up as diagnostics.
- `.marksman.toml` sets wiki-link completion to file names (`wiki.style = "file-stem"`), matching how Obsidian links notes.

A small helper module, `utils/notes.lua` exposed as `notes`, covers what Marksman doesn't:
- **New note:** asks for a title, creates `<title>.md` in the vault root starting with `# <title>`, and opens it.
- **Daily note:** opens `daily/YYYY-MM-DD.md` for today, creating it with a `# YYYY-MM-DD` heading if it's missing.

[img-clip.nvim](https://github.com/HakonHarnes/img-clip.nvim) pastes an image from the clipboard into `assets/` with a timestamped name and inserts the `![](assets/…)` link.

### 8.5 Markdown keymaps
All live in `plugins/keymaps.lua`. Following links and backlinks use the LSP keymaps from 5.7 (`gd`, `gr`, `K`).

| **KEYS** | **ACTION** | **NOTES** |
|---|---|---|
| `<leader>nn` | Creates a new note | Asks for the title. |
| `<leader>no` | Finds a note by name | The snacks file picker, limited to the vault. Obsidian's quick switcher. |
| `<leader>ns` | Searches text across the vault | The snacks grep picker, limited to the vault. |
| `<leader>nd` | Opens today's daily note |  |
| `<leader>nx` | Toggles the checkbox on the current line | From bullets.vim. |
| `<leader>np` | Pastes an image from the clipboard |  |
| `<leader>nr` | Toggles rendering | Shows the raw Markdown. |

### 8.6 Not included
- Graph view, canvas, and Obsidian community plugins.
- Tag browsing and templates.
- Sync is left to the Obsidian app or git.

## 9. Go
The language server, linter, formatter, and parsers for Go are set up with the others in steps 4.1, 5.1, 5.3, and 5.6. This step adds what only Go needs.

### 9.1 Editing feel
- Indentation is **tabs**, shown **4** columns wide.
  - Neovim's built-in Go filetype plugin already turns `expandtab` off and makes `shiftwidth` follow `tabstop`, so only `tabstop` needs setting, to **4**. A FileType autocmd in `config/autocmds.lua` sets it.
- `-` is **not** part of a word in Go buffers, unlike 1.2.
  - `i-1` is an expression, so `ciw` on `i` should change only `i`. A FileType autocmd in `config/autocmds.lua` sets it.
- `vim.g.no_go_maps` is **on**, in `config/options.lua`.
  - The built-in Go filetype plugin maps `]]` / `[[` to jump between functions, which would override the word jumps from 2.6.
- Filling in a struct, adding struct tags, implementing an interface, and creating a test for a function are *gopls* code actions, on `<leader>ca` (5.7).
  - No separate Go plugin is needed for them.

### 9.2 Tests
[neotest](https://github.com/nvim-neotest/neotest) with the [neotest-golang](https://github.com/fredrikaverpil/neotest-golang) adapter, set up in `plugins/test.lua`. They depend on [nvim-nio](https://github.com/nvim-neotest/nvim-nio) and [plenary.nvim](https://github.com/nvim-lua/plenary.nvim).
- Passing and failing tests get an icon in the gutter, including table-driven subtests.
- Failures also show as diagnostics on the failing line.
- Tests run with `-race` and `-count=1`.
  - Catches data races, and never shows a cached result.

| **KEYS** | **ACTION** | **NOTES** |
|---|---|---|
| `<leader>tt` | Runs the nearest test |  |
| `<leader>tf` | Runs the tests in the file |  |
| `<leader>ta` | Runs all tests in the project |  |
| `<leader>tl` | Reruns the last test |  |
| `<leader>to` | Shows the test's output |  |
| `<leader>ts` | Toggles the test summary |  |
| `<leader>td` | Debugs the nearest test | Needs step 9.3. |

### 9.3 Debugging
[nvim-dap](https://github.com/mfussenegger/nvim-dap) with [nvim-dap-go](https://github.com/leoluz/nvim-dap-go), which runs `delve`, and [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) for the panel. Set up in `plugins/debug.lua`.
- The panel shows variables, watches, the call stack, breakpoints, and the REPL. It opens when a session starts and closes when it ends.
- Breakpoints and the current line are marked in the gutter with icons.

| **KEYS** | **ACTION** | **NOTES** |
|---|---|---|
| `<leader>bb` | Toggles a breakpoint | `<leader>d` is already delete (1.8), so debugging lives under `b`. |
| `<leader>bc` | Sets a conditional breakpoint | Asks for the condition. |
| `<leader>bv` | Toggles the debug panel |  |
| `<leader>bq` | Stops the session |  |
| `<F5>` | Starts or continues |  |
| `<F6>` / `<F7>` / `<F8>` | Step over, into, and out | macOS uses F11 to show the desktop, so the usual F10 to F12 are avoided. |

All keymaps in 9.2 and 9.3 live in `plugins/keymaps.lua`.
