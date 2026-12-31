-- English / Simplified Chinese localization
local Locale = {}
Locale.DEFAULT = "en"
Locale.SUPPORTED = { en = true, zh = true }
Locale.ORDER = { "en", "zh" }
Locale.NAMES = { en = "English", zh = "中文" }

local TEXTS = {
  en = {
    colon = ": ",
    none = "none",
    message_with_reason = "{message}: {reason}",
    no_inventory = "[no inventory]",
    not_selected = "(not selected)",
    inventory_slots_one = "1 slot",
    inventory_slots_many = "{count} slots",

    -- Runtime labels and phases
    label_status = "Status",
    label_product = "Product",
    status_starting = "Starting",
    status_processing = "Waiting for the ritual input container and alchemy table to empty",
    status_waiting_table = "Waiting for the alchemy table to empty",
    status_waiting_input = "Waiting for the external input chest",
    status_waiting_recipe = "Waiting for a complete recipe in the external input chest",
    status_waiting_sample = "Missing sample in the sample container",
    status_ready = "Ingredients loaded; waiting for the ritual",
    status_error = "Error: {detail} (r retry, c reconfigure)",

    -- Sides
    side_down = "down",
    side_up = "up",
    side_north = "north",
    side_south = "south",
    side_west = "west",
    side_east = "east",

    -- Setup screen
    setup_title = "Ballad of Alchemy Setup",
    setup_config_file = "Config file: {name}",
    setup_help = "Arrows: select  Enter: confirm  Q: cancel",
    popup_help = "Arrows: select  Enter: confirm  Q: cancel",
    popup_cancel = "Cancel (Back)",
    field_language = "Language: {language}",
    field_sample = "Sample: {value}",
    field_ritual_input = "Ritual input: {value}",
    field_external_input = "External input: {value}",
    field_redstone = "Redstone signal: {value}",
    field_poll = "Poll interval: {ticks} ticks",
    field_poll_one = "Poll interval: 1 tick",
    field_save = "Save and start",
    field_cancel = "Cancel",
    select_language = "Select Language",
    select_sample_side = "Select sample container side",
    select_ritual_input = "Select ritual input container",
    select_external_input = "Select external input chest",
    select_redstone = "Select redstone I/O output",
    input_poll_interval = "Poll interval ({min}-{max} ticks), current {current}",
    input_help = "Enter confirm  Backspace delete  Esc/Q cancel",
    poll_invalid = "Enter an integer from {min} to {max}",
    redstone_off = "Off",
    startup_notice = "Complete the initial setup",
    reconfigure_notice = "Changes take effect after saving",
    setup_auto_notice = "Blood Altar and Alchemy Table are detected automatically; manual sides are on the altar Transposer.",
    setup_no_sample_side = "No selectable sample container side is available on the detected Blood Altar Transposer",
    setup_no_input_side = "No selectable inventory side is available on the Blood Altar Transposer",
    setup_no_redstone_ports = "No OpenComputers Redstone I/O component found; check the connection",
    save_config_failed = "Failed to save the configuration: {reason}",
    exit_message = "Ballad of Alchemy automation stopped\n",
    recipe_data_error = "Recipe data error: {reason}",

    -- Runtime errors
    error_no_inventory_reason = "no inventory",
    error_transfer_failed_reason = "transfer failed",
    error_invalid_stack = "invalid item stack in slot {slot}",
    error_read_table = "Failed to read the alchemy table: {reason}",
    error_read_altar = "Failed to read the Blood Altar: {reason}",
    error_read_ritual_input = "Failed to read the ritual input container: {reason}",
    error_read_external_input = "Failed to read the external input chest: {reason}",
    error_read_sample = "Failed to read the sample container: {reason}",
    error_sample_container_full = "The sample container has no empty slot for the old sample",
    error_remove_sample = "Failed to remove the old sample: {reason}",
    error_place_sample = "Failed to place the new sample: {reason}",
    error_verify_altar = "The sample on the altar does not match after placement",
    error_ambiguous_recipe = "Multiple recipes match the external input chest",
    error_move_input = "Failed to move ingredients to the ritual input container: {reason}",
    error_ritual_input_full = "The ritual input container has no empty slot for more ingredients",

    -- Configuration validation and IO
    error_open_file = "Cannot open file",
    error_open_file_write = "Cannot open file for writing",
    error_read_failed = "Failed to read the configuration: {reason}",
    error_write_failed = "Write failed",
    error_line_format = "Line {line} is malformed",
    error_config_version = "Unsupported configuration version; complete setup again",
    error_not_integer = "{key} is not an integer",
    config_error_language = "Configuration error: language must be en or zh",
    config_error_poll = "Configuration error: pollTicks must be an integer from {min} to {max}",
    config_error_redstone_address = "Configuration error: redstoneAddress must be a non-empty string",
    config_error_redstone_side = "Configuration error: redstoneSide must be an integer from 0 to 5",
    config_error_side_range = "Configuration error: {name} must be an integer from 0 to 5",
    config_error_config = "Invalid configuration data",
    config_missing = "No configuration file found; complete the setup",
    config_error_transposer_access = "Cannot access the Transposer: {address}",
    config_error_altar_not_found = "No Blood Altar found on any Transposer side",
    config_error_altar_multiple = "More than one Blood Altar side found; only one Blood Altar is supported",
    config_error_sample_missing = "Select the sample container side",
    config_error_sample = "The selected sample container side has no usable inventory",
    config_error_ritual_input_missing = "Select the ritual input container",
    config_error_external_input_missing = "Select the external input chest",
    config_error_ritual_input_invalid = "The selected ritual input side has no usable inventory",
    config_error_external_input_invalid = "The selected external input side has no usable inventory",
    config_error_role_sides_distinct = "The sample container, ritual input container, and external input chest must be different sides of the same Transposer",
    config_error_table_count = "Expected exactly one alchemy table via Transposer sides or Adapter inventories, found {count}",
    config_error_inventory_access = "Failed to inspect an Adapter inventory: {reason}",
  },
  zh = {
    colon = "：",
    none = "无",
    message_with_reason = "{message}：{reason}",
    no_inventory = "[无库存]",
    not_selected = "（未选择）",
    inventory_slots_one = "1 格",
    inventory_slots_many = "{count} 格",

    label_status = "状态",
    label_product = "产物",
    status_starting = "正在启动",
    status_processing = "等待仪式输入容器与炼金台清空",
    status_waiting_table = "等待炼金台清空",
    status_waiting_input = "等待外部输入箱",
    status_waiting_recipe = "等待外部输入箱中的完整配方",
    status_waiting_sample = "样品容器中缺少样品",
    status_ready = "原料已就绪，等待仪式",
    status_error = "出错：{detail}（r 重试，c 重新配置）",

    side_down = "下",
    side_up = "上",
    side_north = "北",
    side_south = "南",
    side_west = "西",
    side_east = "东",

    setup_title = "炼金之谣设置",
    setup_config_file = "配置文件：{name}",
    setup_help = "上下键 选择  Enter 确认  Backspace/Q 取消",
    popup_help = "上下键 选择  Enter 确认  Backspace/Q 取消",
    popup_cancel = "取消（返回）",
    field_language = "语言：{language}",
    field_sample = "样品容器：{value}",
    field_ritual_input = "仪式输入：{value}",
    field_external_input = "外部输入：{value}",
    field_redstone = "红石信号：{value}",
    field_poll = "检测周期：{ticks} tick",
    field_poll_one = "检测周期：1 tick",
    field_save = "保存并启动",
    field_cancel = "取消",
    select_language = "选择语言",
    select_sample_side = "选择样品容器方向",
    select_ritual_input = "选择仪式输入容器",
    select_external_input = "选择外部输入箱",
    select_redstone = "选择红石 I/O 输出",
    input_poll_interval = "检测周期（{min}-{max} tick，当前 {current}）",
    input_help = "Enter 确认  Backspace 删除  Esc/Q 取消",
    poll_invalid = "请输入 {min}-{max} 的整数",
    redstone_off = "关闭",
    startup_notice = "请完成首次设置",
    reconfigure_notice = "保存后生效",
    setup_auto_notice = "血之祭坛与炼金台按特征自动识别；手动方向均来自祭坛转运器。",
    setup_no_sample_side = "自动识别到的祭坛转运器上没有可选的样品容器方向",
    setup_no_input_side = "祭坛转运器上没有可选的输入库存侧面",
    setup_no_redstone_ports = "未检测到 OpenComputers 红石 I/O 组件，请检查连接",
    save_config_failed = "保存配置失败：{reason}",
    exit_message = "炼金之谣自动化已停止\n",
    recipe_data_error = "配方数据错误：{reason}",

    error_no_inventory_reason = "无库存",
    error_transfer_failed_reason = "转移失败",
    error_invalid_stack = "槽位 {slot} 的物品数据无效",
    error_read_table = "读取炼金台失败：{reason}",
    error_read_altar = "读取血之祭坛失败：{reason}",
    error_read_ritual_input = "读取仪式输入容器失败：{reason}",
    error_read_external_input = "读取外部输入箱失败：{reason}",
    error_read_sample = "读取样品容器失败：{reason}",
    error_sample_container_full = "样品容器没有空位放回旧样品",
    error_remove_sample = "取出旧样品失败：{reason}",
    error_place_sample = "放置新样品失败：{reason}",
    error_verify_altar = "放置后祭坛上的样品不匹配",
    error_ambiguous_recipe = "外部输入箱同时匹配多条配方",
    error_move_input = "移动原料到仪式输入容器失败：{reason}",
    error_ritual_input_full = "仪式输入容器没有空位接收更多原料",

    error_open_file = "无法打开文件",
    error_open_file_write = "无法打开文件写入",
    error_read_failed = "读取配置失败：{reason}",
    error_write_failed = "写入失败",
    error_line_format = "第 {line} 行格式错误",
    error_config_version = "配置版本不受支持；请重新完成设置",
    error_not_integer = "{key} 不是整数",
    config_error_language = "配置错误：语言必须是 en 或 zh",
    config_error_poll = "配置错误：pollTicks 必须是 {min}-{max} 的整数",
    config_error_redstone_address = "配置错误：redstoneAddress 必须是非空字符串",
    config_error_redstone_side = "配置错误：redstoneSide 必须是 0-5 的整数",
    config_error_side_range = "配置错误：{name} 必须是 0-5 的整数",
    config_error_config = "配置数据无效",
    config_missing = "尚未找到配置文件，请完成设置",
    config_error_transposer_access = "无法访问转运器：{address}",
    config_error_altar_not_found = "未在任何转运器侧面找到血之祭坛",
    config_error_altar_multiple = "检测到多个血之祭坛侧面；程序只支持一个血之祭坛",
    config_error_sample_missing = "请选择样品容器方向",
    config_error_sample = "所选样品容器方向没有可用库存",
    config_error_ritual_input_missing = "请选择仪式输入容器",
    config_error_external_input_missing = "请选择外部输入箱",
    config_error_ritual_input_invalid = "所选仪式输入方向没有可用库存",
    config_error_external_input_invalid = "所选外部输入方向没有可用库存",
    config_error_role_sides_distinct = "样品容器、仪式输入容器与外部输入箱必须是同一台转运器的不同侧面",
    config_error_table_count = "通过转运器侧面或 Adapter 库存应恰好找到 1 台炼金台，实际找到 {count} 台",
    config_error_inventory_access = "检查 Adapter 库存失败：{reason}",
  },
}

function Locale.new()
  local self = {
    language = Locale.DEFAULT,
    default = Locale.DEFAULT,
    supported = Locale.SUPPORTED,
    order = Locale.ORDER,
    names = Locale.NAMES,
  }

  function self:set(language)
    if Locale.SUPPORTED[language] then
      self.language = language
    else
      self.language = Locale.DEFAULT
    end
  end

  function self:get()
    return self.language
  end

  function self:t(key, values)
    local template = (TEXTS[self.language] and TEXTS[self.language][key])
      or TEXTS.en[key]
      or key
    if values == nil then
      return template
    end
    return (template:gsub("{(%w+)}", function(name)
      local value = values[name]
      if value == nil then
        return "{" .. name .. "}"
      end
      return tostring(value)
    end))
  end

  function self:withReason(message, reason)
    if reason == nil or reason == "" then
      return message
    end
    return self:t("message_with_reason", {
      message = message,
      reason = reason,
    })
  end

  return self
end

return Locale
