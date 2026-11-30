local M = {}

function M.snack_keys()
  return {
    { "<leader>f",  function() Snacks.picker.smart() end, },
    { "<leader>ff", function() Snacks.picker.files() end, },
    { "<leader>fg", function() Snacks.picker.git_files() end, },
    { "<leader>fb", function() Snacks.picker.buffers() end, },
    { "<leader>fp", function() Snacks.picker.explorer() end, },
    { "<leader>ft", function() Snacks.picker.explorer({ cwd = vim.fn.expand("%:p:h") }) end, },
    { "<leader>fr", function() Snacks.picker.recent() end, },
    { "<leader>ss", function() Snacks.picker.grep() end, },
    { "<leader>sw", function() Snacks.picker.grep_word() end, },
    { "<leader>st", function() Snacks.picker.todo_comments() end, },
    { "<leader>t",  function() Snacks.terminal.toggle() end,                                       mode = { "n", "t", "v", }, },
    { "<leader>c",  function() Snacks.terminal.toggle("pi", { win = { position = "float" } }) end, mode = { "n", "t", }, },
  }
end

function M.snack_opts()
  return {
    bigfile = { enabled = true, },
    explorer = { enabled = true, },
    indent = { enabled = true, },
    input = { enabled = true, },
    notifier = { enabled = true, },
    picker = {
      enabled = true,
      hidden = true,
      ignored = true,
      matcher = {
        cwd_bonus = true,
        frecency = true,
      },
      sources = {
        explorer = {
          hidden = true,
          replace_netrw = true,
        },
        files = {
          hidden = true,
          follow = true,
        },
        smart = {
          multi = { "buffers", "recent", "files", "git_files", },
        },
      },
      win = {
        input = {
          keys = {
            ["<esc>"] = { "close", mode = { "i", "n", } },
          },
        },
      },
    },
    statuscolumn = { enabled = true, },
  }
end

return M
