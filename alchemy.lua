-- Ballad of Alchemy automation - OpenComputers entry point

local function scriptDirectory()
  local ok, info = pcall(function()
    return debug.getinfo(1, "S")
  end)
  local source = ok and info and info.source or ""
  if source:sub(1, 1) == "@" or source:sub(1, 1) == "=" then
    source = source:sub(2)
  end
  local directory = source:match("^(.*)[/\\][^/\\]+$")
  if directory and directory ~= "" then
    return directory
  end

  local okShell, shell = pcall(require, "shell")
  if okShell and shell and shell.getWorkingDirectory then
    local okCwd, cwd = pcall(shell.getWorkingDirectory)
    if okCwd and type(cwd) == "string" and cwd ~= "" then
      return cwd
    end
  end
  return "."
end

local BASE_DIR = scriptDirectory()
local LIB_DIR = BASE_DIR .. "/src/lib"
local SRC_DIR = BASE_DIR .. "/src"
package.path = LIB_DIR .. "/?.lua;" .. SRC_DIR .. "/?.lua;" .. package.path

local term = require("term")
local event = require("event")
local component = require("component")
local filesystem = require("filesystem")

local Locale = require("alchemy_locale")
local Text = require("alchemy_text")
local View = require("alchemy_view")
local Dialogs = require("alchemy_dialogs")
local Inventory = require("alchemy_inventory")
local Hardware = require("alchemy_hardware")
local Redstone = require("alchemy_redstone")
local Config = require("alchemy_config")
local RecipeBook = require("alchemy_recipes")
local Setup = require("alchemy_setup")
local Screen = require("alchemy_screen")
local Runtime = require("alchemy_runtime")

local locale = Locale.new()
local text = Text.new(locale)
local view = View.new({ text = text, term = term })
local state = { running = true }

local config = Config.new({
  locale = locale,
  filesystem = filesystem,
  path = BASE_DIR .. "/alchemy.cfg",
})

local redstone = Redstone.new({ component = component })
local inventory = Inventory.new({ locale = locale })
local hardware = Hardware.new({
  component = component,
  inventory = inventory,
  locale = locale,
})
local dialogs = Dialogs.new({
  state = state,
  locale = locale,
  text = text,
  term = term,
  event = event,
})
local setup = Setup.new({
  state = state,
  locale = locale,
  text = text,
  view = view,
  term = term,
  event = event,
  hardware = hardware,
  config = config,
  redstone = redstone,
  dialogs = dialogs,
})
local screen = Screen.new({
  locale = locale,
  text = text,
  view = view,
  term = term,
})

local okLoad, recipeData = pcall(require, "recipes")
local recipes, recipeError = nil, nil
if okLoad then
  local okBook, book, bookError = pcall(RecipeBook.new, recipeData)
  if okBook then
    recipes, recipeError = book, bookError
  else
    recipes, recipeError = nil, tostring(book)
  end
else
  recipeError = tostring(recipeData)
end
if not recipes then
  term.clear()
  term.setCursor(1, 1)
  local messages = {}
  for _, language in ipairs(locale.order) do
    locale:set(language)
    messages[#messages + 1] = locale:t("recipe_data_error", {
      reason = tostring(recipeError),
    })
  end
  locale:set(locale.default)
  term.write(table.concat(messages, "\n") .. "\n")
  return
end

local runtime = Runtime.new({
  locale = locale,
  term = term,
  event = event,
  state = state,
  config = config,
  hardware = hardware,
  setup = setup,
  screen = screen,
  recipes = recipes,
  inventory = inventory,
  redstone = redstone,
})
runtime:start()
