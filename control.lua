-- Machine-scoped productivity for the foundry and electromagnetic plant.
--
-- Factorio has no technology effect for machine productivity, so each researched
-- level is applied to matching entities through LuaEntity.local_effect.
-- The two machines have separate technology lines:
--   foundry-productivity-N
--   electromagnetic-plant-productivity-N

-- Productivity gained per researched level. The final level grants a smaller
-- bump than the first four.
local productivity_by_level = { 0.10, 0.10, 0.10, 0.10, 0.05 }

local machines = {
    ["foundry"] = {
        prefix = "foundry-productivity-",
        max_level = 5,
        label = "know-your-machines.foundry-productivity",
    },
    ["electromagnetic-plant"] = {
        prefix = "electromagnetic-plant-productivity-",
        max_level = 5,
        label = "know-your-machines.electromagnetic-plant-productivity",
    },
}

-- Stable order for the machine bonuses window.
local machine_order = { "foundry", "electromagnetic-plant" }

-- Biolab drain upgrades. Factorio only allows science_pack_drain_rate_percent
-- to be set on the lab prototype, so each level uses a separate biolab variant
-- and researched labs are swapped to the matching variant.
local biolab = {
    prefix = "biolab-science-drain-",
    max_level = 5,
    base_entity = "biolab",
    entity_prefix = "biolab-drain-",
    label = "know-your-machines.biolab-science-drain",
    -- Percentage points of drain removed per researched level; the final
    -- level removes a smaller amount.
    reduction_by_level = { 10, 10, 10, 10, 5 },
}

local biolab_entity_names = { [biolab.base_entity] = true }
local biolab_entity_name_list = { biolab.base_entity }
for level = 1, biolab.max_level do
    local name = biolab.entity_prefix .. level
    biolab_entity_names[name] = true
    table.insert(biolab_entity_name_list, name)
end

-- Cryogenic plant module slot upgrades. Module slots are a prototype
-- property, so each level uses a separate cryogenic plant variant and the
-- researched plants are swapped to the matching variant.
local cryogenic_plant = {
    prefix = "cryogenic-plant-module-slots-",
    max_level = 5,
    base_entity = "cryogenic-plant",
    entity_prefix = "cryogenic-plant-slots-",
}

local cryogenic_plant_entity_names = { [cryogenic_plant.base_entity] = true }
local cryogenic_plant_entity_name_list = { cryogenic_plant.base_entity }
for level = 1, cryogenic_plant.max_level do
    local name = cryogenic_plant.entity_prefix .. level
    cryogenic_plant_entity_names[name] = true
    table.insert(cryogenic_plant_entity_name_list, name)
end

-- Big mining drill resource drain upgrades. resource_drain_rate_percent is a
-- prototype property, so each level uses a separate drill variant and the
-- researched drills are swapped to the matching variant.
local big_mining_drill = {
    prefix = "big-mining-drill-resource-drain-",
    max_level = 5,
    base_entity = "big-mining-drill",
    entity_prefix = "big-mining-drill-drain-",
    label = "know-your-machines.big-mining-drill-resource-drain",
    -- Percentage points of drain removed per researched level; the final
    -- level removes a smaller amount.
    reduction_by_level = { 10, 10, 10, 10, 5 },
}

local big_mining_drill_entity_names = { [big_mining_drill.base_entity] = true }
local big_mining_drill_entity_name_list = { big_mining_drill.base_entity }
for level = 1, big_mining_drill.max_level do
    local name = big_mining_drill.entity_prefix .. level
    big_mining_drill_entity_names[name] = true
    table.insert(big_mining_drill_entity_name_list, name)
end

-- technology name -> machine name, so research events only react to our techs.
local tech_to_machine = {}
for machine_name, config in pairs(machines) do
    for level = 1, config.max_level do
        tech_to_machine[config.prefix .. level] = machine_name
    end
end

local biolab_techs = {}
for level = 1, biolab.max_level do
    biolab_techs[biolab.prefix .. level] = true
end

local cryogenic_plant_techs = {}
for level = 1, cryogenic_plant.max_level do
    cryogenic_plant_techs[cryogenic_plant.prefix .. level] = true
end

local big_mining_drill_techs = {}
for level = 1, big_mining_drill.max_level do
    big_mining_drill_techs[big_mining_drill.prefix .. level] = true
end

local function level_for(force, config)
    local level = 0
    for i = 1, config.max_level do
        local tech = force.technologies[config.prefix .. i]
        if tech and tech.researched then
            level = level + 1
        end
    end
    return level
end

