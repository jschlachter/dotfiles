-- Render Markdown (tables, headings, code blocks, ...) in the buffer
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" },
    ft = { "markdown" },
    opts = {
      -- LazyVim's lang.markdown extra turns checkboxes off
      checkbox = { enabled = true },
    },
  },
}
