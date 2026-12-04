-- Teach the plugins that read raw keystrokes (they bypass :map) about ö ä Ö Ä.
return {
  -- Text objects: ciö, daä, viÖ …
  {
    "nvim-mini/mini.ai",
    opts = function(_, opts)
      local ai = require("mini.ai")
      opts.custom_textobjects = vim.tbl_extend("force", opts.custom_textobjects or {}, {
        ["ö"] = ai.gen_spec.pair("[", "]", { type = "balanced" }),
        ["ä"] = ai.gen_spec.pair("[", "]", { type = "balanced" }),
        ["Ö"] = ai.gen_spec.pair("{", "}", { type = "balanced" }),
        ["Ä"] = ai.gen_spec.pair("{", "}", { type = "balanced" }),
      })
    end,
  },

  -- Surround: saiwö, sdö, sröÖ …
  {
    "nvim-mini/mini.surround",
    opts = function(_, opts)
      opts.custom_surroundings = vim.tbl_extend("force", opts.custom_surroundings or {}, {
        ["ö"] = { input = { "%b[]", "^.().*().$" }, output = { left = "[", right = "]" } },
        ["ä"] = { input = { "%b[]", "^.().*().$" }, output = { left = "[", right = "]" } },
        ["Ö"] = { input = { "%b{}", "^.().*().$" }, output = { left = "{", right = "}" } },
        ["Ä"] = { input = { "%b{}", "^.().*().$" }, output = { left = "{", right = "}" } },
        -- c: Markdown-Codeblock entfernen/ersetzen (gsdc, gsrc…). Anlegen
        -- geht über gsc in Markdown (markdown.lua), weil mini.surround bei
        -- zeilenweiser Auswahl den Inhalt einrücken würde.
        ["c"] = {
          input = { "```[^\n]*\n().-()\n```" },
          output = function()
            local lang = require("mini.surround").user_input("Sprache") or ""
            return { left = "```" .. lang, right = "```" }
          end,
        },
      })
    end,
  },

  -- Show the [ / ] menus when ö / ä are pressed.
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        { "ö", proxy = "[", group = "prev" },
        { "ä", proxy = "]", group = "next" },
      },
    },
  },
}
