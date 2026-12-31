-- Sample controller

local C = require("alchemy_constants")
local Controller = {}

local MOVE_FULL = "full"
local SAMPLE_MISSING = "missing"
local SAMPLE_PLACED = "placed"
local MOVES_PER_SLOT = 8
local MOVE_LIMIT_MARGIN = 16

function Controller.new(options)
  local self = {}
  local locale = options.locale
  local recipes = options.recipes
  local inventory = options.inventory
  local session = options.session

  local state = {
    phase = C.PHASE_STARTING,
    error = nil,
    product = nil,
    activeRecipeId = nil,
    targetRecipeId = nil,
    pendingRecipeId = nil,
    batchActive = false,
  }

  local t = function(...)
    return locale:t(...)
  end

  local function slotsAreEmpty(stacks, firstSlot, lastSlot)
    for slot = firstSlot, lastSlot do
      if stacks[slot] ~= nil then
        return false
      end
    end
    return true
  end

  local function tableIsIdle(stacks)
    return slotsAreEmpty(stacks, C.FIRST_INPUT_SLOT, C.OUTPUT_SLOT)
  end

  local function inventoryIsEmpty(stacks, size)
    return slotsAreEmpty(stacks, 1, size)
  end

  local function fail(message)
    state.phase = C.PHASE_ERROR
    state.error = message
  end

  local function readOrError(errorKey, method, ...)
    local value, err = inventory[method](inventory, ...)
    if err ~= nil then
      return nil, t(errorKey, { reason = err })
    end
    return value
  end

  local function readTable()
    return readOrError("error_read_table", "readSource", session.table)
  end

  local function readAltar()
    return readOrError(
      "error_read_altar",
      "readTransposerSlot",
      session.transposer,
      session.altarSide,
      C.ALTAR_SAMPLE_SLOT
    )
  end

  local function readRitualInput()
    return readOrError(
      "error_read_ritual_input",
      "readSource",
      session.ritualInput
    )
  end

  local function readExternalInput()
    return readOrError(
      "error_read_external_input",
      "readSource",
      session.externalInput
    )
  end

  local function readSamples()
    return readOrError(
      "error_read_sample",
      "readTransposerSide",
      session.transposer,
      session.sampleSide,
      session.sampleSize
    )
  end

  local function transferReason(err)
    return err or t("error_transfer_failed_reason")
  end

  local function reclaimSample(oldSample)
    local samples, sampleError = readSamples()
    if not samples then
      return nil, sampleError
    end
    local emptySlot = inventory:findEmptySlot(samples, session.sampleSize)
    if not emptySlot then
      return nil, t("error_sample_container_full")
    end
    local count = oldSample.size
    local moved, moveError = inventory:transfer(
      session.transposer,
      session.altarSide,
      session.sampleSide,
      count,
      C.ALTAR_SAMPLE_SLOT,
      emptySlot
    )
    if not moved or moved ~= count then
      return nil, t("error_remove_sample", {
        reason = transferReason(moveError),
      })
    end
    return true
  end

  local function moveAllExternalToRitual()
    local movedTotal = 0
    local moves = 0
    local maxMoves = (session.externalInput.size + session.ritualInput.size)
      * MOVES_PER_SLOT + MOVE_LIMIT_MARGIN
    while true do
      local externalStacks, externalError = readExternalInput()
      if not externalStacks then
        return nil, externalError
      end
      local sourceSlot, sourceStack = nil, nil
      for slot = 1, session.externalInput.size do
        local stack = externalStacks[slot]
        if stack ~= nil then
          sourceSlot = slot
          sourceStack = stack
          break
        end
      end
      if not sourceSlot then
        return movedTotal
      end

      local ritualStacks, ritualError = readRitualInput()
      if not ritualStacks then
        return nil, ritualError
      end

      local moved = 0
      local stacked = false
      for slot = 1, session.ritualInput.size do
        local stack = ritualStacks[slot]
        if stack ~= nil
            and stack.name == sourceStack.name
            and stack.damage == sourceStack.damage then
          local movedToSlot, slotError = inventory:transfer(
            session.inputTransfer.device,
            session.inputTransfer.fromSide,
            session.inputTransfer.toSide,
            sourceStack.size,
            sourceSlot,
            slot
          )
          if not movedToSlot then
            return nil, t("error_move_input", {
              reason = transferReason(slotError),
            })
          end
          if movedToSlot > 0 then
            moved = movedToSlot
            stacked = true
            break
          end
        end
      end

      if not stacked then
        local emptySlot = inventory:findEmptySlot(
          ritualStacks,
          session.ritualInput.size
        )
        if not emptySlot then
          return movedTotal, nil, MOVE_FULL
        end
        local movedToEmpty, moveError = inventory:transfer(
          session.inputTransfer.device,
          session.inputTransfer.fromSide,
          session.inputTransfer.toSide,
          sourceStack.size,
          sourceSlot,
          emptySlot
        )
        if not movedToEmpty or movedToEmpty < 1 then
          return nil, t("error_move_input", {
            reason = transferReason(moveError),
          })
        end
        moved = movedToEmpty
      end
      movedTotal = movedTotal + moved
      moves = moves + 1
      if moves > maxMoves then
        return nil, t("error_move_input", {
          reason = t("error_transfer_failed_reason"),
        })
      end
    end
  end

  local function placeTargetSample(target)
    local samples, sampleError = readSamples()
    if not samples then
      return nil, sampleError
    end
    local sourceSlot = recipes:findSampleSlot(samples, session.sampleSize, target)
    if not sourceSlot then
      return SAMPLE_MISSING
    end

    local moved, moveError = inventory:transfer(
      session.transposer,
      session.sampleSide,
      session.altarSide,
      1,
      sourceSlot,
      C.ALTAR_SAMPLE_SLOT
    )
    if not moved or moved ~= 1 then
      return nil, t("error_place_sample", {
        reason = transferReason(moveError),
      })
    end

    local placed, placedError = readAltar()
    if not placed then
      if placedError then
        return nil, placedError
      end
      return nil, t("error_verify_altar")
    end
    if not recipes:matchesOutput(target, placed) then
      return nil, t("error_verify_altar")
    end
    return SAMPLE_PLACED
  end

  local function loadAndPlaceTarget(target, tableStacks)
    state.targetRecipeId = target.id
    state.product = target.output
    if not tableIsIdle(tableStacks) then
      state.phase = C.PHASE_PROCESSING
      state.error = nil
      return state
    end

    local externalStacks, externalError = readExternalInput()
    if not externalStacks then
      fail(externalError)
      return state
    end
    if not inventoryIsEmpty(externalStacks, session.externalInput.size) then
      local _, moveError, moveStatus = moveAllExternalToRitual()
      if moveError then
        fail(moveError)
        return state
      end
      if moveStatus == MOVE_FULL then
        fail(t("error_ritual_input_full"))
        return state
      end
    end

    local placed, placeError = placeTargetSample(target)
    if placed == SAMPLE_MISSING then
      state.phase = C.PHASE_WAITING_SAMPLE
      state.error = nil
      state.activeRecipeId = nil
      state.targetRecipeId = target.id
      state.product = target.output
      return state
    elseif not placed then
      fail(placeError)
      return state
    end

    state.pendingRecipeId = nil
    state.phase = C.PHASE_READY
    state.error = nil
    state.activeRecipeId = target.id
    state.targetRecipeId = target.id
    state.product = target.output
    return state
  end

  local function performUpdate()
    if state.phase == C.PHASE_ERROR then
      return state
    end

    local tableStacks, tableError = readTable()
    if not tableStacks then
      fail(tableError)
      return state
    end

    local sample, sampleError = readAltar()
    if sampleError then
      fail(sampleError)
      return state
    end
    local sampleRecipe = sample and recipes:byOutput(sample) or nil
    state.activeRecipeId = sampleRecipe and sampleRecipe.id or nil
    state.product = sampleRecipe and sampleRecipe.output or nil

    local ritualStacks, ritualError = readRitualInput()
    if not ritualStacks then
      fail(ritualError)
      return state
    end

    if state.pendingRecipeId and sample then
      state.pendingRecipeId = nil
    end

    if state.pendingRecipeId then
      local target = recipes:getById(state.pendingRecipeId)
      if not target then
        state.pendingRecipeId = nil
      else
        state.targetRecipeId = target.id
        state.product = target.output
        local externalStacks, externalError = readExternalInput()
        if not externalStacks then
          fail(externalError)
          return state
        end
        local externalEmpty = inventoryIsEmpty(
          externalStacks,
          session.externalInput.size
        )
        local ritualEmpty = inventoryIsEmpty(
          ritualStacks,
          session.ritualInput.size
        )
        if externalEmpty and ritualEmpty then
          state.pendingRecipeId = nil
          state.targetRecipeId = nil
          state.product = nil
        else
          return loadAndPlaceTarget(target, tableStacks)
        end
      end
    end

    if not tableIsIdle(tableStacks)
        or not inventoryIsEmpty(ritualStacks, session.ritualInput.size) then
      if sample and sampleRecipe then
        local externalStacks, externalError = readExternalInput()
        if not externalStacks then
          fail(externalError)
          return state
        end
        local target, candidates = recipes:matchInput(externalStacks)
        if target ~= nil
            and #candidates == 1
            and target.id == sampleRecipe.id then
          local _, moveError = moveAllExternalToRitual()
          if moveError then
            fail(moveError)
            return state
          end
        end
      end
      state.phase = C.PHASE_PROCESSING
      state.error = nil
      state.targetRecipeId = nil
      return state
    end

    if sample then
      local reclaimed, reclaimError = reclaimSample(sample)
      if not reclaimed then
        fail(reclaimError)
        return state
      end
      state.activeRecipeId = nil
      state.product = nil
    end

    local externalStacks, externalError = readExternalInput()
    if not externalStacks then
      fail(externalError)
      return state
    end
    local target, candidates, hasItems = recipes:matchInput(externalStacks)
    if #candidates > 1 then
      state.targetRecipeId = nil
      fail(t("error_ambiguous_recipe"))
      return state
    end
    if not target then
      state.phase = hasItems
          and C.PHASE_WAITING_RECIPE
        or C.PHASE_WAITING_INPUT
      state.error = nil
      state.activeRecipeId = nil
      state.targetRecipeId = nil
      state.product = nil
      return state
    end

    state.pendingRecipeId = target.id
    state.targetRecipeId = target.id
    state.product = target.output
    return loadAndPlaceTarget(target, tableStacks)
  end

  function self:update()
    local result = performUpdate()
    result.batchActive = (result.phase == C.PHASE_READY
      or result.phase == C.PHASE_PROCESSING)
      and result.activeRecipeId ~= nil
    return result
  end

  function self:retry()
    if state.phase == C.PHASE_ERROR then
      state.phase = C.PHASE_STARTING
      state.error = nil
      state.batchActive = false
    end
  end

  return self
end

return Controller
