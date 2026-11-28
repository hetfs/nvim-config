 
-- Stage 09: Language-pack registry.
-- Discover language packs from this configuration only.
-- Stage 11: Aggregate metadata from enabled language packs.
-- Activation is controlled by lua/config/languages.lua.
--
-- Supported language-pack layouts:
--   lua/langs/name.lua
--   lua/langs/name/name.lua
--   lua/langs/group/name.lua
--
-- Feature modules:
--   lua/langs/name/dap.lua
--   lua/langs/name/lsp.lua
--   lua/langs/name/format.lua
--
-- Feature modules are not language-pack entry points.
-- DAP feature modules are loaded independently by config.dap.setup.

local M = {}

local source = debug.getinfo(1, "S").source

assert(
  source:sub(1, 1) == "@",
  "Could not determine the language registry module path"
)

local module_path = vim.fn.resolve(source:sub(2))
local config_root = vim.fn.fnamemodify(module_path, ":p:h:h:h")
local langs_root = vim.fs.joinpath(config_root, "lua", "langs")

-- Explicitly declare grouped language-pack entry points.
--
-- The key is the group directory.
-- Each entry maps:
--   language-pack name = entry-point filename without .lua
--
-- Do not add feature modules such as dap.lua, lsp.lua,
-- or format.lua to this table.
local grouped_packs = {
  c_cpp = {
    c = "c",
    cpp = "cpp",
  },
}

-- Return the absolute root of this Neovim configuration.
function M.root()
  return config_root
end

-- Register a language pack and its module path.
local function register_pack(modules, name, module)
  local existing = modules[name]

  assert(
    existing == nil,
    string.format(
      "Duplicate language-pack entry point '%s' (%s and %s)",
      name,
      existing or "",
      module
    )
  )

  modules[name] = module
end

-- Return sorted keys from a table.
local function sorted_keys(tbl)
  local keys = {}

  for key in pairs(tbl) do
    keys[#keys + 1] = key
  end

  table.sort(keys)

  return keys
end

-- Discover language packs and resolve their module paths.
local function discover_packs()
  local packs = {}
  local modules = {}

  for name, entry_type in vim.fs.dir(langs_root) do
    if entry_type == "file" and name:match("%.lua$") then
      -- Layout: lua/langs/name.lua
      local pack_name = name:gsub("%.lua$", "")

      if pack_name ~= "init" then
        register_pack(
          modules,
          pack_name,
          "langs." .. pack_name
        )
      end

    elseif entry_type == "directory" then
      local directory = vim.fs.joinpath(langs_root, name)

      -- Layout: lua/langs/group/name.lua
      --
      -- Grouped directories are discovered exclusively through
      -- the explicit grouped_packs table above.
      --
      -- This prevents feature-only directories and arbitrary
      -- feature modules from becoming language packs.
      local group = grouped_packs[name]

      if group then
        for _, pack_name in ipairs(sorted_keys(group)) do
          local entry_name = group[pack_name]

          assert(
            type(entry_name) == "string" and entry_name ~= "",
            string.format(
              "Invalid grouped language-pack entry for '%s'",
              pack_name
            )
          )

          local entry_path = vim.fs.joinpath(
            directory,
            entry_name .. ".lua"
          )

          assert(
            vim.fn.filereadable(entry_path) == 1,
            string.format(
              "Grouped language pack '%s' is missing its entry point: %s",
              pack_name,
              entry_path
            )
          )

          register_pack(
            modules,
            pack_name,
            "langs." .. name .. "." .. entry_name
          )
        end

      else
        -- Layout: lua/langs/name/name.lua
        --
        -- The matching name.lua file is the language-pack
        -- entry point. Other files in this directory are
        -- feature modules or helpers.
        local nested_entry = vim.fs.joinpath(
          directory,
          name .. ".lua"
        )

        if vim.fn.filereadable(nested_entry) == 1 then
          register_pack(
            modules,
            name,
            "langs." .. name .. "." .. name
          )
        end
      end
    end
  end

  for name in pairs(modules) do
    packs[#packs + 1] = name
  end

  table.sort(packs)

  return packs, modules
end

-- Resolve enabled language packs from configuration.
local function get_enabled_packs()
  local config = require("config.languages")

  assert(
    type(config) == "table",
    "Language configuration must return a table"
  )

  assert(
    type(config.packs) == "table",
    "Language configuration must define a 'packs' table"
  )

  local discovered, modules = discover_packs()
  local known = {}

  for _, name in ipairs(discovered) do
    known[name] = true
  end

  -- Validate activation entries, including disabled entries.
  for name, enabled in pairs(config.packs) do
    assert(
      type(name) == "string" and name ~= "",
      "Language-pack configuration keys must be non-empty strings"
    )

    assert(
      type(enabled) == "boolean",
      string.format(
        "Language-pack configuration for '%s' must be boolean",
        name
      )
    )

    assert(
      known[name],
      string.format(
        "Unknown language pack '%s' in language configuration",
        name
      )
    )
  end

  local packs = {}

  -- Preserve deterministic discovery order.
  for _, name in ipairs(discovered) do
    if config.packs[name] == true then
      packs[#packs + 1] = name
    end
  end

  return packs, modules
end

-- Check whether a language pack is enabled.
function M.is_enabled(name)
  assert(
    type(name) == "string" and name ~= "",
    "Language-pack name must be a non-empty string"
  )

  local packs = get_enabled_packs()

  for _, enabled_name in ipairs(packs) do
    if enabled_name == name then
      return true
    end
  end

  return false
end

-- Run optional setup functions from enabled language packs.
-- Metadata-only packs do not need to implement setup().
function M.setup()
  local packs, modules = get_enabled_packs()

  for _, name in ipairs(packs) do
    local pack = require(modules[name])

    assert(
      type(pack) == "table",
      string.format(
        "Language pack '%s' must return a table",
        modules[name]
      )
    )

    if pack.setup ~= nil then
      assert(
        type(pack.setup) == "function",
        string.format(
          "Language pack '%s': setup must be a function",
          modules[name]
        )
      )

      pack.setup()
    end
  end
end

-- Collect metadata declared by enabled language packs.
-- Each key must have exactly one owning pack.
-- Disabled packs do not contribute metadata.
function M.collect(field)
  assert(
    type(field) == "string" and field ~= "",
    "field must be a non-empty string"
  )

  local merged = {}
  local packs, modules = get_enabled_packs()

  for _, name in ipairs(packs) do
    local pack = require(modules[name])

    assert(
      type(pack) == "table",
      string.format(
        "Language pack '%s' must return a table",
        modules[name]
      )
    )

    local metadata = pack[field]

    if metadata ~= nil then
      assert(
        type(metadata) == "table",
        string.format(
          "Language pack '%s': '%s' must be a table",
          modules[name],
          field
        )
      )

      for key, value in pairs(metadata) do
        assert(
          type(key) == "string" and key ~= "",
          string.format(
            "Language pack '%s': '%s' keys must be non-empty strings",
            modules[name],
            field
          )
        )

        assert(
          rawget(merged, key) == nil,
          string.format(
            "Language packs define '%s' for '%s' more than once",
            field,
            key
          )
        )

        merged[key] = value
      end
    end
  end

  return merged
end

return M
