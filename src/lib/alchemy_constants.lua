-- Constants and shared predicates

local constants = {
  -- TEWritingTable slots
  FIRST_INPUT_SLOT = 2,
  OUTPUT_SLOT = 7,
  TABLE_SIZE = 7,
  ALTAR_SIZE = 1,
  ALTAR_SAMPLE_SLOT = 1,
  MIN_INGREDIENTS = 1,
  MAX_INGREDIENTS = 5,
  WILDCARD_DAMAGE = 32767,

  -- Inventory names
  TABLE_INVENTORY_NAMES = {
    ["aw.TEWritingTable"] = true,
    ["tile.blockWritingTable"] = true,
    ["containerWritingTable"] = true,
  },
  ALTAR_INVENTORY_NAMES = {
    ["TEAltar"] = true,
    ["tile.bloodAltar"] = true,
    ["containerAltar"] = true,
  },
  -- Computer inventory names
  COMPUTER_INVENTORY_PREFIX = "tile.oc.",

  -- Manual roles
  MANUAL_ROLES = {
    {
      key = "sampleSide",
      missingKey = "config_error_sample_missing",
      invalidKey = "config_error_sample",
    },
    {
      key = "ritualInputSide",
      missingKey = "config_error_ritual_input_missing",
      invalidKey = "config_error_ritual_input_invalid",
    },
    {
      key = "externalInputSide",
      missingKey = "config_error_external_input_missing",
      invalidKey = "config_error_external_input_invalid",
    },
  },

  -- Resolved inventory transports
  TRANSPORT_TRANSPOSER = "transposer",
  TRANSPORT_ADAPTER = "adapter",

  -- Polling
  MIN_POLL_TICKS = 1,
  MAX_POLL_TICKS = 20,
  DEFAULT_POLL_TICKS = 10,
  TICKS_PER_SECOND = 20,

  -- Keyboard
  KEY_ESCAPE = 1,
  KEY_BACK = 0x0E,
  KEY_ENTER = 0x1C,
  KEY_NUMPAD_ENTER = 0x9C,
  KEY_UP = 0xC8,
  KEY_DOWN = 0xD0,

  -- UI palette
  UI_COLOR = {
    black = 0x000000,
    red = 0xFF0000,
    green = 0x00FF00,
    yellow = 0xFFFF00,
    cyan = 0x00FFFF,
    white = 0xFFFFFF,
    lightGray = 0xC0C0C0,
    gray = 0x808080,
  },

  -- OpenComputers sides
  SIDE_MIN = 0,
  SIDE_MAX = 5,
  SIDE_NAMES = {
    [0] = "down",
    [1] = "up",
    [2] = "north",
    [3] = "south",
    [4] = "west",
    [5] = "east",
  },

  -- Runtime phases
  PHASE_STARTING = "starting",
  PHASE_PROCESSING = "processing",
  PHASE_WAITING_TABLE = "waiting_table",
  PHASE_WAITING_INPUT = "waiting_input",
  PHASE_WAITING_RECIPE = "waiting_recipe",
  PHASE_WAITING_SAMPLE = "waiting_sample",
  PHASE_READY = "ready",
  PHASE_ERROR = "error",
}

constants.SIDE_ORDER = {}
for side = constants.SIDE_MIN, constants.SIDE_MAX do
  constants.SIDE_ORDER[#constants.SIDE_ORDER + 1] = side
end

function constants.isInteger(value)
  return type(value) == "number" and value % 1 == 0
end

function constants.isSide(value)
  return constants.isInteger(value)
    and value >= constants.SIDE_MIN
    and value <= constants.SIDE_MAX
end

function constants.isOrdinaryInventory(info)
  return info ~= nil
    and info.hasInventory
    and not info.isAltar
    and not info.isTable
end

return constants
