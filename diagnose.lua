-- Ballad of Alchemy discovery diagnostics

local component = require("component")
local event = require("event")
local filesystem = require("filesystem")
local term = require("term")
local okComputer, computer = pcall(require, "computer")

local scriptArgs = table.pack(...)

local SIDE_NAMES = {
  [0] = "down",
  [1] = "up",
  [2] = "north",
  [3] = "south",
  [4] = "west",
  [5] = "east",
}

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

local function resolveLogPath(requested)
  if type(requested) ~= "string" or requested == "" then
    return scriptDirectory() .. "/diagnose.log"
  end
  local path = requested
  local okShell, shell = pcall(require, "shell")
  if okShell and shell and shell.resolve then
    local okResolve, resolved = pcall(shell.resolve, path)
    if okResolve and type(resolved) == "string" and resolved ~= "" then
      path = resolved
    end
  end
  return path
end

local logPath = resolveLogPath(scriptArgs[1])

local lines = {}

local function add(...)
  local parts = {}
  for index = 1, select("#", ...) do
    parts[index] = tostring(select(index, ...))
  end
  lines[#lines + 1] = table.concat(parts, " ")
end

local function collect(kind, exact)
  local ok, list, listError = pcall(component.list, kind, exact)
  if not ok then
    return nil, tostring(list)
  end
  if list == nil then
    return nil, tostring(listError or "no component list")
  end
  local entries = {}
  local listType = type(list)
  if listType == "table" then
    for address, componentType in pairs(list) do
      if type(address) == "string" then
        entries[#entries + 1] = {
          address = address,
          componentType = componentType or kind or "?",
        }
      end
    end
  elseif listType == "function" then
    for address in list do
      if type(address) == "string" then
        entries[#entries + 1] = {
          address = address,
          componentType = kind or "?",
        }
      end
    end
  else
    return nil, "unsupported component.list result"
  end
  table.sort(entries, function(a, b)
    return a.address < b.address
  end)
  return entries
end

local function proxyOf(address)
  local ok, device = pcall(component.proxy, address)
  if ok and device then
    return device
  end
  return nil
end

local function describeInventory(device)
  local okSize, size, sizeError = pcall(device.getInventorySize)
  local okName, name, nameError = pcall(device.getInventoryName)
  local sizeText = okSize and type(size) == "number"
      and tostring(size)
    or ("<error: " .. tostring(sizeError or size) .. ">")
  local nameText = okName and type(name) == "string"
      and name
    or ("<error: " .. tostring(nameError or name) .. ">")
  return nameText, sizeText
end

local function readTextFile(path)
  local ok, file, openError = pcall(filesystem.open, path, "r")
  if not ok then
    return nil, tostring(file)
  end
  if not file then
    return nil, tostring(openError or "cannot open file")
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
    chunks[#chunks + 1] = tostring(chunk)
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
    return false, tostring(openError or "cannot open file")
  end
  local okWrite, writeResult, writeError = pcall(file.write, file, content)
  pcall(file.close, file)
  if not okWrite then
    return false, tostring(writeResult)
  end
  if writeResult == false or (writeResult == nil and writeError ~= nil) then
    return false, tostring(writeError or "write failed")
  end
  local readBack, readError = readTextFile(path)
  if readBack == nil then
    return false, readError
  end
  if readBack == "" then
    return false, "log file is empty after writing"
  end
  return true
end

add("Ballad of Alchemy diagnostics / 炼金之谣诊断")
local stamp
if okComputer and type(computer) == "table" and computer.realTime then
  local okReal, realTime = pcall(computer.realTime)
  if okReal and type(realTime) == "number" then
    local okDate, realStamp = pcall(os.date, "%Y-%m-%d %H:%M:%S", realTime)
    if okDate and type(realStamp) == "string" then
      stamp = realStamp
    end
  end
end
if type(stamp) ~= "string" then
  pcall(function()
    stamp = os.date("%Y-%m-%d %H:%M:%S")
  end)
end
if type(stamp) == "string" then
  add("Generated / 生成时间: " .. stamp)
end
add("")

local all, allError = collect()
if not all then
  add("component.list() failed: " .. tostring(allError))
else
  local counts = {}
  for _, entry in ipairs(all) do
    counts[entry.componentType] = (counts[entry.componentType] or 0) + 1
  end
  local types = {}
  for componentType in pairs(counts) do
    types[#types + 1] = componentType
  end
  table.sort(types)
  add("Components / 组件: " .. tostring(#all))
  for _, componentType in ipairs(types) do
    add(string.format("  %-18s x%d", componentType, counts[componentType]))
  end
  add("")
  add("All component addresses / 全部组件地址:")
  for _, entry in ipairs(all) do
    add(string.format("  %-18s %s", entry.componentType, entry.address))
  end
end

add("")
add("Other component methods / 其它组件方法:")
local METHOD_SKIP = {
  inventory = true,
  transposer = true,
  computer = true,
  eeprom = true,
  filesystem = true,
  gpu = true,
  keyboard = true,
  screen = true,
}
local listedMethods = false
for _, entry in ipairs(all or {}) do
  if not METHOD_SKIP[entry.componentType] then
    listedMethods = true
    local okMethods, methods = pcall(component.methods, entry.address)
    if okMethods and type(methods) == "table" then
      local names = {}
      for name in pairs(methods) do
        if type(name) == "string" then
          names[#names + 1] = name
        end
      end
      table.sort(names)
      add(string.format(
        "  %s %s: %s",
        entry.componentType,
        entry.address,
        table.concat(names, ", ")
      ))
      local device = proxyOf(entry.address)
      if device and methods.getInventorySize and methods.getInventoryName then
        local name, size = describeInventory(device)
        add("    inventory-like / 类库存: name=" .. name .. " size=" .. size)
      end
    else
      add(string.format(
        "  %s %s: <methods unavailable: %s>",
        entry.componentType,
        entry.address,
        tostring(methods)
      ))
    end
  end
end
if not listedMethods then
  add("  (none)")
end

add("")
local transposers, transposerError = collect("transposer", true)
local transposerRoles = { altars = 0, tables = 0, other = 0 }
if not transposers then
  add("component.list(transposer) failed: " .. tostring(transposerError))
else
  add("Transposers / 转运器: " .. tostring(#transposers))
  for _, entry in ipairs(transposers) do
    add("  " .. entry.address)
    local device = proxyOf(entry.address)
    if not device then
      add("    proxy failed / 无法代理")
    else
      for side = 0, 5 do
        local okSize, size, sizeError = pcall(device.getInventorySize, side)
        if okSize and type(size) == "number" then
          local okName, name = pcall(device.getInventoryName, side)
          local nameText = okName and tostring(name) or "<name error>"
          if okName and type(name) == "string" then
            if name == "tile.bloodAltar" or name == "TEAltar" then
              transposerRoles.altars = transposerRoles.altars + 1
            elseif name == "tile.blockWritingTable"
                or name == "aw.TEWritingTable" then
              transposerRoles.tables = transposerRoles.tables + 1
            elseif not name:match("^tile%.oc%.") then
              transposerRoles.other = transposerRoles.other + 1
            end
          end
          if okName and type(name) == "string" and name:match("^tile%.oc%.") then
            nameText = nameText .. " (OpenComputers; ignored as sample side)"
          end
          add(string.format(
            "    side %d %-5s size=%-3s name=%s",
            side,
            SIDE_NAMES[side] or "?",
            tostring(size),
            nameText
          ))
        else
          add(string.format(
            "    side %d %-5s no inventory (%s)",
            side,
            SIDE_NAMES[side] or "?",
            tostring(sizeError or size)
          ))
        end
      end
    end
  end
  add(string.format(
    "Transposer-side roles / 转运器侧库存角色: altars=%d, tables=%d, other inventories=%d",
    transposerRoles.altars,
    transposerRoles.tables,
    transposerRoles.other
  ))
  if transposerRoles.altars > 1 then
    add("WARNING / 警告: more than one Transposer side sees a Blood Altar. Only the altar Transposer should be adjacent to the altar; move the table/input/output Transposers away from the altar.")
    add("警告：有多台转运器侧面能看到血之祭坛。只有祭坛转运器应紧邻祭坛；请把炼金台/输入/输出转运器移离祭坛。")
  end
end

add("")
local inventories, inventoryError = collect("inventory", true)
if not inventories then
  add("component.list(inventory) failed: " .. tostring(inventoryError))
else
  add("Adapter inventory components / Adapter 库存组件: " .. tostring(#inventories))
  for _, entry in ipairs(inventories) do
    local device = proxyOf(entry.address)
    if not device then
      add("  " .. entry.address .. "  proxy failed / 无法代理")
    else
      local name, size = describeInventory(device)
      add(string.format(
        "  %s  name=%s  size=%s",
        entry.address,
        name,
        size
      ))
    end
  end
  if #inventories == 0 then
    add("Note / 提示: no Adapter inventory components.")
    add("  With enableInventoryDriver=false (GTNH default), plain Adapters do not expose inventories. Use Transposer sides instead (see role counts above).")
    add("  没有发现 Adapter 库存组件。GTNH 默认 enableInventoryDriver=false，普通 Adapter 不暴露库存；程序改用转运器侧面读取（见上方角色统计）。")
  end
end

add("")
local redstones, redstoneError = collect("redstone", true)
if not redstones then
  add("component.list(redstone) failed: " .. tostring(redstoneError))
else
  add("Redstone components / 红石组件: " .. tostring(#redstones))
  for _, entry in ipairs(redstones) do
    local device = proxyOf(entry.address)
    if not device then
      add("  " .. entry.address .. "  proxy failed / 无法代理")
    else
      local outputs = {}
      for side = 0, 5 do
        local okOutput, value = pcall(function()
          return device.getOutput(side)
        end)
        outputs[#outputs + 1] = string.format(
          "%s=%s",
          SIDE_NAMES[side] or "?",
          okOutput and tostring(value) or "<error>"
        )
      end
      add("  " .. entry.address .. "  outputs / 当前输出: "
        .. table.concat(outputs, " "))
    end
  end
  if #redstones > 0 then
    add("  Side labels use OC numbers 0-5. Redstone I/O sides are global; redstone card sides are relative to the computer.")
    add("  方向使用 OC 编号 0-5；红石 I/O 为世界全局方向，红石卡相对电脑朝向。")
  end
  if #redstones == 0 then
    add("  None. Redstone signalling is optional; leave the setup field Off.")
    add("  未找到。红石信号为可选功能，设置中保持“关闭”即可。")
  end
end

local function hasComponentType(list, componentType)
  for _, entry in ipairs(list or {}) do
    if entry.componentType == componentType then
      return true
    end
  end
  return false
end

if hasComponentType(all, "blood_altar") then
  add("")
  add("Note / 提示: blood_altar found (an Adapter on the altar). It only reports altar info; the program uses the Transposer, so this Adapter is not needed.")
  add("提示：检测到 blood_altar（祭坛上的 Adapter）。它只提供祭坛信息；程序通过 Transposer 操作祭坛，这个 Adapter 不是必需的。")
end
if hasComponentType(all, "master_ritual_stone") then
  add("")
  add("Note / 提示: master_ritual_stone comes from an Adapter next to a Master Ritual Stone. It is not an inventory component.")
  add("提示：master_ritual_stone 来自贴着主仪式石的 Adapter，它不是库存组件。")
end
if hasComponentType(all, "aemultipart") then
  add("")
  add("Note / 提示: aemultipart is an AE2 multipart component, not an Adapter 'inventory' component. If it was intended as the ritual input container, put a Transposer next to a normal inventory container instead.")
  add("提示：aemultipart 是 AE2 的多方块/线缆组件，不是 Adapter 的 inventory 组件。若原本想把它作为仪式输入容器，请改用贴着普通库存容器的转运器。")
end

add("")
add("Expected / 程序期望:")
add("  Blood Altar: detected automatically by its feature (name=tile.bloodAltar, size 1, on any Transposer side)")
add("  Alchemy Table: detected automatically by its feature (name=tile.blockWritingTable, size 7; Adapter fallback allowed)")
add("  Sample container: MANUALLY selected in setup from the sides of the auto-detected altar Transposer")
add("  Ritual input container: MANUALLY selected in setup from the sides of the SAME altar Transposer")
add("  External input chest: MANUALLY selected in setup from another side of that altar Transposer")
add("  The three manual sides must all be different. Other Transposers are scanned only for Alchemy Table feature detection.")
add("  The program moves ALL items from the external input chest into the ritual input container using the altar Transposer.")
add("  No side or direction is assumed for these manual roles. Only the Blood Altar and Alchemy Table are feature-detected.")
add("  血之祭坛与炼金台按特征自动识别；样品容器、仪式输入容器、外部输入箱全部在设置中从祭坛转运器的侧面手动选择，且三个方向互不相同。")
add("  其他转运器只参与炼金台的特征识别，不会出现在手动选择菜单中。程序不写死任何方向。")
add("  Ritual layout: Alchemy Table and ritual input/output containers must be at the Master Ritual Stone's Y level, directly adjacent horizontally.")
add("  Adapter inventories are only a fallback for the alchemy table; plain Adapters need enableInventoryDriver=true.")
add("  GTNH zh_CN calls the standard Blood Altar '格雷的血之祭坛'.")
add("  Transposer sides report block names: tile.bloodAltar, tile.blockWritingTable, tile.chest, ...")
add("  Manual side lists include every ordinary inventory side of the altar Transposer except the feature-detected altar and table; do not choose a computer case/rack as a sample or input container.")
add("  手动选择菜单会列出祭坛转运器上除祭坛与炼金台外的所有普通库存侧面；不要选择电脑机箱/机架库存作为样品或输入容器。")
add("  Optional redstone signal: choose a 'redstone' component address and output side in setup; Off needs no component. It outputs 15 while a batch is active and 0 otherwise.")
add("  可选红石信号：设置中选择 'redstone' 组件地址与输出方向（关闭时不需要组件）；批次活跃期间输出 15，其余时间输出 0。")
add("")
add("Log target / 日志目标: " .. logPath)
add("Only read-only component/inventory queries were performed; the only write is this log file.")
add("仅进行只读组件/库存查询；唯一写入的是本日志文件，不修改方块、物品、配置或红石输出。")

local content = table.concat(lines, "\n") .. "\n"
local wrote, writeError = writeTextFile(logPath, content)
if wrote then
  add("Log written / 日志已写入: " .. logPath)
else
  add("Log write failed / 日志写入失败: " .. tostring(writeError))
end

local function waitKey()
  local packet = table.pack(event.pull())
  return packet[1] ~= "interrupted"
end

term.clear()
term.setCursor(1, 1)
local onScreen = 0
for index, line in ipairs(lines) do
  if onScreen >= 13 then
    term.write("-- More / 按任意键继续 --\n")
    if not waitKey() then
      return
    end
    term.clear()
    term.setCursor(1, 1)
    onScreen = 0
  end
  term.write(line .. "\n")
  onScreen = onScreen + 1
end
term.write("-- Press any key to exit / 按任意键退出 --\n")
waitKey()
