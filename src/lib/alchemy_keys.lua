-- Keyboard helpers
local C = require("alchemy_constants")
local Keys = {}

local function charByte(char)
  if type(char) == "number" then
    return char
  end
  if type(char) == "string" and char ~= "" then
    return string.byte(char, 1)
  end
  return nil
end

function Keys.isControlC(char)
  return charByte(char) == 3
end

function Keys.matchesLetter(char, lower)
  local upper = lower:upper()
  local byteValue = charByte(char)
  return char == lower
    or char == upper
    or byteValue == string.byte(lower)
    or byteValue == string.byte(upper)
end

function Keys.menuAction(char, code)
  if code == C.KEY_UP
      or Keys.matchesLetter(char, "w")
      or Keys.matchesLetter(char, "k") then
    return "up"
  end
  if code == C.KEY_DOWN
      or Keys.matchesLetter(char, "s")
      or Keys.matchesLetter(char, "j") then
    return "down"
  end
  if code == C.KEY_ENTER
      or code == C.KEY_NUMPAD_ENTER
      or char == "\r"
      or char == "\n"
      or char == 13
      or char == 10 then
    return "enter"
  end
  if code == C.KEY_ESCAPE
      or code == C.KEY_BACK
      or char == "\27"
      or char == 27
      or char == 8
      or Keys.matchesLetter(char, "q") then
    return "escape"
  end
  return nil
end

return Keys