local function productivity_for(force, config)
    local productivity = 0
    for level = 1, config.max_level do
        local tech = force.technologies[config.prefix .. level]
        if tech and tech.researched then
            productivity = productivity + productivity_by_level[level]
        end
    end
    return productivity
end

local function set_productivity(entity, productivity)
    if not (entity and entity.valid) then return end
    local effect = entity.local_effect
    if not effect then return end

    -- Merge into the existing table instead of replacing it, so local effects
    -- added by other mods are preserved.
    effect.productivity = productivity
    entity.local_effect = effect
end

local function apply_to_entity(entity)
    if not (entity and entity.valid) then return end
    local config = machines[entity.name]
    if not config then return end
    set_productivity(entity, productivity_for(entity.force, config))
end

local function apply_to_force(force)
    if not force then return end
    for _, surface in pairs(game.surfaces) do
        for machine_name, config in pairs(machines) do
            local productivity = productivity_for(force, config)
            for _, entity in pairs(surface.find_entities_filtered({ force = force.name, name = machine_name })) do
                set_productivity(entity, productivity)
            end
        end
    end
end

local function apply_all_forces()
    for _, force in pairs(game.forces) do
        apply_to_force(force)
    end
end

-- Biolab drain upgrades ------------------------------------------------------

local function biolab_level_for(force)
    local level = 0
    for i = 1, biolab.max_level do
        local tech = force.technologies[biolab.prefix .. i]
        if tech and tech.researched then
            level = level + 1
        end
    end
    return level
end

local function biolab_entity_name_for(force)
    local level = biolab_level_for(force)
    if level <= 0 then return biolab.base_entity end
    return biolab.entity_prefix .. level
end

local function get_wire_links(entity)
    local links = {}
    for connector_id, connector in pairs(entity.get_wire_connectors(false)) do
        for _, connection in pairs(connector.connections) do
            local target = connection.target
            local owner = target and target.owner
            if owner and owner.valid then
                table.insert(links, {
                    from_id = connector_id,
                    target_entity = owner,
                    target_unit_number = owner.unit_number,
                    target_id = target.wire_connector_id,
                })
            end
        end
    end
    return links
end

