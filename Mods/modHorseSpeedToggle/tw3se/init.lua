-- 骑马速度切换：在 TW3SE 菜单（F2 > Mods）中设置热键
-- 说明：TW3SE 菜单字体不支持中文，显示文本统一使用英文
local cfg
local keyHandle

local function bind(key)
    if keyHandle then
        w3.off_key(keyHandle)
        keyHandle = nil
    end
    if key and key ~= "" then
        keyHandle = w3.on_key(key, function()
            -- 仅骑乘时发送，避免下马期间按键被排队到下次上马
            if w3.horse.mounted() then
                w3.send("modHorseSpeedToggle.toggle", "1")
            end
        end)
    end
end

cfg = w3.mod{
    name = "HorseSpeedToggle",
    version = "1.2",
    author = "you",
    description = "Toggle horse speed between jog and gallop; light tap A returns to walk.",
    settings = {
        {key = "toggle", type = "key", default = "F8", label = "Toggle Horse Speed (Jog/Gallop)", tip = "Press once to switch between jog and gallop"},
    },
    on_change = function(key, value)
        if key == "toggle" then
            bind(value)
        end
    end,
}

bind(cfg.toggle)
