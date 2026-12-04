return {
  {
    "lervag/wiki.vim",
    init = function()
      vim.g.wiki_root = "~/vimwiki/text/"
      -- only inside the wiki: other Markdown files keep Enter and Tab
      vim.g.wiki_global_load = 0
    end,
  },
}
