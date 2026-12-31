-- Configuration file

local C = require("alchemy_constants")
local Config = {}

local ROLE_SIDE_KEYS = {}
for _, role in ipairs(C.MANUAL_ROLES) do
  ROLE_SIDE_KEYS[role.key] = true
end

function Config.new(options)
  options = options or {}
  local self = {}
  local locale = options.locale
  local filesystem = options.filesystem or require("filesystem")
  local CONFIG_PATH = options.path
    or ((options.baseDir or ".") .. "/alchemy.cfg")

  local t = function(...)
    return locale:t(...)
  end

  local function trim(value)
    return (tostring(value):gsub("^%s+", ""):gsub("%s+$", ""))
  end

  local function defaultConfig()
    return {
      language = locale.default,
      pollTicks = C.DEFAULT_POLL_TICKS,
    }
  end

  local function validate(cfg, requireComplete)
    if type(cfg) ~= "table" then
      return nil, t("config_error_config")
    end
    if not locale.supported[cfg.language] then
      return nil, t("config_error_language")
    end
    if not C.isInteger(cfg.pollTicks)
        or cfg.pollTicks < C.MIN_POLL_TICKS
        or cfg.pollTicks > C.MAX_POLL_TICKS then
      return nil, t("config_error_poll", {
        min = C.MIN_POLL_TICKS,
        max = C.MAX_POLL_TICKS,
      })
    end
    local redstoneAddress = cfg.redstoneAddress
    if redstoneAddress == "" then
      redstoneAddress = nil
    end
    if redstoneAddress ~= nil then
      if type(redstoneAddress) ~= "string" then
        return nil, t("config_error_redstone_address")
      end
      if not C.isSide(cfg.redstoneSide) then
        return nil, t("config_error_redstone_side")
      end
      cfg.redstoneAddress = redstoneAddress
    else
      cfg.redstoneAddress = nil
      cfg.redstoneSide = nil
    end
    for _, role in ipairs(C.MANUAL_ROLES) do
      local side = cfg[role.key]
      if side == nil then
        if requireComplete then
          return nil, t(role.missingKey)
        end
      elseif not C.isSide(side) then
        return nil, t("config_error_side_range", { name = role.key })
      end
    end
    for first = 1, #C.MANUAL_ROLES do
      local firstSide = cfg[C.MANUAL_ROLES[first].key]
      if firstSide ~= nil then
        for second = first + 1, #C.MANUAL_ROLES do
          local secondSide = cfg[C.MANUAL_ROLES[second].key]
          if secondSide ~= nil and firstSide == secondSide then
            return nil, t("config_error_role_sides_distinct")
          end
        end
      end
    end
    return true
  end

  local function readTextFile(path)
    local ok, file, openError = pcall(filesystem.open, path, "r")
    if not ok then
      return nil, tostring(file)
    end
    if not file then
      return nil, openError or t("error_open_file")
    end
    local chunks = {}
    while true do
      local okRead, chunk, readError = pcall(file.read, file, 4096)
      if not okRead then
        pcall(file.close, file)
        return nil, tostring(chunk)
      end
      if chunk == nil then
        if readError ~= nil then
          pcall(file.close, file)
          return nil, tostring(readError)
        end
        break
      end
      chunks[#chunks + 1] = chunk
    end
    pcall(file.close, file)
    return table.concat(chunks)
  end

  local function writeTextFile(path, content)
    local ok, file, openError = pcall(filesystem.open, path, "w")
    if not ok then
      return false, tostring(file)
    end
    if not file then
      return false, openError or t("error_open_file_write")
    end
    local okWrite, writeResult, writeError = pcall(file.write, file, content)
    pcall(file.close, file)
    if not okWrite then
      return false, tostring(writeError or writeResult)
    end
    if writeResult ~= true then
      return false, tostring(writeError or t("error_write_failed"))
    end
    return true
  end

  local function parseConfigText(content)
    local cfg = defaultConfig()
    local lineNumber = 0
    for rawLine in (content .. "\n"):gmatch("([^\n]*)\n") do
      lineNumber = lineNumber + 1
      local line = trim(rawLine:gsub("\r$", ""))
      if line ~= "" and line:sub(1, 1) ~= "#" then
        local key, value = line:match("^([%w_]+)%s*=%s*(.-)%s*$")
        if not key then
          return nil, t("error_line_format", { line = lineNumber })
        end
        if key == "version" then
          if value ~= "3" then
            return nil, t("error_config_version")
          end
        elseif key == "language" then
          cfg.language = value
        elseif ROLE_SIDE_KEYS[key] then
          local number = tonumber(value)
          if not C.isInteger(number) then
            return nil, t("error_not_integer", { key = key })
          end
          cfg[key] = number
        elseif key == "pollTicks" then
          local number = tonumber(value)
          if not C.isInteger(number) then
            return nil, t("error_not_integer", { key = key })
          end
          cfg.pollTicks = number
        elseif key == "redstoneAddress" then
          if value ~= "" then
            cfg.redstoneAddress = value
          end
        elseif key == "redstoneSide" then
          local number = tonumber(value)
          if not C.isInteger(number) then
            return nil, t("error_not_integer", { key = key })
          end
          cfg.redstoneSide = number
        end
      end
    end

    local ok, validationError = validate(cfg, false)
    if not ok then
      return nil, validationError
    end
    return cfg
  end

  local function exists()
    local ok, result = pcall(filesystem.exists, CONFIG_PATH)
    return ok and result == true
  end

  local function load()
    if not exists() then
      return nil, t("config_missing")
    end
    local content, readError = readTextFile(CONFIG_PATH)
    if not content then
      return nil, t("error_read_failed", { reason = readError })
    end
    local cfg, parseError = parseConfigText(content)
    if not cfg then
      return nil, parseError
    end
    return cfg
  end

  local function save(cfg)
    local ok, validationError = validate(cfg, true)
    if not ok then
      return false, validationError
    end
    local lines = {
      "version=3",
      "language=" .. cfg.language,
    }
    for _, role in ipairs(C.MANUAL_ROLES) do
      lines[#lines + 1] = role.key .. "=" .. tostring(cfg[role.key])
    end
    lines[#lines + 1] = "pollTicks=" .. tostring(cfg.pollTicks)
    if cfg.redstoneAddress ~= nil then
      lines[#lines + 1] = "redstoneAddress=" .. tostring(cfg.redstoneAddress)
      lines[#lines + 1] = "redstoneSide=" .. tostring(cfg.redstoneSide)
    end
    local saved, writeError = writeTextFile(
      CONFIG_PATH,
      table.concat(lines, "\n") .. "\n"
    )
    if not saved then
      return false, writeError
    end
    return true
  end

  local function fileName()
    return CONFIG_PATH:match("([^/\\]+)$") or CONFIG_PATH
  end

  self.path = function(_)
    return CONFIG_PATH
  end
  self.fileName = function(_)
    return fileName()
  end
  self.exists = function(_)
    return exists()
  end
  self.load = function(_)
    return load()
  end
  self.save = function(_, ...)
    return save(...)
  end
  self.defaultConfig = function(_)
    return defaultConfig()
  end
  self.validate = function(_, ...)
    return validate(...)
  end
  return self
end

return Config
