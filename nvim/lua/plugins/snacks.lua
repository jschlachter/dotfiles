-- Never shown in the file, grep and explorer pickers, even with hidden files on
local exclude = {
  -- version control
  ".git",
  -- dependencies and caches
  "node_modules",
  ".venv",
  "__pycache__",
  ".cache",
  -- macOS system files
  ".DS_Store",
  "._*",
  ".AppleDouble",
  ".LSOverride",
  ".Spotlight-V100",
  ".Trashes",
  ".fseventsd",
  ".TemporaryItems",
  ".DocumentRevisions-V100",
}

local files = { hidden = true, exclude = exclude }

return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          files = files,
          grep = files,
          grep_word = files,
          explorer = files,
        },
      },
    },
  },
}
