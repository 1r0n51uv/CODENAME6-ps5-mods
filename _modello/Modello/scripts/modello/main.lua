-- Mod minima: una scritta con la velocita', accesa e spenta con F9 (su PS5: touchpad + L1).
-- Se si vede questa, loader e ViceLua funzionano: parti da qui.
local on, broken = true, nil

local function frame()
  local me = vh.native("PLAYER::PLAYER_PED_ID")
  if not me then return end
  local car = vh.native("PED::GET_VEHICLE_PED_IS_USING", me, false)
  local text = car and string.format("%.0f km/h", vh.native("ENTITY::GET_ENTITY_SPEED", car) * 3.6) or "a piedi"
  vh.draw.text("Modello: " .. text, 0.02, 0.02, 0.025, 0xFFFFFFFF)
end

vh.hotkey("F9", function() on = not on end)
vh.on_frame(function()
  if broken then vh.draw.text(broken, 0.02, 0.02, 0.022, 0xFF5050FF) return end
  if not on then return end
  local ok, why = pcall(frame)          -- un errore si legge a schermo, non solo nel log
  if not ok then broken = "ERRORE: " .. tostring(why) vh.log(broken) end
end)
vh.log("Modello caricata")
