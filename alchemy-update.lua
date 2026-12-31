-- Online installer / updater

local component = require("component")
local filesystem = require("filesystem")

local SOURCE = "https://raw.githubusercontent.com/751less/gtnh-oc-auto-alchemy/main/"
local TARGET = "/home"
local TEMP_SUFFIX = ".download"
local DIRECTORIES = {
  "src",
  "src/lib",
}
local FILES = {
  "alchemy.lua",
  "diagnose.lua",
  "src/recipes.lua",
  "src/lib/alchemy_config.lua",
  "src/lib/alchemy_constants.lua",
  "src/lib/alchemy_controller.lua",
  "src/lib/alchemy_dialogs.lua",
  "src/lib/alchemy_hardware.lua",
  "src/lib/alchemy_inventory.lua",
  "src/lib/alchemy_keys.lua",
  "src/lib/alchemy_locale.lua",
  "src/lib/alchemy_recipes.lua",
  "src/lib/alchemy_redstone.lua",
  "src/lib/alchemy_runtime.lua",
  "src/lib/alchemy_screen.lua",
  "src/lib/alchemy_setup.lua",
  "src/lib/alchemy_text.lua",
  "src/lib/alchemy_view.lua",
}

local function removeFile(path)
  if not filesystem.exists(path) then
    return true
  end
  local ok, removed, reason = pcall(filesystem.remove, path)
  if not ok then
    return nil, tostring(removed)
  end
  if not removed then
    return nil, tostring(reason or "remove failed")
  end
  return true
end

local function cleanup()
  for _, relative in ipairs(FILES) do
    removeFile(TARGET .. "/" .. relative .. TEMP_SUFFIX)
  end
end

local function ensureDirectory(path)
  if filesystem.exists(path) then
    if filesystem.isDirectory(path) then
      return true
    end
    return nil, path .. " is not a directory"
  end
  local ok, created, reason = pcall(filesystem.makeDirectory, path)
  if not ok then
    return nil, tostring(created)
  end
  if not created then
    return nil, tostring(reason or "cannot create directory")
  end
  return true
end

local function ensureDirectories()
  if not filesystem.exists(TARGET) or not filesystem.isDirectory(TARGET) then
    return nil, TARGET .. " is not available"
  end
  for _, relative in ipairs(DIRECTORIES) do
    local ready, directoryError = ensureDirectory(TARGET .. "/" .. relative)
    if not ready then
      return nil, directoryError
    end
  end
  return true
end

local function download(internet, relative)
  local url = SOURCE .. relative
  local target = TARGET .. "/" .. relative
  local temp = target .. TEMP_SUFFIX
  local requestOk, response = pcall(internet.request, url, nil, {
    ["user-agent"] = "gtnh-oc-auto-alchemy-updater",
  })
  if not requestOk then
    return nil, tostring(response)
  end

  local file, openError = filesystem.open(temp, "wb")
  if not file then
    pcall(function()
      response.close()
    end)
    return nil, tostring(openError)
  end

  local size = 0
  local ok, failure = pcall(function()
    for chunk in response do
      if #chunk > 0 then
        local written, writeError = file:write(chunk)
        if not written then
          error(writeError or "write failed")
        end
        size = size + #chunk
      end
    end
  end)
  file:close()
  if not ok then
    pcall(function()
      response.close()
    end)
    removeFile(temp)
    return nil, tostring(failure)
  end
  if size == 0 then
    removeFile(temp)
    return nil, "empty response"
  end
  return temp
end

local function update()
  if not component.isAvailable("internet") then
    return nil, "Internet Card is required"
  end
  local internet = require("internet")
  local ready, directoryError = ensureDirectories()
  if not ready then
    return nil, directoryError
  end

  cleanup()
  for _, relative in ipairs(FILES) do
    io.write("Downloading " .. relative .. "... ")
    local temp, downloadError = download(internet, relative)
    if not temp then
      io.write("failed\n")
      cleanup()
      return nil, relative .. ": " .. tostring(downloadError)
    end
    io.write("ok\n")
  end

  for _, relative in ipairs(FILES) do
    local target = TARGET .. "/" .. relative
    local temp = target .. TEMP_SUFFIX
    local removed, removeError = removeFile(target)
    if not removed then
      cleanup()
      return nil, relative .. ": " .. removeError
    end
    local ok, renamed, renameError = pcall(filesystem.rename, temp, target)
    if not ok then
      cleanup()
      return nil, relative .. ": " .. tostring(renamed)
    end
    if not renamed then
      cleanup()
      return nil, relative .. ": " .. tostring(renameError or "rename failed")
    end
  end
  return #FILES
end

local ok, count, err = pcall(update)
if not ok then
  io.stderr:write("Update failed: " .. tostring(count) .. "\n")
elseif not count then
  io.stderr:write("Update failed: " .. tostring(err) .. "\n")
else
  io.write("Updated " .. tostring(count) .. " files in " .. TARGET .. ".\n")
end
