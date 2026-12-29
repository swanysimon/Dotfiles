local M = {}

vim.lsp.config("*", { flags = { debounce_text_changes = 250 }, })

local callable_cmd_executables = {
  jsonls = "vscode-json-language-server",
  yamlls = "yaml-language-server",
}

local function affected_uris(edit)
  local uris = {}
  if edit.changes then
    for uri in pairs(edit.changes) do
      uris[uri] = true
    end
  end
  if edit.documentChanges then
    for _, change in ipairs(edit.documentChanges) do
      if change.textDocument then
        uris[change.textDocument.uri] = true
      elseif change.kind == "rename" then
        uris[change.newUri] = true
      elseif change.uri then
        uris[change.uri] = true
      end
    end
  end
  return uris
end

local orig_apply_edit = vim.lsp.handlers["workspace/applyEdit"]
vim.lsp.handlers["workspace/applyEdit"] = function(err, result, ctx, config)
  local uris = result and result.edit and affected_uris(result.edit) or {}
  orig_apply_edit(err, result, ctx, config)
  for uri in pairs(uris) do
    local bufnr = vim.uri.to_buf(uri)
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].modified then
      vim.api.nvim_buf_call(bufnr, function() vim.cmd("write") end)
    end
  end
end


local function is_cursor_at_definition(definitions, bufnr)
  local current_pos = vim.api.nvim_win_get_cursor(0)
  local current_uri = vim.uri.from_buf(bufnr)

  for _, def in ipairs(definitions) do
    local def_uri = def.uri or def.targetUri
    local def_range = def.range or def.targetRange or def.targetSelectionRange

    if def_uri == current_uri and def_range then
      local def_start = def_range.start
      local def_end = def_range["end"]

      -- Check if cursor is within definition range (0-indexed to 1-indexed conversion)
      if current_pos[1] - 1 >= def_start.line and current_pos[1] - 1 <= def_end.line then
        if current_pos[1] - 1 == def_start.line and current_pos[2] < def_start.character then
          -- Before definition on same line
        elseif current_pos[1] - 1 == def_end.line and current_pos[2] > def_end.character then
          -- After definition on same line
        else
          return true
        end
      end
    end
  end

  return false
end

local dedup = {
  transform = function(item, ctx)
    local key = (item.file or "") .. ":" .. (item.pos and item.pos[1] or "")
    if ctx.meta[key] then return false end
    ctx.meta[key] = true
  end,
}

local function definition_or_usages(client, bufnr)
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)

  vim.lsp.buf_request(
    bufnr,
    "textDocument/definition",
    params,
    function(err, definitions)
      if err
          or not definitions
          or vim.tbl_isempty(definitions)
          or is_cursor_at_definition(definitions, bufnr) then
        Snacks.picker.lsp_references(dedup)
        return
      else
        Snacks.picker.lsp_definitions(dedup)
      end
    end)
end

local function set_lsp_keymaps(client, bufnr)
  local function map(keys, func)
    vim.keymap.set("n", keys, func, { buffer = bufnr })
  end

  -- navigation
  map("gD", function() Snacks.picker.lsp_declarations(dedup) end)
  map("gd", function() Snacks.picker.lsp_definitions(dedup) end)
  map("gi", function() Snacks.picker.lsp_implementations(dedup) end)
  map("gr", function() Snacks.picker.lsp_references(dedup) end)
  map("gt", function() Snacks.picker.lsp_type_definitions(dedup) end)

  -- IntelliJ CMD-B style: context-aware definition/usage navigation
  map("gb", function() definition_or_usages(client, bufnr) end)

  -- documentation
  map("K", vim.lsp.buf.hover)
  map("<leader>k", vim.lsp.buf.signature_help)

  -- actions
  map("<leader>a", vim.lsp.buf.code_action)
  map("<leader>r", vim.lsp.buf.rename)

  -- workspace management
  map("<leader>wa", vim.lsp.buf.add_workspace_folder)
  map("<leader>wr", vim.lsp.buf.remove_workspace_folder)

  -- diagnostics
  map("<leader>d", vim.diagnostic.open_float)
  map("<leader>ds", function() Snacks.picker.diagnostics({ buf = 0 }) end)
  map("<leader>dw", function() Snacks.picker.diagnostics() end)

  -- LSP SymbolKind enum: Class=5, Interface=11, Struct=23, Enum=10
  map("<leader>sy", function() Snacks.picker.lsp_workspace_symbols({ kinds = { 5, 10, 11, 23 } }) end)

  -- LSP SymbolKind enum: Function=12, Method=6, Constructor=9, Variable=13, Constant=14
  map("<leader>sf", function() Snacks.picker.lsp_workspace_symbols({ kinds = { 12, 6, 9, 13, 14 } }) end)
end

local lsp_autoformat_augroup = vim.api.nvim_create_augroup("lsp_autoformat", {})
local lsp_augroup = vim.api.nvim_create_augroup("lsp_attach", { clear = true, })
local highlight_augroup = vim.api.nvim_create_augroup("lsp_document_highlight", {})

local function enable_format_on_save(client, bufnr)
  if client:supports_method("textDocument/formatting") then
    vim.api.nvim_clear_autocmds({ group = lsp_autoformat_augroup, buffer = bufnr })
    vim.api.nvim_create_autocmd(
      { "BufWritePre", },
      {
        group = lsp_autoformat_augroup,
        buffer = bufnr,
        callback = function()
          vim.lsp.buf.format({ bufnr = bufnr, timeout_ms = 3000, })
        end,
      })
  end
