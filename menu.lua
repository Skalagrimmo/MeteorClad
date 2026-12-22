local V=require("visual")
local S=require("astral_ui")
local Version=require("version")
local M={}
local C=S.c
function M:load() S:load() end
function M:draw(state)
    local g=love.graphics
    g.push("all")
    V:background()
    S.color(C.bg,0.50); g.rectangle("fill",0,0,800,600)
    S.panel(182,34,436,524,C.violet)
    S.seal(400,85,34,C.cyan)
    if state=="settings" then
        S.text("НАЛАШТУВАННЯ",190,120,420,55,26,C.text)
        S.button("Графіка: "..(V.detail and "стандартна" or "мінімальна"),250,235,300,64,C.cyan,true,true)
        S.text("Мінімальний режим зберігає силуети, спрощує тло та бойові ефекти.",230,312,340,66,15,C.muted)
        S.button("НАЗАД",250,400,300,56,C.violet,true,false)
    else
        S.text("METEORCLAD",190,119,420,57,48,C.text)
        S.text("ASTRAL EXCHANGE",190,175,420,27,17,C.gold)
        S.button("НОВИЙ ЗАБІГ",250,220,300,60,C.cyan,true,true)
        S.button("НАЛАШТУВАННЯ",250,294,300,60,C.violet,true,false)
        S.button("ТЕСТ ПРОДУКТИВНОСТІ",250,368,300,60,C.gold,true,false)
        S.button("ВИХІД",250,442,300,50,C.edge,true,false)
    end
    S.text("v"..Version,200,514,400,25,12,C.muted)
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
