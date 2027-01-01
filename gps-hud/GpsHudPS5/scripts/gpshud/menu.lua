-- Il menu in gioco. Freccette: scegli e cambia. Croce: avanti. Cerchio: chiudi. Mentre e' aperto quei tasti non
-- arrivano al gioco; levette, grilletti e dorsali si', quindi si puo' provare guidando.
local S = require("settings")
local M = {open = false}
local WAIT_MS, AGAIN_MS, IDLE_MS = 350, 80, 30000
local KEYS = {"up", "down", "left", "right", "a", "b"}
local at, held, next_at, used_at = 1, {}, 0, 0
local on_change, logo = function() end, nil

function M.start(changed, picture) on_change, logo = changed, picture end

local function rows()
  local out = {}
  for _, row in ipairs(S.rows) do if not row.only or row.only == S.values.START then out[#out + 1] = row end end
  out[#out + 1] = {label = "Ripristina i valori", action = "reset"}
  out[#out + 1] = {label = "Chiudi", action = "close"}
  return out
end

function M.close()
  if not M.open then return end
  M.open = false
  S.save()
end

function M.toggle(now)
  if M.open then return M.close() end
  if not vh.pad() then vh.notify("GPS HUD: il controller non risponde") return end
  M.open, at, used_at, next_at = true, 1, now, 0
  for _, k in ipairs(KEYS) do held[k] = true end      -- la croce che lo ha aperto non conta: prima va lasciata
end

-- Il primo tocco, poi a ripetizione finche' si tiene premuto (solo su e giu', destra e sinistra).
local function pressed(pad, k, now, repeats)
  if not pad[k] then held[k] = false return false end
  if not held[k] then held[k], next_at = true, now + WAIT_MS return true end
  if repeats and held[k] == true and now >= next_at and next_at > 0 and pad[k] then next_at = now + AGAIN_MS return true end
  return false
end

local function keep_from_game()
  if vh.block_pad and vh.block_pad(table.unpack(KEYS)) then return end
  vh.block_input("pad")
end

local function input(now)
  local pad = vh.pad()
  if not pad then return M.close() end
  keep_from_game()
  local list = rows()
  local up, down = pressed(pad, "up", now, true), pressed(pad, "down", now, true)
  local left, right = pressed(pad, "left", now, true), pressed(pad, "right", now, true)
  local yes, no = pressed(pad, "a", now), pressed(pad, "b", now)
  if up or down or left or right or yes or no then used_at = now elseif now - used_at > IDLE_MS then return M.close() end
  if no then return M.close() end
  if up then at = (at - 2) % #list + 1 elseif down then at = at % #list + 1 end
  local row = list[at]
  if row.action then
    if yes and row.action == "close" then M.close()
    elseif yes then S.reset(now) on_change() end
  elseif left or right or yes then
    S.change(row, left and -1 or 1, now)
    on_change(row.key)
  end
end

local X, Y, W, ROW, TEXT = 0.03, 0.16, 0.29, 0.042, 0.024
local function paint()
  local list = rows()
  at = math.min(at, #list)
  local h = 0.06 + #list * ROW + 0.045
  vh.draw.rect(X, Y, W, h, 0x0E1016D8)
  vh.draw.rect(X, Y, W, 0.004, 0xFF3FA4FF)
  if logo then vh.draw.image(logo, X + 0.012, Y + 0.012, 0.022) end
  vh.draw.text("GPS HUD PS5", X + (logo and 0.041 or 0.012), Y + 0.016, 0.03, 0xFFFFFFFF)
  for i, row in ipairs(list) do
    local y = Y + 0.06 + (i - 1) * ROW
    local here = i == at
    if here then vh.draw.rect(X + 0.004, y, W - 0.008, ROW - 0.003, 0xFF3FA450) end
    local ink = here and 0xFFFFFFFF or 0xC8CCD6FF
    vh.draw.text(row.label, X + 0.012, y + 0.007, TEXT, ink)
    if not row.action then
      local v = S.text(row)
      vh.draw.text(here and "<  " .. v .. "  >" or v, X + W - 0.012, y + 0.007, TEXT, ink, 2)
    end
  end
  vh.draw.text("Freccette: scegli e cambia    Cerchio: chiudi", X + 0.012, Y + h - 0.034, 0.018, 0x9AA0AEFF)
end

function M.frame(now)
  if M.open then input(now) end
  if M.open then paint() end
end

return M
