---@alias Colorscheme { active: boolean, repo: string, setup?: table }
---@type table<string, Colorscheme>
local colorschemes = {
  gruvbox = {
    active = false,
    repo = "ellisonleao/gruvbox.nvim",
  },
  onedark = {
    active = true,
    repo = "navarasu/onedark.nvim",
    setup = { style = "warmer", },
  },
  tokyonight = {
    active = false,
    repo = "folke/tokyonight.nvim",
  },
}


local plugins = {

  {
    "andymass/vim-matchup",
    event = "VeryLazy",
    opts = { treesitter = { stopline = 1000, }, },
  },

  {
    "stevearc/aerial.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons",
    },
    keys = require("plugins.aerial").aerial_keys(),
    opts = require("plugins.aerial").aerial_opts(),
  },

  {
    "b0o/incline.nvim",
    dependencies = "nvim-tree/nvim-web-devicons",
    event = "VeryLazy",
    init = function() vim.o.laststatus = 3 end,
    opts = {},
  },

  {
    "b0o/schemastore.nvim",
    lazy = true,
  },

  {
    "Cannon07/code-preview.nvim",
    config = function()
      require("code-preview").setup()
    end,
  },

  {
    "folke/snacks.nvim",
    dependencies = {
      "folke/todo-comments.nvim",
      "nvim-tree/nvim-web-devicons",
    },
    keys = require("plugins.snacks").snack_keys(),
    lazy = false,
    opts = require("plugins.snacks").snack_opts(),
  },

  {
    "folke/todo-comments.nvim",
    dependencies = "nvim-lua/plenary.nvim",
    opts = {},
  },

  {
    "folke/trouble.nvim",
    dependencies = "nvim-tree/nvim-web-devicons",
    opts = {},
    cmd = "Trouble",
    keys = require("plugins.trouble").trouble_keys(),
  },

  {
    "j-hui/fidget.nvim",
    opts = {
      progress = {
        poll_rate = 2,
        ignore_done_already = true,
        display = {
          done_ttl = 0.5,
        },
      },
    },
  },

  {
    "kylechui/nvim-surround",
    event = "VeryLazy",
    opts = {},
  },

  {
    "L3MON4D3/LuaSnip",
    build = "make install_jsregexp",
    version = "v2.*",
    lazy = true,
  },

  {
    "mason-org/mason.nvim",
    dependencies = {
      "b0o/schemastore.nvim",
      "j-hui/fidget.nvim",
      "neovim/nvim-lspconfig",
    },
    config = function(opts)
      require("mason").setup()
      require("lsp").setup_local_lsps()
    end,
    opts = {},
  },

  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "theHamsta/nvim-dap-virtual-text",
      "mfussenegger/nvim-dap-python",
      "nvim-neotest/nvim-nio",
    },
    keys = require("plugins.dap").dap_keys(),
    config = function()
      require("plugins.dap").dap_config()
    end,
  },

  {
    "mrcjkb/rustaceanvim",
    ft = "rust",
    version = "^9",
  },

  {
    "catgoose/nvim-colorizer.lua",
    event = "VeryLazy",
    config = function() require("colorizer").setup() end,
  },

  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "nvim-neotest/neotest-python",
      "haydenmeade/neotest-jest",
      "mrcjkb/rustaceanvim",
    },
    keys = require("plugins.neotest").neotest_keys(),
    config = function()
      require("neotest").setup(require("plugins.neotest").neotest_opts())
    end,
  },

  {
    "nvim-tree/nvim-web-devicons",
    build = function() require("nvim-web-devicons").get_icons() end,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install(
        require("plugins.treesitter").parsers,
        { force = false }
      )
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-context",
    dependencies = { "nvim-treesitter/nvim-treesitter", },
    event = "VeryLazy",
    opts = { max_lines = 3, },
  },

  {
    "Olical/conjure",
    ft = "clojure",
  },

  {
    "saghen/blink.cmp",
    dependencies = {
      "L3MON4D3/LuaSnip",
      "rafamadriz/friendly-snippets",
    },
    event = "InsertEnter",
    opts = require("plugins.blink").blink_opts(),
    version = "*",
  },

}

-- fzf's vim plugin comes with the system install (e.g. Homebrew); add it only if present
local fzf_spec = require("plugins.fzf").fzf_spec()
if fzf_spec then
  table.insert(plugins, fzf_spec)
end


----
-- Install and activate package manager
-- (Almost) copy-pasted from https://github.com/folke/lazy.nvim
----

if vim.g.lazy_did_setup then
  return {}
end

local lazyroot = vim.fn.stdpath("data") .. "/lazy"
local lazypath = lazyroot .. "/lazy.nvim"

if vim.fn.isdirectory(lazypath) == 0 then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo(
      {
        { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
        { out,                            "WarningMsg" },
        { "\nPress any key to exit..." },
      },
      true,
      {}
    )
    vim.fn.getchar()
    os.exit(1)
  end
end

vim.opt.rtp:prepend(lazypath)


----
-- Colorschemes are rather special in lazy; handle them specially
----

local active_colorscheme = vim.iter(colorschemes):find(
---@param spec Colorscheme
  function(_, spec) return spec.active end
)
if not active_colorscheme then
  error("No active colorscheme found")
end

local colorscheme_specs = vim.iter(colorschemes):map(
---@param name string
---@param spec Colorscheme
  function(name, spec)
    ---@diagnostic disable-next-line: missing-return-value -- map's annotation wants a key and value; totable() needs one
    return {
      spec.repo,
      config = function()
        require(name).setup(spec.setup or {})
        require(name).load()
      end,
      lazy = not spec.active,
      priority = 1000,
    }
  end
):totable()

----
-- Install plugins
----

-- Headless runs (format tasks, `Lazy! sync`) only need the language servers; everything else is for the editor.
-- lazy.nvim keeps a plugin installed when its `cond` is false, so syncing from a headless run removes nothing
local headless = #vim.api.nvim_list_uis() == 0
local headless_plugins = {
  ["lazy.nvim"] = true,
  ["mason.nvim"] = true,
  ["nvim-lspconfig"] = true,
  ["nvim-treesitter"] = true,
  ["schemastore.nvim"] = true,
}

require("lazy").setup({
  change_detection = { notify = false, },
  checker = { notify = false, },
  defaults = {
    cond = function(plugin) return not headless or headless_plugins[plugin.name] == true end,
  },
  install = { colorscheme = { active_colorscheme, }, },
  lockfile = lazyroot .. "/lazy-lock.json",
  spec = { colorscheme_specs, plugins, }
})
