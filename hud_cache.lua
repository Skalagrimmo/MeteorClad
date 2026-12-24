-- B3: one transparent static HUD canvas, and bounded live Text slots.
-- Gameplay stays immediate; cached pixels are presentation only.
local Skin=require("astral_ui")
local H={canvas=nil,canvasFailed=false,textFailed=false,ranks={},slots={}}
local function available(g)
    return g.newCanvas and g.getCanvas and g.setCanvas and g.origin and
        g.setScissor and g.clear and g.getBlendMode and g.setBlendMode and g.draw
end
function H:beginFrame()
    self.textTotal,self.textCached=0,0
end
function H:static(p,weapons,paint)
    local g=love.graphics
    if self.canvasFailed or not available(g) then return false end
    local changed=not self.canvas
    for i,w in ipairs(weapons) do
        if self.ranks[i]~=(p.weaponRanks[w.id] or 0) then changed=true end
    end
    if not self.canvas then
        local ok,c=pcall(g.newCanvas,800,120)
        if not ok or not c then self.canvasFailed=true; return false end
        self.canvas=c
        if c.setFilter then c:setFilter("linear","linear") end
    end
    if changed then
        local old=g.getCanvas()
        g.push("all")
        local ok,why=pcall(function()
            g.origin()
            g.setCanvas(self.canvas)
            -- The world viewport scissor/transform must not clip this logical canvas.
            g.setScissor()
            g.setBlendMode("alpha","alphamultiply")
            g.clear(0,0,0,0)
            paint(p)
        end)
        if old then g.setCanvas(old) else g.setCanvas() end
        g.pop()
        if not ok then
            self.canvasFailed=true
            self.canvas=nil
            print("HUD canvas fallback: "..tostring(why))
            return false
        end
        for i,w in ipairs(weapons) do self.ranks[i]=p.weaponRanks[w.id] or 0 end
    end
    local mode,alpha=g.getBlendMode()
    -- LÖVE stores alpha-blended canvas pixels premultiplied.
    g.setBlendMode("alpha","premultiplied")
    g.setColor(1,1,1,1)
    g.draw(self.canvas,0,0)
    g.setBlendMode(mode,alpha)
    return true
end
function H:text(key,str,x,y,w,h,size,c,align)
    self.textTotal=self.textTotal+1
    local g=love.graphics
    if self.textFailed or not g.newText or not g.draw then
        return Skin.text(str,x,y,w,h,size,c,align)
    end
    str=tostring(str)
    align=align or "center"
    local slot=self.slots[key]
    if not slot then
        slot={}
        self.slots[key]=slot
    end
    if slot.value~=str or slot.w~=w or slot.h~=h or slot.size~=size or slot.align~=align then
        local font,height=Skin.layoutText(str,w,h,size)
        local ok,why=pcall(function()
            if not slot.obj then
                slot.obj=g.newText(font)
                if not slot.obj then error("newText unavailable") end
            elseif slot.font~=font then
                slot.obj:setFont(font)
            end
            slot.obj:setf(str,w,align)
        end)
        if not ok then
            self.textFailed=true
            self.slots={}
            print("HUD text fallback: "..tostring(why))
            return Skin.text(str,x,y,w,h,size,c,align)
        end
        slot.value,slot.w,slot.h,slot.size,slot.align=str,w,h,size,align
        slot.font,slot.height=font,height
    end
    Skin.color(c or Skin.c.text)
    g.draw(slot.obj,x,y+math.max(0,(h-slot.height)*0.5))
    self.textCached=self.textCached+1
    return slot.height
end
return H