end

vim.api.nvim_create_autocmd(
  { "LspAttach", },
  {
    group = lsp_augroup,
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if not client then
        return
      end

      local bufnr = args.buf
      set_lsp_keymaps(client, bufnr)
      enable_format_on_save(client, bufnr)

      if client:supports_method("textDocument/foldingRange") then
        vim.wo.foldexpr = "v:lua.vim.lsp.foldexpr()"
      end

      if client.server_capabilities.inlayHintProvider then
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr, })
      end

      if client:supports_method("textDocument/documentHighlight") then
        vim.api.nvim_clear_autocmds({ buffer = bufnr, group = highlight_augroup })
        vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
          buffer = bufnr,
          group = highlight_augroup,
          callback = vim.lsp.buf.document_highlight,
        })
        vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
          buffer = bufnr,
          group = highlight_augroup,
          callback = vim.lsp.buf.clear_references,
        })
      end
    end,
  }
)

-- Filter out hints with out-of-range positions before passing to the original handler.
-- Avoids the col-out-of-range error (https://github.com/neovim/neovim/issues/36318) while
-- still calling orig_handler so stale hints are properly cleared on each update.
local orig_handler = vim.lsp.handlers["textDocument/inlayHint"]
vim.lsp.handlers["textDocument/inlayHint"] = function(err, result, ctx, config)
  if err then
    return
  end
  if result then
    local bufnr = vim.uri.to_buf(ctx.params.textDocument.uri)
    local line_count = vim.api.nvim_buf_line_count(bufnr)
    result = vim.tbl_filter(function(hint)
      local line = hint.position.line
      if line >= line_count then return false end
      local text = vim.api.nvim_buf_get_lines(bufnr, line, line + 1, false)[1] or ""
      return hint.position.character <= #text
    end, result)
  end
  orig_handler(err, result, ctx, config)
end

vim.api.nvim_create_autocmd(
  { "LspDetach", },
  {
    group = lsp_augroup,
    callback = function(args)
      local bufnr = args.buf
      local clients = vim.lsp.get_clients({ bufnr = bufnr })

      if not vim.iter(clients):find(
          ---@param client vim.lsp.Client
            function(client) return client:supports_method("textDocument/formatting") end
          ) then
        vim.api.nvim_clear_autocmds({ group = lsp_autoformat_augroup, buffer = bufnr })
      end

      if not vim.iter(clients):find(
          ---@param client vim.lsp.Client
            function(client) return client.server_capabilities.inlayHintProvider ~= nil end
          ) then
        vim.lsp.inlay_hint.enable(false, { bufnr = bufnr, })
      end

      vim.api.nvim_clear_autocmds({ buffer = bufnr, group = highlight_augroup })
      vim.lsp.buf.clear_references()
    end,
  }
)


local function find_lsp_executable(executable_name)
  if not executable_name then
    return nil
  end

  local function get_executable(path) return vim.fn.executable(path) == 1 and path or nil end

  local node_bin_path = vim.fn.findfile(
    "node_modules/.bin/" .. executable_name,
    vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":h") .. ";" .. vim.fn.expand("~")
  )
  return get_executable(node_bin_path) or get_executable(executable_name)
end


local function enable_lsp(server_name, is_mason_managed)
  local ok, lsp_config = pcall(function() return vim.lsp.config[server_name] end)
  if not ok or not lsp_config or not lsp_config.cmd then
    -- bad and/or unknown server name, or error accessing config
    return
  end

  if #vim.lsp.get_clients({ name = server_name }) > 0 then
    -- already a running instance of the server
    return
  end

  if is_mason_managed then
    -- trust Mason to know what it's doing
    vim.lsp.enable(server_name)
    return
  end

  if vim.is_callable(lsp_config.cmd) then
    local exe_name = callable_cmd_executables[server_name] or server_name
    if find_lsp_executable(exe_name) then
      vim.lsp.enable(server_name)
    end
    return
  end

  local executable_name = lsp_config.cmd[1]
  local local_executable = find_lsp_executable(executable_name)
  if not local_executable then
    return
  end

  if local_executable ~= executable_name then
    -- replace the executable with the path found on the system
    local local_cmd = vim.tbl_extend("force", {}, lsp_config.cmd)
    local_cmd[1] = local_executable
    vim.lsp.config(server_name, { cmd = local_cmd })
  end

  vim.lsp.enable(server_name)
end


function M.setup_local_lsps()
  local registry = require("mason-registry")
  local mason_servers = registry.get_installed_package_names()
  local server_names = {}

  for _, mason_spec in ipairs(registry.get_all_package_specs()) do
    local server_name = vim.tbl_get(mason_spec, "neovim", "lspconfig")
    if server_name ~= nil and server_name ~= "systemd_ls" and server_name ~= "rust_analyzer" then
      server_names[server_name] = vim.tbl_contains(mason_servers, mason_spec.name)
    end
  end

  for _, path in ipairs(vim.api.nvim_get_runtime_file("lsp/*.lua", true)) do
    local server_name = vim.fn.fnamemodify(path, ":t:r")
    if server_names[server_name] == nil then
      server_names[server_name] = false
    end
  end

  for server_name, is_mason_managed in pairs(server_names) do
    enable_lsp(server_name, is_mason_managed)
  end
end

return M
