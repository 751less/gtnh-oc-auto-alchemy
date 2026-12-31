-- Bilingual popup dialogs
local C = require("alchemy_constants")
local Keys = require("alchemy_keys")
local Dialogs = {}

function Dialogs.new(options)
  local self = {}
  local locale = options.locale
  local text = options.text
  local state = options.state
  local term = options.term or require("term")
  local event = options.event or require("event")
  local gpu = options.gpu or term.gpu()
  local UI_COLOR = C.UI_COLOR

  local t = function(...)
    return locale:t(...)
  end
  local displayWidth = function(...)
    return text:displayWidth(...)
  end
  local clip = function(...)
    return text:clip(...)
  end
  local centered = function(...)
    return text:centered(...)
  end

  local function prepareBox(cache, box, border)
    local previous = cache.geometry
    if previous
        and previous.x == box.x
        and previous.y == box.y
        and previous.width == box.width
        and previous.height == box.height then
      return
    end
    term.setCursorBlink(false)
    gpu.setBackground(UI_COLOR.black)
    if previous then
      gpu.fill(previous.x, previous.y, previous.width, previous.height, " ")
    end
    gpu.fill(box.x, box.y, box.width, box.height, " ")
    gpu.setForeground(UI_COLOR.yellow)
    for row = 1, box.height - 2 do
      gpu.set(box.x, box.y + row, "|")
      gpu.set(box.x + box.width - 1, box.y + row, "|")
    end
    gpu.set(box.x, box.y, clip(border, box.width))
    gpu.set(box.x, box.y + box.height - 1, clip(border, box.width))
    gpu.set(box.x, box.y + 2, clip(border, box.width))
    gpu.set(box.x, box.y + box.height - 3, clip(border, box.width))
    cache.geometry = {
      x = box.x,
      y = box.y,
      width = box.width,
      height = box.height,
    }
    cache.rows = {}
  end

  local function paintRow(cache, box, row, content, color, inset)
    inset = inset or 2
    local width = box.width - inset * 2
    local rowText = text:pad(content, width)
    local previous = cache.rows[row]
    if previous and previous.text == rowText and previous.color == color then
      return
    end
    gpu.setBackground(UI_COLOR.black)
    gpu.setForeground(color)
    gpu.set(box.x + inset, row, rowText)
    cache.rows[row] = { text = rowText, color = color }
  end

  local function popupMenu(title, items, initialIndex, helpText, includeCancel)
    if not items or #items == 0 then
      return nil
    end
    if includeCancel ~= false then
      local entries = {}
      for index, item in ipairs(items) do
        entries[index] = item
      end
      entries[#entries + 1] = { label = t("popup_cancel"), value = nil }
      items = entries
    end

    local selected = math.max(1, math.min(#items, initialIndex or 1))
    local width, height, offsetX, offsetY = term.getViewport()
    width = width or 50
    height = height or 16
    offsetX = offsetX or 0
    offsetY = offsetY or 0
    local maxRows = math.max(1, math.min(#items, height - 6))
    local offset = 1
    helpText = helpText or t("popup_help")

    local function ensureVisible()
      if selected < offset then
        offset = selected
      elseif selected > offset + maxRows - 1 then
        offset = selected - maxRows + 1
      end
      local maxOffset = math.max(1, #items - maxRows + 1)
      offset = math.max(1, math.min(offset, maxOffset))
    end

    local cache = { geometry = nil, rows = {} }

    local function draw()
      local longest = displayWidth(title)
      longest = math.max(longest, displayWidth(helpText))
      for index = offset, math.min(#items, offset + maxRows - 1) do
        longest = math.max(longest, displayWidth(items[index].label) + 2)
      end
      local boxWidth = math.min(width, math.max(30, longest + 4))
      local boxHeight = maxRows + 6
      local x = (offsetX + 1) + math.floor((width - boxWidth) / 2)
      local y = (offsetY + 1) + math.floor((height - boxHeight) / 2)
      local contentWidth = boxWidth - 4
      local border = "+" .. string.rep("-", boxWidth - 2) .. "+"
      local box = { x = x, y = y, width = boxWidth, height = boxHeight }
      prepareBox(cache, box, border)

      local displayTitle = title
      if #items > maxRows then
        displayTitle = title .. " (" .. selected .. "/" .. #items .. ")"
      end
      paintRow(
        cache,
        box,
        y + 1,
        centered(displayTitle, boxWidth - 2),
        UI_COLOR.white,
        1
      )

      for visible = 1, maxRows do
        local index = offset + visible - 1
        local row = y + 2 + visible
        local label = index <= #items and items[index].label or ""
        if index == selected then
          paintRow(cache, box, row, "> " .. label, UI_COLOR.white)
        else
          paintRow(cache, box, row, "  " .. label, UI_COLOR.lightGray)
        end
      end

      paintRow(cache, box, y + boxHeight - 2, helpText, UI_COLOR.gray)
    end

    ensureVisible()
    while state.running do
      draw()
      local packet = table.pack(event.pull())
      if packet[1] == "interrupted" then
        state.running = false
        return nil
      end
      if packet[1] == "key_down" then
        if Keys.isControlC(packet[3]) then
          state.running = false
          return nil
        end
        local action = Keys.menuAction(packet[3], packet[4])
        if action == "up" then
          selected = selected - 1
          if selected < 1 then
            selected = #items
          end
          ensureVisible()
        elseif action == "down" then
          selected = selected + 1
          if selected > #items then
            selected = 1
          end
          ensureVisible()
        elseif action == "enter" then
          return items[selected].value, selected
        elseif action == "escape" then
          return nil
        end
      end
    end
    return nil
  end

  local function popupNumber(options)
    options = options or {}
    local title = tostring(options.title or "")
    local minValue = options.min or 0
    local maxValue = options.max or minValue
    local helpText = options.help or t("input_help")
    local invalidText = options.invalid
      or t("error_not_integer", { key = "value" })
    local maxLength = math.max(1, #tostring(maxValue))
    local input = tostring(options.value or "")
    local errorText = nil

    local width, height, offsetX, offsetY = term.getViewport()
    width = width or 50
    height = height or 16
    offsetX = offsetX or 0
    offsetY = offsetY or 0
    local boxHeight = 8
    local cache = { geometry = nil, rows = {} }

    local function parseInput()
      local number = tonumber(input)
      if not C.isInteger(number)
          or number < minValue
          or number > maxValue then
        return nil
      end
      return number
    end

    local function draw()
      local longest = math.max(
        displayWidth(title),
        displayWidth(helpText),
        displayWidth(invalidText),
        30
      )
      local boxWidth = math.min(width, math.max(34, longest + 4))
      local x = (offsetX + 1) + math.floor((width - boxWidth) / 2)
      local y = (offsetY + 1) + math.floor((height - boxHeight) / 2)
      local border = "+" .. string.rep("-", boxWidth - 2) .. "+"
      local box = { x = x, y = y, width = boxWidth, height = boxHeight }
      prepareBox(cache, box, border)
      paintRow(
        cache,
        box,
        y + 1,
        centered(title, boxWidth - 2),
        UI_COLOR.white,
        1
      )
      paintRow(cache, box, y + 3, "  > " .. input .. "_", UI_COLOR.white)
      paintRow(
        cache,
        box,
        y + 4,
        errorText or "",
        errorText and UI_COLOR.red or UI_COLOR.gray
      )
      paintRow(cache, box, y + boxHeight - 2, helpText, UI_COLOR.gray)
    end

    while state.running do
      draw()
      local packet = table.pack(event.pull())
      if packet[1] == "interrupted" then
        state.running = false
        return nil
      end
      if packet[1] == "key_down" then
        local char = packet[3]
        local code = packet[4]
        if Keys.isControlC(char) then
          state.running = false
          return nil
        end
        if code == C.KEY_BACK or char == "\b" or char == 8 then
          if #input > 0 then
            input = input:sub(1, -2)
            errorText = nil
          end
        else
          local action = Keys.menuAction(char, code)
          if action == "enter" then
            local number = parseInput()
            if number ~= nil then
              return number
            end
            errorText = invalidText
          elseif action == "escape" then
            return nil
          elseif type(char) == "string"
              and #char == 1
              and char:match("%d")
              and #input < maxLength then
            input = input .. char
            errorText = nil
          end
        end
      end
    end
    return nil
  end

  self.menu = function(_, ...)
    return popupMenu(...)
  end
  self.numberInput = function(_, ...)
    return popupNumber(...)
  end
  return self
end

return Dialogs
