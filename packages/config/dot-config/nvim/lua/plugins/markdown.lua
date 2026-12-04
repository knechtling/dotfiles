-- Markdown: scaled headings in the buffer (scaled_markdown), calm Tokyo Night
-- colours, tables that align themselves. No <leader>m… chords to remember.

-- Tokyo Night (night) palette, muted on purpose: colour sits in the text,
-- not in big background blocks.
local c = {
  blue = "#7aa2f7",
  magenta = "#bb9af7",
  cyan = "#7dcfff",
  teal = "#73daca",
  fg_dark = "#a9b1d6",
  comment = "#565f89",
  border = "#3b4261",
}

-- ── Table helpers ──────────────────────────────────────────────────
local function is_table_line(lnum)
  return vim.fn.getline(lnum):match("^%s*|") ~= nil
end

local function is_separator_line(lnum)
  return vim.fn.getline(lnum):match("^%s*|[%s:|-]+|%s*$") ~= nil
end

-- Put the cursor on the content of the cell that starts after byte `col`.
local function goto_cell_after(lnum, col)
  local line = vim.fn.getline(lnum)
  local next_pipe = line:find("|", col + 1, true)
  if not next_pipe or next_pipe >= #line:gsub("%s+$", "") then
    return false
  end
  local start = line:find("[^%s]", next_pipe + 1) or (next_pipe + 2)
  if line:sub(start, start) == "|" then -- empty cell
    start = next_pipe + 2
  end
  vim.api.nvim_win_set_cursor(0, { lnum, start - 1 })
  return true
end

local function realign()
  if is_table_line(vim.fn.line(".")) then
    vim.cmd("silent! TableModeRealign")
  end
end

-- Line number of the next content row below `lnum` (skipping the |---|
-- separator). Appends an empty row when there is none, and a separator
-- too when `lnum` is the header of a new table.
local function row_below(lnum)
  local next_l = lnum + 1
  if is_table_line(next_l) and is_separator_line(next_l) then
    next_l = next_l + 1
  end
  if not is_table_line(next_l) then
    local row = vim.fn.getline(lnum)
    local cols = select(2, row:gsub("|", "")) - 1
    local indent = row:match("^%s*")
    local new_lines = { indent .. "|" .. string.rep("   |", cols) }
    local at = next_l - 1 -- below the current row, or below its separator
    if at == lnum and not is_table_line(lnum - 1) then
      table.insert(new_lines, 1, indent .. "|" .. string.rep("---|", cols))
    end
    vim.api.nvim_buf_set_lines(0, at, at, false, new_lines)
    next_l = at + #new_lines
    vim.api.nvim_win_set_cursor(0, { next_l, 0 })
    realign()
  end
  return next_l
end

local function next_cell()
  realign()
  local lnum, col = unpack(vim.api.nvim_win_get_cursor(0))
  if goto_cell_after(lnum, col + 1) then
    return
  end
  -- end of row: first cell of the next content row, or a fresh row
  goto_cell_after(row_below(lnum), 0)
end

-- Enter: same column, one row down (a fresh row at the end of the table).
local function next_row()
  realign()
  local lnum, col = unpack(vim.api.nvim_win_get_cursor(0))
  local n = math.max(select(2, vim.fn.getline(lnum):sub(1, col):gsub("|", "")), 1)
  local target = row_below(lnum)
  local line, count = vim.fn.getline(target), 0
  for i = 1, #line do
    if line:sub(i, i) == "|" then
      count = count + 1
      if count == n then
        goto_cell_after(target, i - 1)
        return
      end
    end
  end
  goto_cell_after(target, 0)
end

local function prev_cell()
  realign()
  local lnum, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.fn.getline(lnum)
  -- pipe that opens the current cell, then the one before it
  local opening, before
  for i = col + 1, 1, -1 do
    if line:sub(i, i) == "|" then
      if opening then
        before = i
        break
      end
      opening = i
    end
  end
  if before then
    goto_cell_after(lnum, before - 1)
    return
  end
  local prev_l = lnum - 1
  if is_table_line(prev_l) and is_separator_line(prev_l) then
    prev_l = prev_l - 1
  end
  if is_table_line(prev_l) then
    local prev_line = vim.fn.getline(prev_l):gsub("%s+$", "")
    local last = prev_line:match(".*()|[^|]*|$")
    goto_cell_after(prev_l, (last or 1) - 1)
  end
end

