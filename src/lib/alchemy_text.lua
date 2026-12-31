-- Locale-aware, display-width-aware text helpers
local Text = {}

local function loadUnicode()
  local module = rawget(_G, "unicode")
  if module then
    return module
  end
  local ok, loaded = pcall(require, "unicode")
  if ok then
    return loaded
  end
  return nil
end

function Text.new(locale)
  local self = { locale = locale }
  local unicode = loadUnicode()

  local function displayWidth(value)
    if unicode and unicode.wlen then
      local ok, width = pcall(unicode.wlen, value)
      if ok then
        return width
      end
    end
    return #value
  end

  local function safeTruncate(value, width)
    if type(utf8) == "table" and utf8.codes and utf8.char then
      local output = {}
      local used = 0
      for _, codepoint in utf8.codes(value) do
        local character = utf8.char(codepoint)
        local characterWidth = 1
        if unicode and unicode.charWidth then
          local ok, childWidth = pcall(unicode.charWidth, character)
          if ok and type(childWidth) == "number" then
            characterWidth = math.max(1, childWidth)
          end
        end
        if used + characterWidth > width then
          break
        end
        output[#output + 1] = character
        used = used + characterWidth
      end
      return table.concat(output)
    end
    if unicode and unicode.sub then
      local ok, result = pcall(unicode.sub, value, 1, width)
      if ok then
        return result
      end
    end
    return value:sub(1, width)
  end

  local function clip(value, width)
    value = tostring(value or "")
    if width <= 0 then
      return ""
    end
    if displayWidth(value) <= width then
      return value
    end
    if unicode and unicode.wtrunc then
      local ok, result = pcall(unicode.wtrunc, value, width)
      if ok and type(result) == "string" then
        return result
      end
    end
    return safeTruncate(value, width)
  end

  local function codepointCount(value)
    if unicode and unicode.len then
      local ok, count = pcall(unicode.len, value)
      if ok and type(count) == "number" then
        return count
      end
    end
    if type(utf8) == "table" and utf8.len then
      local count = utf8.len(value)
      if count then
        return count
      end
    end
    return #value
  end

  local function textFromCodepoint(value, firstCodepoint)
    if unicode and unicode.sub then
      local ok, result = pcall(unicode.sub, value, firstCodepoint)
      if ok and type(result) == "string" then
        return result
      end
    end
    if type(utf8) == "table" and utf8.offset then
      local offset = utf8.offset(value, firstCodepoint)
      if offset then
        return value:sub(offset)
      end
    end
    return value:sub(firstCodepoint)
  end

  local function wrapLines(value, width, maxLines)
    value = tostring(value or "")
    local lines = {}
    if width <= 0 or maxLines <= 0 then
      return lines
    end
    local rest = value
    while rest ~= "" and #lines < maxLines do
      local line = clip(rest, width)
      if line == rest then
        lines[#lines + 1] = line
        return lines
      end
      if self.locale:get() == "en" then
        local breakAt = nil
        for index = #line, 1, -1 do
          if line:sub(index, index) == " " then
            breakAt = index
            break
          end
        end
        if breakAt and breakAt > 1 then
          local before = line:sub(1, breakAt - 1)
          if before:match("%S") then
            line = before
            rest = rest:sub(breakAt + 1):gsub("^%s+", "")
          else
            rest = textFromCodepoint(rest, codepointCount(line) + 1)
          end
        else
          rest = textFromCodepoint(rest, codepointCount(line) + 1)
        end
      else
        rest = textFromCodepoint(rest, codepointCount(line) + 1)
      end
      lines[#lines + 1] = line
    end
    return lines
  end

  local function centered(value, width)
    local padding = math.floor((width - displayWidth(value)) / 2)
    return string.rep(" ", math.max(0, padding)) .. value
  end

  local function pad(value, width)
    local visible = clip(value, width)
    return visible .. string.rep(" ", math.max(0, width - displayWidth(visible)))
  end

  self.displayWidth = function(_, ...)
    return displayWidth(...)
  end
  self.clip = function(_, ...)
    return clip(...)
  end
  self.wrap = function(_, ...)
    return wrapLines(...)
  end
  self.centered = function(_, ...)
    return centered(...)
  end
  self.pad = function(_, ...)
    return pad(...)
  end
  return self
end

return Text