local function take_inventory(entity, inventory_id, size)
    local inventory = entity.get_inventory(inventory_id)
    if not inventory or inventory.is_empty() then return nil end

    local temp = game.create_inventory(size or #inventory)
    temp.transfer_from_inventory(inventory)
    return temp
end

local function give_inventory(entity, inventory_id, temp)
    if not temp then return end

    local inventory = entity.get_inventory(inventory_id)
    if inventory then
        inventory.transfer_from_inventory(temp)
    end
    temp.destroy()
end

local function save_biolab(old)
    return {
        entity = old,
        name = old.name,
        surface = old.surface,
        position = old.position,
        quality = old.quality.name,
        health = old.health,
        energy = old.energy,
        backer_name = old.backer_name,
        unit_number = old.unit_number,
        links = get_wire_links(old),
    }
end

local function restore_biolab(entity, saved, input, modules, trash)
    entity.health = saved.health
    entity.energy = saved.energy
    if saved.backer_name and saved.backer_name ~= "" then
        entity.backer_name = saved.backer_name
    end

    give_inventory(entity, defines.inventory.lab_input, input)
    give_inventory(entity, defines.inventory.lab_modules, modules)
    give_inventory(entity, defines.inventory.lab_trash, trash)
end

local function replace_biolab(saved, target_name, force)
    local input = take_inventory(saved.entity, defines.inventory.lab_input, 50)
    local modules = take_inventory(saved.entity, defines.inventory.lab_modules, 10)
    local trash = take_inventory(saved.entity, defines.inventory.lab_trash, 5)

    saved.entity.destroy()

    local function create(name)
        return saved.surface.create_entity {
            name = name,
            position = saved.position,
            force = force.name,
            quality = saved.quality,
            create_build_effect_smoke = false,
        }
    end

    local new = create(target_name)
    if not new then
        -- Fall back to the old variant so items and entity are never lost.
        new = create(saved.name)
    end

    if not new then
        game.print("know-your-machines: failed to replace a biolab with " .. target_name)
        for _, temp in pairs({ input, modules, trash }) do
            if temp then temp.destroy() end
        end
        return nil
    end

    restore_biolab(new, saved, input, modules, trash)

    return {
        entity = new,
        unit_number = saved.unit_number,
        links = saved.links,
    }
end

local function reconnect_wires(replacements)
    local by_unit_number = {}
    for _, replacement in pairs(replacements) do
        by_unit_number[replacement.unit_number] = replacement.entity
    end

    for _, replacement in pairs(replacements) do
        for _, link in ipairs(replacement.links) do
            local target = (link.target_unit_number and by_unit_number[link.target_unit_number]) or
                link.target_entity
            if target and target.valid then
                -- Labs allocate their circuit connectors lazily, so ask for
                -- them to be created when restoring a wire.
                local new_from = replacement.entity.get_wire_connector(link.from_id, true)
                local new_target = target.get_wire_connector(link.target_id, true)
                if new_from and new_target and not new_from.is_connected_to(new_target) then
                    new_from.connect_to(new_target, false)
                end
            end
        end
    end
end

local function convert_biolabs(entities, force)
    if not force then return end

    local target_name = biolab_entity_name_for(force)
    local saved_entities = {}

    -- Record every lab before destroying any of them, otherwise wires between
    -- two labs being replaced would disappear before they are recorded.
    for _, entity in ipairs(entities) do
        if entity and entity.valid and entity.force.name == force.name and
            biolab_entity_names[entity.name] and entity.name ~= target_name then
            table.insert(saved_entities, save_biolab(entity))
        end
    end

    if #saved_entities == 0 then return end

    local replacements = {}
    for _, saved in ipairs(saved_entities) do
        if saved.entity.valid then
            local replacement = replace_biolab(saved, target_name, force)
            if replacement then
                table.insert(replacements, replacement)
            end
        end
    end

    reconnect_wires(replacements)
end

local function convert_biolabs_for_force(force)
    if not force then return end

    local entities = {}
    for _, surface in pairs(game.surfaces) do
        for _, entity in pairs(surface.find_entities_filtered {
            force = force.name,
            name = biolab_entity_name_list,
        }) do
            table.insert(entities, entity)
        end
    end
    convert_biolabs(entities, force)
end

local function convert_all_biolabs()
    for _, force in pairs(game.forces) do
        convert_biolabs_for_force(force)
    end
end

-- Cryogenic plant module slot upgrades ---------------------------------------

local function cryogenic_plant_level_for(force)
    local level = 0
    for i = 1, cryogenic_plant.max_level do
        local tech = force.technologies[cryogenic_plant.prefix .. i]
        if tech and tech.researched then
            level = level + 1
        end
    end
    return level
end

local function cryogenic_plant_entity_name_for(force)
    local level = cryogenic_plant_level_for(force)
    if level <= 0 then return cryogenic_plant.base_entity end
    return cryogenic_plant.entity_prefix .. level
end

local function copy_table(value)
    if type(value) ~= "table" then return value end

    local copy = {}
    for key, entry in pairs(value) do
        copy[key] = entry
    end
    return copy
end

local function save_cryogenic_plant_control_behavior(entity)
    local behavior = entity.get_control_behavior()
    if not behavior then return nil end

    return {
        circuit_set_recipe = behavior.circuit_set_recipe,
        circuit_read_contents = behavior.circuit_read_contents,
        include_in_crafting = behavior.include_in_crafting,
        read_fuel = behavior.read_fuel,
        circuit_read_ingredients = behavior.circuit_read_ingredients,
        circuit_read_recipe_finished = behavior.circuit_read_recipe_finished,
        circuit_recipe_finished_signal = copy_table(behavior.circuit_recipe_finished_signal),
        circuit_read_working = behavior.circuit_read_working,
        circuit_working_signal = copy_table(behavior.circuit_working_signal),
        input_networks = copy_table(behavior.input_networks),
        output_networks = copy_table(behavior.output_networks),
    }
end

local function restore_cryogenic_plant_control_behavior(entity, saved)
    if not saved then return end

    local behavior = entity.get_or_create_control_behavior()
    if not behavior then return end

    behavior.circuit_set_recipe = saved.circuit_set_recipe
    behavior.circuit_read_contents = saved.circuit_read_contents
    behavior.include_in_crafting = saved.include_in_crafting
    behavior.read_fuel = saved.read_fuel
    behavior.circuit_read_ingredients = saved.circuit_read_ingredients
    behavior.circuit_read_recipe_finished = saved.circuit_read_recipe_finished
    behavior.circuit_read_working = saved.circuit_read_working
    if saved.circuit_recipe_finished_signal then
        behavior.circuit_recipe_finished_signal = saved.circuit_recipe_finished_signal
    end
    if saved.circuit_working_signal then
        behavior.circuit_working_signal = saved.circuit_working_signal
    end
    if saved.input_networks then
        behavior.input_networks = saved.input_networks
    end
    if saved.output_networks then
        behavior.output_networks = saved.output_networks
    end
end

local function spill_inventory(surface, position, force, inventory)
    if not inventory or inventory.is_empty() then return end

    for _, item in pairs(inventory.get_contents()) do
        surface.spill_item_stack {
            position = position,
            stack = { name = item.name, count = item.count, quality = item.quality },
            force = force.name,
            enable_looted = true,
        }
    end
end

local function give_cryogenic_plant_inventory(entity, inventory_id, temp)
    if not temp then return end

    local inventory = entity.get_inventory(inventory_id)
    if inventory then
        inventory.transfer_from_inventory(temp)
    end
    -- A downgrade can leave modules without a slot. Spill them instead of
    -- deleting them with the temporary inventory.
    spill_inventory(entity.surface, entity.position, entity.force, temp)
    temp.destroy()
end

local function save_cryogenic_plant(entity)
    return {
        entity = entity,
        name = entity.name,
        surface = entity.surface,
        position = entity.position,
        direction = entity.direction,
        mirroring = entity.mirroring,
        quality = entity.quality.name,
        health = entity.health,
        energy = entity.energy,
        unit_number = entity.unit_number,
        links = get_wire_links(entity),
    }
end

local function replace_cryogenic_plant(saved, target_name, force)
    local old = saved.entity
    if not (old and old.valid) then return nil end

    local inventories = {
        input = take_inventory(old, defines.inventory.crafter_input),
        output = take_inventory(old, defines.inventory.crafter_output),
        modules = take_inventory(old, defines.inventory.crafter_modules),
        trash = take_inventory(old, defines.inventory.crafter_trash),
    }

    local fluids = {}
    for i = 1, old.fluids_count do
        local fluid = old.get_fluid(i)
        if fluid then
            fluids[i] = {
                name = fluid.name,
                amount = fluid.amount,
                temperature = fluid.temperature,
            }
        end
    end

    local recipe, recipe_quality = old.get_recipe()
    local state = {
        recipe = recipe and recipe.name,
        recipe_quality = recipe_quality and recipe_quality.name,
        recipe_locked = old.recipe_locked,
        crafting_progress = old.crafting_progress,
        bonus_progress = old.bonus_progress,
        products_finished = old.products_finished,
        control_behavior = save_cryogenic_plant_control_behavior(old),
    }

    old.destroy()

    local function create(name)
        return saved.surface.create_entity {
            name = name,
            position = saved.position,
            direction = saved.direction,
            mirror = saved.mirroring,
            quality = saved.quality,
            force = force.name,
            create_build_effect_smoke = false,
        }
    end

    local new = create(target_name) or create(saved.name)
    if not new then
        game.print("know-your-machines: failed to replace a cryogenic plant with " .. target_name)
        for _, temp in pairs(inventories) do
            spill_inventory(saved.surface, saved.position, force, temp)
            temp.destroy()
        end
        return nil
    end

    if saved.health then new.health = saved.health end
    new.energy = saved.energy or 0

    if state.recipe then
        new.set_recipe(state.recipe, state.recipe_quality)
    end
    new.recipe_locked = state.recipe_locked

    for index, fluid in pairs(fluids) do
        if index <= new.fluids_count then
            new.set_fluid(index, fluid)
        end
    end

    give_cryogenic_plant_inventory(new, defines.inventory.crafter_input, inventories.input)
    give_cryogenic_plant_inventory(new, defines.inventory.crafter_output, inventories.output)
    give_cryogenic_plant_inventory(new, defines.inventory.crafter_modules, inventories.modules)
    give_cryogenic_plant_inventory(new, defines.inventory.crafter_trash, inventories.trash)

    new.crafting_progress = state.crafting_progress
    new.bonus_progress = state.bonus_progress
    new.products_finished = state.products_finished
    restore_cryogenic_plant_control_behavior(new, state.control_behavior)

    return {
        entity = new,
        unit_number = saved.unit_number,
        links = saved.links,
    }
end

local function convert_cryogenic_plants(entities, force)
    if not force then return end

    local target_name = cryogenic_plant_entity_name_for(force)
    local saved_entities = {}

    -- Record every plant before destroying any of them, otherwise wires
    -- between two plants being replaced would disappear before they are
    -- recorded.
    for _, entity in ipairs(entities) do
        if entity and entity.valid and entity.force.name == force.name and
            cryogenic_plant_entity_names[entity.name] and entity.name ~= target_name then
            table.insert(saved_entities, save_cryogenic_plant(entity))
        end
    end

    if #saved_entities == 0 then return end

    local replacements = {}
    for _, saved in ipairs(saved_entities) do
        if saved.entity.valid then
            local replacement = replace_cryogenic_plant(saved, target_name, force)
            if replacement then
                table.insert(replacements, replacement)
            end
        end
    end

    reconnect_wires(replacements)
end

local function convert_cryogenic_plants_for_force(force)
    if not force then return end

    local entities = {}
    for _, surface in pairs(game.surfaces) do
        for _, entity in pairs(surface.find_entities_filtered {
            force = force.name,
            name = cryogenic_plant_entity_name_list,
        }) do
            table.insert(entities, entity)
        end
    end
    convert_cryogenic_plants(entities, force)
end

local function convert_all_cryogenic_plants()
    for _, force in pairs(game.forces) do
        convert_cryogenic_plants_for_force(force)
    end
end

-- Big mining drill resource drain upgrades -----------------------------------

local function big_mining_drill_level_for(force)
    local level = 0
    for i = 1, big_mining_drill.max_level do
        local tech = force.technologies[big_mining_drill.prefix .. i]
        if tech and tech.researched then
            level = level + 1
        end
    end
    return level
end

local function big_mining_drill_entity_name_for(force)
    local level = big_mining_drill_level_for(force)
    if level <= 0 then return big_mining_drill.base_entity end
    return big_mining_drill.entity_prefix .. level
end

local function save_mining_drill_control_behavior(entity)
    local behavior = entity.get_control_behavior()
    if not behavior then return nil end

    return {
        circuit_enable_disable = behavior.circuit_enable_disable,
        circuit_condition = copy_table(behavior.circuit_condition),
        circuit_read_resources = behavior.circuit_read_resources,
        resource_read_mode = behavior.resource_read_mode,
        input_networks = copy_table(behavior.input_networks),
        output_networks = copy_table(behavior.output_networks),
    }
end

local function restore_mining_drill_control_behavior(entity, saved)
    if not saved then return end

    local behavior = entity.get_or_create_control_behavior()
    if not behavior then return end

    if saved.circuit_enable_disable ~= nil then
        behavior.circuit_enable_disable = saved.circuit_enable_disable
    end
    if saved.circuit_condition then
        behavior.circuit_condition = saved.circuit_condition
    end
    if saved.circuit_read_resources ~= nil then
        behavior.circuit_read_resources = saved.circuit_read_resources
    end
    if saved.resource_read_mode ~= nil then
        behavior.resource_read_mode = saved.resource_read_mode
    end
    if saved.input_networks then
        behavior.input_networks = saved.input_networks
    end
    if saved.output_networks then
        behavior.output_networks = saved.output_networks
    end
end

local function save_mining_drill_filters(entity)
    local filters = {}
    for i = 1, entity.filter_slot_count or 0 do
        filters[i] = entity.get_filter(i)
    end

    return {
        filters = filters,
        filter_mode = entity.mining_drill_filter_mode,
    }
end

local function restore_mining_drill_filters(entity, saved)
    if not saved then return end

    if saved.filter_mode then
        entity.mining_drill_filter_mode = saved.filter_mode
    end

    local filter_count = entity.filter_slot_count or 0
    for i, filter in pairs(saved.filters) do
        if i <= filter_count then
            entity.set_filter(i, filter)
        end
    end
end

local function save_big_mining_drill(entity)
    return {
        entity = entity,
        name = entity.name,
        surface = entity.surface,
        position = entity.position,
        direction = entity.direction,
        mirroring = entity.mirroring,
        graphics_variation = entity.graphics_variation,
        quality = entity.quality.name,
        health = entity.health,
        energy = entity.energy,
        backer_name = entity.backer_name,
        unit_number = entity.unit_number,
        links = get_wire_links(entity),
        control_behavior = save_mining_drill_control_behavior(entity),
        filters = save_mining_drill_filters(entity),
        products_finished = entity.products_finished,
    }
end

local function replace_big_mining_drill(saved, target_name, force)
    local old = saved.entity
    if not (old and old.valid) then return nil end

    local modules = take_inventory(old, defines.inventory.mining_drill_modules, 10)

    old.destroy()

    local function create(name)
        return saved.surface.create_entity {
            name = name,
            position = saved.position,
            direction = saved.direction,
            mirror = saved.mirroring,
            quality = saved.quality,
            force = force.name,
            create_build_effect_smoke = false,
        }
    end

    local new = create(target_name) or create(saved.name)
    if not new then
        game.print("know-your-machines: failed to replace a big mining drill with " .. target_name)
        if modules then
            spill_inventory(saved.surface, saved.position, force, modules)
            modules.destroy()
        end
        return nil
    end

    if saved.health then new.health = saved.health end
    new.energy = saved.energy or 0
    if saved.graphics_variation then
        new.graphics_variation = saved.graphics_variation
    end
    if saved.backer_name and saved.backer_name ~= "" then
        new.backer_name = saved.backer_name
    end

    if modules then
        local inventory = new.get_inventory(defines.inventory.mining_drill_modules)
        if inventory then
            inventory.transfer_from_inventory(modules)
        end
        -- A downgrade can leave modules without a slot. Spill them instead of
        -- deleting them with the temporary inventory.
        spill_inventory(saved.surface, saved.position, force, modules)
        modules.destroy()
    end

    restore_mining_drill_filters(new, saved.filters)
    restore_mining_drill_control_behavior(new, saved.control_behavior)
    new.products_finished = saved.products_finished or 0

    return {
        entity = new,
        unit_number = saved.unit_number,
        links = saved.links,
    }
end

local function convert_big_mining_drills(entities, force)
    if not force then return end

    local target_name = big_mining_drill_entity_name_for(force)
    local saved_entities = {}

    -- Record every drill before destroying any of them, otherwise wires between
    -- two drills being replaced would disappear before they are recorded.
    for _, entity in ipairs(entities) do
        if entity and entity.valid and entity.force.name == force.name and
            big_mining_drill_entity_names[entity.name] and entity.name ~= target_name then
            table.insert(saved_entities, save_big_mining_drill(entity))
        end
    end

    if #saved_entities == 0 then return end

    local replacements = {}
    for _, saved in ipairs(saved_entities) do
        if saved.entity.valid then
            local replacement = replace_big_mining_drill(saved, target_name, force)
            if replacement then
                table.insert(replacements, replacement)
            end
        end
    end

    reconnect_wires(replacements)
end

local function convert_big_mining_drills_for_force(force)
    if not force then return end

    local entities = {}
    for _, surface in pairs(game.surfaces) do
        for _, entity in pairs(surface.find_entities_filtered {
            force = force.name,
            name = big_mining_drill_entity_name_list,
        }) do
            table.insert(entities, entity)
        end
    end
    convert_big_mining_drills(entities, force)
end

local function convert_all_big_mining_drills()
    for _, force in pairs(game.forces) do
        convert_big_mining_drills_for_force(force)
    end
end

-- Bonuses window panel -------------------------------------------------------
--
-- Machine productivity is stored per entity, so the vanilla bonus GUI cannot
-- show it. Add a small panel next to the vanilla bonuses window instead.

local bonus_gui_name = "know-your-machines_machine_bonuses"
local bonus_scroll_pane_style = "know-your-machines_machine_bonuses_scroll_pane"
local bonus_table_style = "know-your-machines_machine_bonuses_table"

local function get_bonus_gui(player)
    return player.gui.relative[bonus_gui_name]
end

local function destroy_bonus_gui(player)
    local frame = get_bonus_gui(player)
    if frame then
        frame.destroy()
    end
end

local function resize_bonus_gui(player)
    local frame = get_bonus_gui(player)
    if not frame then return end

    local display_height = player.display_resolution.height / player.display_scale
    if display_height < 950 then
        frame.style.maximal_height = display_height - 24
    else
        frame.style.maximal_height = display_height - 150
    end
end

local function add_bonus_card(table, machine_name, config, force)
    local level = level_for(force, config)
    if level <= 0 then return false end

    local percent = math.floor(productivity_for(force, config) * 100 + 0.5)

    local card = table.add {
        type = "frame",
        style = "bonus_card_frame",
        direction = "vertical",
    }
    card.style.horizontally_stretchable = true
    card.style.vertically_stretchable = true

    local icon_table = card.add {
        type = "table",
        column_count = 5,
    }
    icon_table.add {
        type = "sprite-button",
        style = "transparent_slot",
        game_controller_interaction = defines.game_controller_interaction.never,
        sprite = "item/" .. machine_name,
        elem_tooltip = { type = "item", name = machine_name },
    }

    local text_flow = card.add {
        type = "flow",
        direction = "vertical",
        style = "packed_vertical_flow",
    }
    text_flow.add {
        type = "label",
        caption = { config.label, percent },
    }

    return true
end

local function add_biolab_bonus_card(table, force)
    local level = biolab_level_for(force)
    if level <= 0 then return false end

    local reduction = 0
    for i = 1, level do
        reduction = reduction + biolab.reduction_by_level[i]
    end

    local card = table.add {
        type = "frame",
        style = "bonus_card_frame",
        direction = "vertical",
    }
    card.style.horizontally_stretchable = true
    card.style.vertically_stretchable = true

    local icon_table = card.add {
        type = "table",
        column_count = 5,
    }
    icon_table.add {
        type = "sprite-button",
        style = "transparent_slot",
        game_controller_interaction = defines.game_controller_interaction.never,
        sprite = "item/biolab",
        elem_tooltip = { type = "item", name = "biolab" },
    }

    local text_flow = card.add {
        type = "flow",
        direction = "vertical",
        style = "packed_vertical_flow",
    }
    text_flow.add {
        type = "label",
        caption = { biolab.label, reduction },
    }

    return true
end

local function add_big_mining_drill_bonus_card(table, force)
    local level = big_mining_drill_level_for(force)
    if level <= 0 then return false end

    local reduction = 0
    for i = 1, level do
        reduction = reduction + big_mining_drill.reduction_by_level[i]
    end

    local card = table.add {
        type = "frame",
        style = "bonus_card_frame",
        direction = "vertical",
    }
    card.style.horizontally_stretchable = true
    card.style.vertically_stretchable = true

    local icon_table = card.add {
        type = "table",
        column_count = 5,
    }
    icon_table.add {
        type = "sprite-button",
        style = "transparent_slot",
        game_controller_interaction = defines.game_controller_interaction.never,
        sprite = "item/big-mining-drill",
        elem_tooltip = { type = "item", name = "big-mining-drill" },
    }

    local text_flow = card.add {
        type = "flow",
        direction = "vertical",
        style = "packed_vertical_flow",
    }
    text_flow.add {
        type = "label",
        caption = { big_mining_drill.label, reduction },
    }

    return true
end

local function refresh_bonus_gui(player)
    local frame = get_bonus_gui(player)
    if not frame then return end

    local table = frame.children[1].children[1].children[1]
    table.clear()

    local has_bonus = false
    for _, machine_name in ipairs(machine_order) do
        if add_bonus_card(table, machine_name, machines[machine_name], player.force) then
            has_bonus = true
        end
    end
    if add_biolab_bonus_card(table, player.force) then
        has_bonus = true
    end
    if add_big_mining_drill_bonus_card(table, player.force) then
        has_bonus = true
    end

    if not has_bonus then
        table.add {
            type = "label",
            style = "grey_label",
            caption = { "know-your-machines.no-machine-bonuses" },
        }
    end
end

local function create_bonus_gui(player)
    destroy_bonus_gui(player)

    local frame = player.gui.relative.add {
        name = bonus_gui_name,
        type = "frame",
        anchor = {
            gui = defines.relative_gui_type.bonus_gui,
            position = defines.relative_gui_position.right,
        },
        caption = { "know-your-machines.machine-bonuses" },
        direction = "vertical",
    }
    local inside_frame = frame.add {
        type = "frame",
        style = "inside_deep_frame",
        direction = "vertical",
    }
    local scroll_pane = inside_frame.add {
        type = "scroll-pane",
        style = bonus_scroll_pane_style,
        direction = "vertical",
        horizontal_scroll_policy = "never",
        vertical_scroll_policy = "auto",
    }
    scroll_pane.add {
        type = "table",
        column_count = 1,
        style = bonus_table_style,
    }

    resize_bonus_gui(player)
    refresh_bonus_gui(player)
end

local function on_init()
    apply_all_forces()
    convert_all_biolabs()
    convert_all_cryogenic_plants()
    convert_all_big_mining_drills()
end

local function on_configuration_changed()
    for _, player in pairs(game.players) do
        destroy_bonus_gui(player)
    end
    apply_all_forces()
    convert_all_biolabs()
    convert_all_cryogenic_plants()
    convert_all_big_mining_drills()
end

script.on_init(on_init)
script.on_configuration_changed(on_configuration_changed)

local function on_research_changed(event)
    local research = event.research
    if not research then return end

    local force = research.force
    if tech_to_machine[research.name] then
        apply_to_force(force)
    elseif biolab_techs[research.name] then
        convert_biolabs_for_force(force)
    elseif cryogenic_plant_techs[research.name] then
        convert_cryogenic_plants_for_force(force)
    elseif big_mining_drill_techs[research.name] then
        convert_big_mining_drills_for_force(force)
    else
        return
    end

    for _, player in pairs(game.players) do
        if player.force_index == force.index then
            refresh_bonus_gui(player)
        end
    end
end

script.on_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    if not player then return end

    if event.gui_type == defines.gui_type.bonus then
        create_bonus_gui(player)
    else
        destroy_bonus_gui(player)
    end
end)

