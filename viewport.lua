-- Logical arena coordinates shared by drawing, mouse and touch.
local View = { width = 800, height = 600, scale = 1, x = 0, y = 0 }

function View:resize(w, h)
    self.scale = math.max(0.001, math.min(w / self.width, h / self.height))
    self.x = (w - self.width * self.scale) / 2
    self.y = (h - self.height * self.scale) / 2
end

function View:toWorld(x, y)
    return (x - self.x) / self.scale, (y - self.y) / self.scale
end

function View:contains(x, y)
    return x >= 0 and y >= 0 and x <= self.width and y <= self.height
end

function View:beginDraw()
    love.graphics.push("all")
    love.graphics.setScissor(self.x, self.y, self.width * self.scale, self.height * self.scale)
    love.graphics.translate(self.x, self.y)
    love.graphics.scale(self.scale)
end

function View:endDraw()
    love.graphics.pop()
end

return View