return {
  -- Out: render-markdown (no heading sizes, colours we did not like).
  { "MeanderingProgrammer/render-markdown.nvim", enabled = false },

  -- In: in-buffer rendering with headings drawn larger via kitty graphics.
  {
    "ETieppo/scaled_markdown.nvim",
    ft = { "markdown", "markdown.mdx" },
    opts = {
      file_types = { "markdown", "markdown.mdx" },
      renderer = "graphics", -- kitty images; falls back to block-art "typeface"
      mods = {
        heading = {
          style = "accent", -- coloured text, no filled pill behind it
          graphics = { font = "Inter:bold" },
          typeface = { font = "Inter:bold" },
          h1 = { fg = c.blue },
          h2 = { fg = c.magenta },
          h3 = { fg = c.cyan },
          h4 = { fg = c.teal },
          h5 = { fg = c.fg_dark },
          h6 = { fg = c.comment, style = "muted" },
        },
        -- tables stay plain text (vim-table-mode keeps them aligned)
        table = { enabled = false },
        -- one colour = no gradient on the code block frame
        code_block = { fg = c.border },
        thematic_break = { character = "─" },
        -- snacks.image already draws images and LaTeX in markdown
        image = { enabled = false },
        latex = { enabled = false },
      },
    },
    config = function(_, opts)
      require("scaled_markdown").setup(opts)
      local on = true
      Snacks.toggle({
        name = "Markdown Rendering",
        get = function()
          return on
        end,
        set = function(state)
          on = state
          vim.cmd("ScaledMarkdown " .. (state and "enable" or "disable"))
        end,
      }):map("<leader>um")
    end,
  },

  -- Tables: vim-table-mode only as the alignment engine, all its maps off.
  {
    "dhruvasagar/vim-table-mode",
    ft = { "markdown", "markdown.mdx" },
    init = function()
      vim.g.table_mode_disable_mappings = 1
      vim.g.table_mode_disable_tableize_mappings = 1
      vim.g.table_mode_corner = "|"
      vim.g.table_mode_corner_corner = "|"
      vim.g.table_mode_header_fillchar = "-"
    end,
  },

  -- Images: <leader>p saves the clipboard image to img/ next to the file
  -- and inserts ![](img/…). Asks for a file name (empty = timestamp).
  {
    "HakonHarnes/img-clip.nvim",
    ft = { "markdown", "markdown.mdx" },
    opts = {
      default = {
        dir_path = "img",
        relative_to_current_file = true,
        use_absolute_path = false,
        prompt_for_file_name = true,
        file_name = "%Y-%m-%d-%H%M%S",
      },
    },
    keys = {
      {
        "<leader>p",
        "<cmd>PasteImage<cr>",
        desc = "Bild aus Zwischenablage einfügen",
        ft = { "markdown", "markdown.mdx" },
      },
    },
  },

  -- Buffer setup: prose wrapping, auto-aligned tables, Tab between cells.
  {
    "LazyVim/LazyVim",
    opts = function()
      local group = vim.api.nvim_create_augroup("markdown_setup", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = { "markdown", "markdown.mdx" },
        callback = function(ev)
          vim.opt_local.wrap = true
          vim.opt_local.linebreak = true
          vim.opt_local.breakindent = true
          vim.opt_local.conceallevel = 2
          -- move by visual line when wrapped
          vim.keymap.set({ "n", "x" }, "j", "gj", { buffer = ev.buf })
          vim.keymap.set({ "n", "x" }, "k", "gk", { buffer = ev.buf })

          -- realign the table you just edited when leaving insert mode
          vim.api.nvim_create_autocmd("InsertLeave", {
            group = group,
            buffer = ev.buf,
            callback = realign,
          })

          -- Tab / Shift-Tab in insert mode: next / previous cell inside a
          -- table, normal behaviour elsewhere. blink.cmp's <Tab> falls back
          -- to these maps when it has nothing to complete or jump to.
          local function cell_map(lhs, fn, outside, desc)
            vim.keymap.set("i", lhs, function()
              if not is_table_line(vim.fn.line(".")) then
                return outside
              end
              vim.schedule(fn)
              return ""
            end, { buffer = ev.buf, expr = true, replace_keycodes = true, desc = desc })
          end
          cell_map("<Tab>", next_cell, "<Tab>", "Table: next cell")
          cell_map("<S-Tab>", prev_cell, "<C-d>", "Table: previous cell")
          cell_map("<CR>", next_row, "<CR>", "Table: next row, same column")

          -- gsc on a selection (or the current line): wrap the lines in a
          -- ``` code block, asks for the language. Content is not indented.
          vim.keymap.set({ "n", "x" }, "gsc", function()
            local first, last = vim.fn.line("v"), vim.fn.line(".")
            if first > last then
              first, last = last, first
            end
            vim.cmd("normal! \27")
            local lang = vim.fn.input("Sprache: ")
            local indent = vim.fn.getline(first):match("^%s*")
            vim.api.nvim_buf_set_lines(0, last, last, false, { indent .. "```" })
            vim.api.nvim_buf_set_lines(0, first - 1, first - 1, false, { indent .. "```" .. lang })
          end, { buffer = ev.buf, desc = "Surround lines with code block" })
        end,
      })
    end,
  },
}