script.on_event(defines.events.on_gui_closed, function(event)
    if event.gui_type ~= defines.gui_type.bonus then return end

    local player = game.get_player(event.player_index)
    if player then
        destroy_bonus_gui(player)
    end
end)

local function on_display_changed(event)
    local player = game.get_player(event.player_index)
    if player then
        resize_bonus_gui(player)
    end
end

script.on_event({
    defines.events.on_player_display_resolution_changed,
    defines.events.on_player_display_scale_changed,
}, on_display_changed)

-- The vanilla bonuses button is disabled when a force has no vanilla bonuses,
-- so provide a command that opens the window for our panel in that case.
commands.add_command("machine-bonuses", { "know-your-machines.machine-bonuses-command-help" }, function(command)
    local player = command.player_index and game.get_player(command.player_index)
    if player then
        player.opened = defines.gui_type.bonus
    end
end)

script.on_event(defines.events.on_research_finished, on_research_changed)
script.on_event(defines.events.on_research_reversed, on_research_changed)

local build_filters = {
    { filter = "name", name = "foundry" },
    { filter = "name", name = "electromagnetic-plant" },
}

local function on_built(event)
    apply_to_entity(event.entity)
end

script.on_event(defines.events.on_built_entity, on_built, build_filters)
script.on_event(defines.events.on_robot_built_entity, on_built, build_filters)
script.on_event(defines.events.on_space_platform_built_entity, on_built, build_filters)
script.on_event(defines.events.script_raised_built, on_built, build_filters)
script.on_event(defines.events.script_raised_revive, on_built, build_filters)

