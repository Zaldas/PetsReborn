-- elements/widgetHost.lua
-- Screen placement for a widget split off the pet frame: its own scaled root container in the
-- frame's sprite engine, its own drag and its own persisted position.
-- The widget keeps laying itself out in the frame's layout coordinates and reports the
-- bounding box it draws in; the host offsets the root so that box's top-left corner lands on
-- the anchor. The anchor is therefore the widget's on-screen top-left, independent of layout.
-- The host outlives the type module that fills it, so position and drag survive a module swap.

local uiContainer = require('libs/spui/uiContainer')

local MSG_LBUTTON_DOWN = 513
local MSG_LBUTTON_UP   = 514
local MSG_MOUSEMOVE    = 512

local WidgetHost = {}

-- opts.scale       uiScale, shared with the frame
-- opts.anchor      {x, y} saved screen position of the box's top-left; nil = never placed
-- opts.dockRect    function returning the frame's screen rect (x, y, w, h). An unplaced widget
--                  is put where it would render docked, so detaching it does not move it; a
--                  layout drawn over the frame instead goes beside it, left, or right when left
--                  is off-screen. placeIfPending does it, once the frame's height is final.
-- opts.onMoved     function(x, y), called when the anchor changes by drag or first placement
function WidgetHost.new(opts)
    opts = opts or {}
    local scale    = opts.scale or 1
    local dockRect = opts.dockRect
    local onMoved  = opts.onMoved

    local anchor = nil
    if opts.anchor then anchor = { x = opts.anchor.x, y = opts.anchor.y } end

    -- Layout-space bounding box of what the widget draws, as last reported.
    local box     = { left = 0, top = 0, right = 0, bottom = 0 }
    local hasBox  = false
    local visible = false

    local dragging    = false
    local dragOffsetX = 0
    local dragOffsetY = 0

    local self = {}

    self.root = uiContainer.new()
    self.root:scale(scale, scale)

    local function place()
        if not anchor then return end
        self.root:pos(anchor.x - box.left * scale, anchor.y - box.top * scale)
    end

    local function notifyMoved()
        if onMoved and anchor then onMoved(anchor.x, anchor.y) end
    end

    -- Fixes an unplaced widget's anchor at its docked position and reports it, so it is
    -- persisted and stops following the frame.
    local function placeAtDock()
        local fx, fy, fw, fh = 0, 0, 0, 0
        if dockRect then fx, fy, fw, fh = dockRect() end
        local w = (box.right  - box.left) * scale
        local h = (box.bottom - box.top)  * scale
        local x = fx + box.left * scale
        local y = fy + box.top  * scale
        local overlaps = x < fx + fw and x + w > fx and y < fy + fh and y + h > fy
        if overlaps then
            local gap = math.floor(4 * scale)
            y = fy
            x = fx - w - gap
            if x < 0 then x = fx + fw + gap end
        end
        anchor = { x = math.floor(x), y = math.floor(y) }
        notifyMoved()
        place()
    end

    local function endDrag()
        if not dragging then return end
        dragging = false
        notifyMoved()
    end

    -- Bounds in layout units.
    function self.setBox(left, top, right, bottom)
        box.left, box.top, box.right, box.bottom = left, top, right, bottom
        hasBox = true
        place()
    end

    -- Drag is live only while the widget draws something; hiding it ends one in progress.
    function self.setVisible(v)
        visible = v == true
        if not visible then endDrag() end
    end

    -- Places a widget that shows and has never been placed. Called after the frame's relayout
    -- for the frame, so the dock rect is the one being drawn.
    function self.placeIfPending()
        if visible and not anchor and hasBox then placeAtDock() end
    end

    local function hitTest(x, y)
        if not anchor or not hasBox then return false end
        local w = (box.right  - box.left) * scale
        local h = (box.bottom - box.top)  * scale
        return x >= anchor.x and x <= anchor.x + w
           and y >= anchor.y and y <= anchor.y + h
    end

    -- Returns true when the event belongs to this widget, so the frame does not also act on it.
    function self.handleMouse(e)
        if e.message == MSG_LBUTTON_DOWN then
            if visible and hitTest(e.x, e.y) then
                dragging    = true
                dragOffsetX = e.x - anchor.x
                dragOffsetY = e.y - anchor.y
                e.blocked   = true
                return true
            end
        elseif e.message == MSG_LBUTTON_UP then
            if dragging then
                dragging  = false
                e.blocked = true
                notifyMoved()
                return true
            end
        elseif e.message == MSG_MOUSEMOVE then
            if dragging then
                local newX = e.x - dragOffsetX
                local newY = e.y - dragOffsetY
                if newX ~= anchor.x or newY ~= anchor.y then
                    anchor.x = newX
                    anchor.y = newY
                    place()
                end
                e.blocked = true
                return true
            end
        end
        return false
    end

    -- Disposes the widget's sprites, keeping the host and its position for the next fill.
    function self.clear()
        endDrag()
        self.root:clearChildren(true)
        visible = false
        hasBox  = false
    end

    -- A drag cut short reports its position, as a release would.
    function self.destroy()
        endDrag()
        self.root:dispose()
        visible = false
    end

    return self
end

return WidgetHost
