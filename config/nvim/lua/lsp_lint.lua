-- Formats or checks files with the language servers Neovim attaches to them, so tasks use the same servers, settings,
-- and schemas as the editor. Loads the full Neovim config.
--   nvim --headless +"lua require('lsp_lint')" -- format FILE...   rewrites files the server formats differently
--   nvim --headless +"lua require('lsp_lint')" -- check FILE...    prints warnings and errors, exits 1 if any
-- A file no server attaches to counts as a failure, so a missing server cannot pass silently.

local argv = vim.v.argv
local sep = vim.fn.index(argv, "--")
local mode = argv[sep + 2]
local files = vim.list_slice(argv, sep + 3)

if sep < 0 or (mode ~= "format" and mode ~= "check") then
  io.stderr:write("usage: nvim --headless +\"lua require('lsp_lint')\" -- format|check FILE...\n")
  vim.cmd("cq 2")
end

local failures = 0
for _, file in ipairs(files) do
  vim.cmd.edit(vim.fn.fnameescape(file))
  local buf = vim.api.nvim_get_current_buf()
  -- jsonls and yamlls report diagnostics for every file they check, an empty list when clean
  local reported = false
  vim.api.nvim_create_autocmd("DiagnosticChanged", {
    buffer = buf,
    callback = function()
      reported = true
    end,
  })
  local attached = vim.wait(15000, function()
    return #vim.lsp.get_clients({ bufnr = buf }) > 0
  end, 50)
  if not attached then
    io.stderr:write(file .. ": no language server attached\n")
    failures = failures + 1
  elseif mode == "format" then
    vim.lsp.buf.format({ bufnr = buf, timeout_ms = 10000 })
    if vim.bo[buf].modified then
      vim.cmd("silent write")
      io.stdout:write("formatted " .. file .. "\n")
    end
  else
    if not vim.wait(15000, function()
          return reported
        end, 10) then
      io.stderr:write(file .. ": language server reported no diagnostics\n")
      failures = failures + 1
    end
    for _, d in ipairs(vim.diagnostic.get(buf, { severity = { min = vim.diagnostic.severity.WARN } })) do
      io.stderr:write(string.format("%s:%d:%d: %s\n", file, d.lnum + 1, d.col + 1, d.message))
      failures = failures + 1
    end
  end
  vim.cmd("bwipeout!")
end

vim.cmd(failures > 0 and "cq" or "qa!")
