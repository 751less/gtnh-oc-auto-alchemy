-- Row-cached terminal view
local C = require("alchemy_constants")
local View = {}

function View.new(options)
  options = options or {}
  local self = {}
  local text = options.text
  local term = options.term or require("term")
  local gpu = options.gpu or term.gpu()
  local UI_COLOR = C.UI_COLOR
  local rows = {}
  local geometry = nil

  local function draw(lines, width, height, originX, originY)
    width = width or 50
    height = height or 16
    originX = originX or 1
    originY = originY or 1

    term.setCursorBlink(false)
    if not geometry
        or geometry.width ~= width
        or geometry.height ~= height
        or geometry.originX ~= originX
        or geometry.originY ~= originY then
      gpu.setBackground(UI_COLOR.black)
      gpu.setForeground(UI_COLOR.white)
      gpu.fill(originX, originY, width, height, " ")
      rows = {}
      geometry = {
        width = width,
        height = height,
        originX = originX,
        originY = originY,
      }
    end

    local painted = false
    for row = 1, height do
      local line = lines and lines[row] or nil
      local value = line and line.text or ""
      local rowText = text:pad(value, width)
      local color = line and line.color or UI_COLOR.white
      local cached = rows[row]
      if not cached or cached.text ~= rowText or cached.color ~= color then
        if not painted then
          gpu.setBackground(UI_COLOR.black)
          painted = true
        end
        gpu.setForeground(color)
        gpu.set(originX, originY + row - 1, rowText)
        rows[row] = { text = rowText, color = color }
      end
    end
    if painted then
      gpu.setForeground(UI_COLOR.white)
      gpu.setBackground(UI_COLOR.black)
    end
  end

  local function reset()
    rows = {}
    geometry = nil
  end

  self.draw = function(_, ...)
    return draw(...)
  end
  self.reset = function(_)
    return reset()
  end
  return self
end

return View
