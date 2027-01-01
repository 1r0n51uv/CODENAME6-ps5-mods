-- Le impostazioni: config.lua da' i valori di partenza, il menu li cambia, vh.store li conserva tra una partita e l'altra.
local cfg = require("config")
local S = {values = cfg, modes = {"frecce", "spento"}}
S.palette = {viola = 0xB45CFF, rosa = 0xFF3FA4, azzurro = 0x35B8FF, verde = 0x3DDC6E, arancio = 0xFF8A1F, giallo = 0xFFD52E,
             bianco = 0xFFFFFF}
local SAVE_MS = 1500
local defaults, changed_at = {}, nil

-- only: in quale modo la riga ha senso. Niente: sempre.
S.rows = {
  {key = "START", label = "Modo", list = S.modes},
  {key = "SIDE", label = "Distanza dal centro", from = -12, to = 12, step = 0.5, unit = "m", only = "frecce"},
  {key = "HEIGHT", label = "Altezza da terra", from = 0.4, to = 8, step = 0.2, unit = "m", only = "frecce"},
  {key = "SIZE", label = "Dimensione", from = 0.6, to = 6, step = 0.2, unit = "m", only = "frecce"},
  {key = "ROTATE", label = "Ruota", from = -180, to = 180, step = 5, unit = "°", only = "frecce"},
  {key = "YAW", label = "Gira verso la strada", from = -180, to = 180, step = 5, unit = "°", only = "frecce"},
  {key = "PITCH", label = "Inclina in avanti", from = -180, to = 180, step = 5, unit = "°", only = "frecce"},
  {key = "SPACING", label = "Una freccia ogni", from = 8, to = 60, step = 2, unit = "m", only = "frecce"},
  {key = "OPACITY", label = "Opacità", from = 0.1, to = 1, step = 0.05, percent = true, only = "frecce"},
  {key = "MAX_DIST", label = "Visibile fino a", from = 40, to = 170, step = 10, unit = "m"},
  {key = "COLOR", label = "Colore", list = {"gioco", "viola", "rosa", "azzurro", "verde", "arancio", "giallo", "bianco"}},
  {key = "HIDE_BEHIND", label = "Nascondi dietro gli oggetti", switch = true},
  {key = "DEBUG", label = "Riga di stato", switch = true},
}

local function index(list, v) for i, x in ipairs(list) do if x == v then return i end end end

-- V se va bene per la riga, altrimenti nil: il file potrebbe venire da un'altra versione.
local function good(row, v)
  if row.switch then if type(v) == "boolean" then return v end return nil end
  if row.list then return index(row.list, v) and v or nil end
  if type(v) ~= "number" or v ~= v then return nil end
  return math.max(row.from, math.min(row.to, v))
end

function S.load()
  for _, row in ipairs(S.rows) do
    local first = good(row, cfg[row.key])
    if first == nil then first = row.switch and false or row.list and row.list[1] or row.from end
    defaults[row.key], cfg[row.key] = first, first
  end
  local ok, kept = pcall(vh.store.get, "settings")
  if not ok or type(kept) ~= "table" then return end
  for _, row in ipairs(S.rows) do
    local v = good(row, kept[row.key])
    if v ~= nil then cfg[row.key] = v end
  end
end

-- Solo cio' che e' diverso da config.lua, cosi' il resto segue ancora quel file.
function S.save()
  if not changed_at then return end
  changed_at = nil
  local keep = {}
  for _, row in ipairs(S.rows) do if cfg[row.key] ~= defaults[row.key] then keep[row.key] = cfg[row.key] end end
  local ok, why = pcall(vh.store.set, "settings", keep)
  if not ok then vh.log("impostazioni non salvate: " .. tostring(why)) end
end
function S.tick(now) if changed_at and now - changed_at >= SAVE_MS then S.save() end end

function S.change(row, by, now)
  local v = cfg[row.key]
  if row.switch then v = not v
  elseif row.list then v = row.list[(index(row.list, v) - 1 + by) % #row.list + 1]
  else
    local n = math.floor((v - row.from) / row.step + 0.5) + by      -- a passi interi: niente 0.30000000000000004
    v = math.max(row.from, math.min(row.to, math.floor((row.from + n * row.step) * 100 + 0.5) / 100))
  end
  if v ~= cfg[row.key] then cfg[row.key], changed_at = v, now end
end

function S.reset(now)
  for key, v in pairs(defaults) do if key ~= "START" then cfg[key] = v end end
  changed_at = now
end

function S.text(row)
  local v = cfg[row.key]
  if row.switch then return v and "sì" or "no" end
  if row.list then return v end
  if row.unit == "°" then return string.format("%.0f°", v) end
  if row.percent then return string.format("%d%%", math.floor(v * 100 + 0.5)) end
  return string.format(row.step % 1 == 0 and "%.0f %s" or "%.1f %s", v, row.unit)
end

return S
