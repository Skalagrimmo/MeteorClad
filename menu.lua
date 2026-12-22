local V=require("visual")
local Version=require("version")
local M={}
local font,small
local function button(label,x,y,w,h)
    love.graphics.setColor(0.10,0.17,0.28,0.95)
    love.graphics.rectangle("fill",x,y,w,h,8,8)
    love.graphics.setColor(0.35,0.64,0.86)
    love.graphics.rectangle("line",x,y,w,h,8,8)
    love.graphics.setColor(0.92,0.96,1)
    love.graphics.printf(label,x,y+(h-love.graphics.getFont():getHeight())/2,w,"center")
end
function M:load()
    small=love.graphics.getFont()
    local ok,f=pcall(love.graphics.newFont,"fonts/NotoSans-Regular.ttf",36)
    font=ok and f or small
end
function M:draw(state)
    local g=love.graphics
    g.push("all")
    V:background()
    g.setColor(0.02,0.035,0.08,0.76); g.rectangle("fill",150,65,500,470,14,14)
    g.setColor(0.35,0.72,0.95); g.rectangle("line",150,65,500,470,14,14)
    g.setFont(font or g.getFont())
    g.setColor(0.8,0.91,1)
    g.printf(state=="settings" and "НАЛАШТУВАННЯ" or "METEORCLAD",0,120,800,"center")
    if small then g.setFont(small) end
    if state=="settings" then
        button("Графіка: "..(V.detail and "стандартна" or "мінімальна"),250,235,300,64)
        g.setColor(0.65,0.8,0.92)
        g.printf("Мінімальний режим зберігає прості форми і вимикає декорації.",220,320,360,"center")
        button("НАЗАД",250,400,300,56)
    else
        g.setColor(0.6,0.75,0.9); g.printf("ASTRAL EXCHANGE // "..Version,0,178,800,"center")
        button("НОВИЙ ЗАБІГ",250,220,300,60)
        button("НАЛАШТУВАННЯ",250,294,300,60)
        button("ТЕСТ ПРОДУКТИВНОСТІ",250,368,300,60)
        button("ВИХІД",250,442,300,50)
    end
    g.pop()
end
function M:action(state,x,y)
    if x<250 or x>550 then return end
    if state=="settings" then
        if y>=235 and y<=299 then return "toggle" end
        if y>=400 and y<=456 then return "menu" end
    else
        if y>=220 and y<=280 then return "start" end
        if y>=294 and y<=354 then return "settings" end
        if y>=368 and y<=428 then return "benchmark" end
        if y>=442 and y<=492 then return "quit" end
    end
end
return M
