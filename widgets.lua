-- widgets.lua
-- Layout sections that can render as their own widget, and the layout variants a style
-- declares for them. A variant is a partial override under <section>.detached.<id>, merged
-- over the section's own keys while the widget is detached; its optional _meta table names it
-- for the settings window ({ label, order }). See docs/BINDS.md, Widget variants.

local Utils = require('utils')

local Widgets = {}

-- name -> path of the section in the layout table.
Widgets.registry = {
    maneuvers = { path = { 'petFrame', 'maneuvers' } },
}

local function getSection(layout, path)
    local node = layout
    for i = 1, #path do
        if type(node) ~= 'table' then return nil end
        node = node[path[i]]
    end
    return node
end

-- Writes value at path, replacing each table along the way with a shallow copy, so the source
-- layout is left as it was.
local function setSection(root, path, value)
    local node = root
    for i = 1, #path - 1 do
        local copy = {}
        local child = node[path[i]]
        if type(child) == 'table' then
            for k, v in pairs(child) do copy[k] = v end
        end
        node[path[i]] = copy
        node = copy
    end
    node[path[#path]] = value
end

local function byOrder(a, b)
    if a.order and b.order then
        if a.order ~= b.order then return a.order < b.order end
        return a.id < b.id
    end
    if a.order or b.order then return a.order ~= nil end
    return a.id < b.id
end

-- Variants a section declares, sorted for display: { { id, label }, ... }. Without _meta.order a
-- variant sorts after the ordered ones, by id; without _meta.label it shows its id, capitalised.
function Widgets.listVariants(section)
    local detached = type(section) == 'table' and section.detached
    if type(detached) ~= 'table' then return {} end

    local list = {}
    for id, variant in pairs(detached) do
        if type(id) == 'string' and type(variant) == 'table' then
            local meta = type(variant._meta) == 'table' and variant._meta or {}
            local label = meta.label
            if type(label) ~= 'string' or label == '' then
                label = id:sub(1, 1):upper() .. id:sub(2)
            end
            list[#list + 1] = { id = id, label = label, order = tonumber(meta.order) }
        end
    end
    table.sort(list, byOrder)
    return list
end

-- The saved id when the section declares it, else the first variant's; nil when it has none.
-- An unknown saved id is not an error: another style may declare it.
function Widgets.pickVariant(variants, savedId)
    for _, v in ipairs(variants) do
        if v.id == savedId then return v.id end
    end
    return variants[1] and variants[1].id or nil
end

-- Returns the layout the pet frame renders, and name -> listVariants() for every registered
-- section the layout has. Each registered section becomes its own keys without `detached`, with
-- the chosen variant merged over them while the widget is detached.
-- layout is not modified: the layout editor reads it and keys its overrides against it, so a
-- variant's keys stay editable at their own paths.
-- widgetSettings[name] = { detached = bool, variant = id }
function Widgets.resolve(layout, widgetSettings)
    local out = {}
    for k, v in pairs(layout) do out[k] = v end

    local variantsByName = {}
    for name, w in pairs(Widgets.registry) do
        local section = getSection(layout, w.path)
        if type(section) == 'table' then
            local variants = Widgets.listVariants(section)
            variantsByName[name] = variants

            local base = {}
            for k, v in pairs(section) do
                if k ~= 'detached' then base[k] = v end
            end

            local resolved = base
            local ws = widgetSettings and widgetSettings[name]
            if ws and ws.detached then
                local id = Widgets.pickVariant(variants, ws.variant)
                if id then
                    local patch = {}
                    for k, v in pairs(section.detached[id]) do
                        if k ~= '_meta' then patch[k] = v end
                    end
                    resolved = Utils.mergeLayout(base, patch)
                end
            end
            setSection(out, w.path, resolved)
        end
    end
    return out, variantsByName
end

return Widgets