script.on_event(defines.events.on_entity_cloned, function(event)
    apply_to_entity(event.destination)
end, build_filters)

local biolab_build_filters = {}
for _, name in ipairs(biolab_entity_name_list) do
    table.insert(biolab_build_filters, { filter = "name", name = name })
end

local function on_biolab_built(event)
    local entity = event.entity or event.destination
    if entity and entity.valid then
        convert_biolabs({ entity }, entity.force)
    end
end

script.on_event(defines.events.on_built_entity, on_biolab_built, biolab_build_filters)
script.on_event(defines.events.on_robot_built_entity, on_biolab_built, biolab_build_filters)
script.on_event(defines.events.on_space_platform_built_entity, on_biolab_built, biolab_build_filters)
script.on_event(defines.events.script_raised_built, on_biolab_built, biolab_build_filters)
script.on_event(defines.events.script_raised_revive, on_biolab_built, biolab_build_filters)
script.on_event(defines.events.on_entity_cloned, on_biolab_built, biolab_build_filters)

local cryogenic_plant_build_filters = {}
for _, name in ipairs(cryogenic_plant_entity_name_list) do
    table.insert(cryogenic_plant_build_filters, { filter = "name", name = name })
end

local function on_cryogenic_plant_built(event)
    local entity = event.entity or event.destination
    if entity and entity.valid then
        convert_cryogenic_plants({ entity }, entity.force)
    end
