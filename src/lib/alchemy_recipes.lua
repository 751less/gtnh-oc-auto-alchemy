-- Recipe data access and pure input matching

local C = require("alchemy_constants")
local RecipeBook = {}

local function itemKey(name, damage)
  return name .. "@" .. tostring(damage)
end

local function stackKey(stack)
  if type(stack) ~= "table" then
    return nil
  end
  local name = stack.name or stack.item
  local damage = stack.damage
  if type(name) ~= "string" or name == "" or type(damage) ~= "number" then
    return nil
  end
  return itemKey(name, damage)
end

local function ingredientAccepts(ingredient, item, damage)
  return ingredient.item == item
    and (ingredient.wildcard or ingredient.damage == damage)
end

local function validateStack(raw, what, isOutput)
  if type(raw) ~= "table" then
    return nil, what .. " must be a table"
  end
  if type(raw.item) ~= "string" or raw.item == "" then
    return nil, what .. ".item must be a non-empty string"
  end
  if not C.isInteger(raw.damage) or raw.damage < 0 then
    return nil, what .. ".damage must be a non-negative integer"
  end
  if not C.isInteger(raw.count) or raw.count < 1 then
    return nil, what .. ".count must be a positive integer"
  end
  if isOutput then
    if raw.damage == C.WILDCARD_DAMAGE then
      return nil, what .. " cannot use the wildcard damage"
    end
    return {
      item = raw.item,
      damage = raw.damage,
      count = raw.count,
    }
  end
  if type(raw.wildcard) ~= "boolean" then
    return nil, what .. ".wildcard must be a boolean"
  end
  if raw.wildcard and raw.damage ~= C.WILDCARD_DAMAGE then
    return nil, what .. " wildcard inputs must use damage "
      .. tostring(C.WILDCARD_DAMAGE)
  end
  return {
    item = raw.item,
    damage = raw.damage,
    count = raw.count,
    wildcard = raw.wildcard,
  }
end

local function inputAllows(recipe, item, damage)
  for _, ingredient in ipairs(recipe.inputs) do
    if ingredientAccepts(ingredient, item, damage) then
      return true
    end
  end
  return false
end

local function canSatisfy(units, counts)
  local keys = {}
  for key in pairs(counts) do
    keys[#keys + 1] = key
  end
  table.sort(keys)

  local function search(index)
    if index > #units then
      return true
    end
    local need = units[index]
    for _, key in ipairs(keys) do
      local entry = counts[key]
      if entry.count > 0
          and ingredientAccepts(need, entry.item, entry.damage) then
        entry.count = entry.count - 1
        if search(index + 1) then
          entry.count = entry.count + 1
          return true
        end
        entry.count = entry.count + 1
      end
    end
    return false
  end

  return search(1)
end

function RecipeBook.new(data)
  if type(data) ~= "table" or type(data.recipes) ~= "table" then
    return nil, "recipe data has no recipes table"
  end
  if data.recipeCount ~= nil and data.recipeCount ~= #data.recipes then
    return nil, "recipeCount does not match the number of recipes"
  end

  local self = {
    recipes = {},
    byId = {},
    outputIndex = {},
  }

  for index, raw in ipairs(data.recipes) do
    local label = "recipe " .. index
    if type(raw) ~= "table" then
      return nil, label .. " must be a table"
    end
    if type(raw.id) ~= "string" or raw.id == "" then
      return nil, label .. ".id must be a non-empty string"
    end
    if self.byId[raw.id] then
      return nil, "duplicate recipe id: " .. raw.id
    end
    local output, outputError = validateStack(raw.output, label .. ".output", true)
    if not output then
      return nil, outputError
    end
    if type(raw.inputs) ~= "table"
        or #raw.inputs < C.MIN_INGREDIENTS
        or #raw.inputs > C.MAX_INGREDIENTS then
      return nil, label .. " must have "
        .. tostring(C.MIN_INGREDIENTS) .. "-"
        .. tostring(C.MAX_INGREDIENTS) .. " inputs"
    end
    if not C.isInteger(raw.bloodOrbLevel) or raw.bloodOrbLevel < 1 then
      return nil, label .. ".bloodOrbLevel must be a positive integer"
    end
    if not C.isInteger(raw.amountNeeded) or raw.amountNeeded < 0 then
      return nil, label .. ".amountNeeded must be a non-negative integer"
    end

    local inputs = {}
    local units = {}
    for inputIndex, rawInput in ipairs(raw.inputs) do
      local input, inputError = validateStack(
        rawInput,
        label .. ".inputs[" .. inputIndex .. "]",
        false
      )
      if not input then
        return nil, inputError
      end
      inputs[inputIndex] = input
      for _ = 1, input.count do
        units[#units + 1] = input
      end
    end

    local recipe = {
      id = raw.id,
      order = raw.order or index,
      output = output,
      inputs = inputs,
      units = units,
      bloodOrbLevel = raw.bloodOrbLevel,
      amountNeeded = raw.amountNeeded,
      source = raw.source,
      origin = raw.origin,
      sourceLine = raw.sourceLine,
    }
    local outputKey = stackKey(output)
    if self.outputIndex[outputKey] then
      return nil, "duplicate recipe output: " .. outputKey
    end
    self.recipes[#self.recipes + 1] = recipe
    self.byId[recipe.id] = recipe
    self.outputIndex[outputKey] = recipe
  end

  if #self.recipes == 0 then
    return nil, "recipe data is empty"
  end
  setmetatable(self, { __index = RecipeBook })
  return self
end

function RecipeBook:count()
  return #self.recipes
end

function RecipeBook:getById(id)
  return self.byId[id]
end

function RecipeBook:byOutput(stack)
  local key = stackKey(stack)
  return key and self.outputIndex[key] or nil
end

function RecipeBook:matchesOutput(recipe, stack)
  local key = stackKey(stack)
  return key ~= nil and key == stackKey(recipe.output)
end

function RecipeBook:findSampleSlot(stacks, size, recipe)
  local outputKey = stackKey(recipe.output)
  for slot = 1, size do
    local stack = stacks[slot]
    if stack and stackKey(stack) == outputKey then
      return slot, stack
    end
  end
  return nil
end

function RecipeBook:matchInput(stacks)
  local counts = {}
  local hasItems = false
  for _, stack in pairs(stacks or {}) do
    if type(stack) == "table" then
      local item = stack.name or stack.item
      local damage = stack.damage
      local count = stack.size or stack.count
      if type(item) == "string"
          and type(damage) == "number"
          and C.isInteger(damage)
          and C.isInteger(count)
          and count > 0 then
        hasItems = true
        local key = itemKey(item, damage)
        local entry = counts[key]
        if entry then
          entry.count = entry.count + count
        else
          counts[key] = {
            item = item,
            damage = damage,
            count = count,
          }
        end
      end
    end
  end

  local candidates = {}
  if not hasItems then
    return nil, candidates, false
  end

  for _, recipe in ipairs(self.recipes) do
    local allowed = true
    for _, entry in pairs(counts) do
      if not inputAllows(recipe, entry.item, entry.damage) then
        allowed = false
        break
      end
    end
    if allowed and canSatisfy(recipe.units, counts) then
      candidates[#candidates + 1] = recipe
    end
  end

  return candidates[1], candidates, true
end

return RecipeBook