end

script.on_event(defines.events.on_built_entity, on_cryogenic_plant_built, cryogenic_plant_build_filters)
script.on_event(defines.events.on_robot_built_entity, on_cryogenic_plant_built, cryogenic_plant_build_filters)
script.on_event(defines.events.on_space_platform_built_entity, on_cryogenic_plant_built, cryogenic_plant_build_filters)
script.on_event(defines.events.script_raised_built, on_cryogenic_plant_built, cryogenic_plant_build_filters)
script.on_event(defines.events.script_raised_revive, on_cryogenic_plant_built, cryogenic_plant_build_filters)
script.on_event(defines.events.on_entity_cloned, on_cryogenic_plant_built, cryogenic_plant_build_filters)

local big_mining_drill_build_filters = {}
for _, name in ipairs(big_mining_drill_entity_name_list) do
    table.insert(big_mining_drill_build_filters, { filter = "name", name = name })
end

local function on_big_mining_drill_built(event)
    local entity = event.entity or event.destination
    if entity and entity.valid then
        convert_big_mining_drills({ entity }, entity.force)
    end
end

script.on_event(defines.events.on_built_entity, on_big_mining_drill_built, big_mining_drill_build_filters)
script.on_event(defines.events.on_robot_built_entity, on_big_mining_drill_built, big_mining_drill_build_filters)
script.on_event(defines.events.on_space_platform_built_entity, on_big_mining_drill_built, big_mining_drill_build_filters)
script.on_event(defines.events.script_raised_built, on_big_mining_drill_built, big_mining_drill_build_filters)
script.on_event(defines.events.script_raised_revive, on_big_mining_drill_built, big_mining_drill_build_filters)
script.on_event(defines.events.on_entity_cloned, on_big_mining_drill_built, big_mining_drill_build_filters)
