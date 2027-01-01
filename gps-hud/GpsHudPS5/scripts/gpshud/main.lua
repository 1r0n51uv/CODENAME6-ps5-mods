-- GPS HUD PS5: il percorso della minimappa sulla strada, con frecce a lato della strada.
-- Ispirata a GPS HUD di garuspl (MIT, https://github.com/garuspl/gta6-gps-hud), riscritta in Lua per ViceLua + VIModLoader.
local settings = require("settings")
local cfg = settings.values
settings.load()
local menu = require("menu")
local R = require("route")
local camera = require("camera")
local gps = require("gps")

local NAME = "GPS HUD PS5 0.7.0"
local GROUND = vh.native_id("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD")
local PAUSED = 0x720E1FEEB8C2F549       -- la stessa funzione che VIModLoader usa per riconoscere la pausa
local OFF_ROUTE = 30        -- m: oltre, le frecce spariscono
local GROUND_A_FRAME = 4    -- ricerche del suolo per fotogramma
local RETRY_MS = 700
local SEEN_MS = 180         -- ogni quanto si ricontrolla se una freccia e' coperta
local APPEAR_MS, HIDE_MS = 350, 160
local HELLO_MS = 6000       -- quanto resta l'avviso all'avvio
local got_logo, logo = pcall(vh.texture, "logo.png")
if not got_logo then logo = nil end
local status, last_logged, logged_at = "avvio", nil, 0
local gz, gn = vh.buffer(16), vh.buffer(32)
-- Prima della 0.31 ViceLua non allinea la memoria a 16 byte, e alcune funzioni del gioco cosi' si bloccano.
local OLD = not pcall(function() return assert(gz.set_entity) end)
local places, places_id = {}, nil     -- [k]: il punto a k * passo metri dalla destinazione
local near                            -- metri mancanti al fotogramma prima
local rays_bad, last_ms = 0, 0
local color = 0xFFFFFF

local function clamp(v, a, b) return v < a and a or v > b and b or v end
local function rgba(alpha) return color << 8 | math.floor(clamp(alpha, 0, 1) * 255 + 0.5) end

-- I colori del percorso: quello del segnaposto (slot 0) e quello delle missioni. Chiesti al gioco, se risponde.
local function pick_color(slot)
  local mine = slot == 0
  color = settings.palette[cfg.COLOR]
  if color then return end
  color = mine and settings.palette.viola or settings.palette.rosa      -- se il gioco non risponde
  local hash = vh.joaat(mine and "COLOR_PERSONAL" or "COLOR_PINK")
  local b = {}
  for i = 1, 4 do b[i] = vh.buffer(16) b[i]:set_i32(0, -1) end
  if not pcall(vh.native, "HUD::_GET_COLOR_FROM_NAME", hash, b[1], b[2], b[3], b[4]) then return end
  local r, g, l = b[1]:i32(0), b[2]:i32(0), b[3]:i32(0)
  for _, v in ipairs({r, g, l}) do if v < 0 or v > 255 then return end end
  if r + g + l > 60 then color = r << 16 | g << 8 | l end    -- quasi nero: non e' una risposta utile
end

-- Il suolo piu' vicino all'altezza Z del percorso, per non finire sul ponte sopra o sulla strada sotto.
local function ground(x, y, z)
  local best, bz = 4, nil
  for _, up in ipairs({1.5, 4.0}) do
    gz:set_u32(0, 0x7FC00000)   -- NaN, come in gps.lua
    if vh.native(GROUND, {x = x, y = y, z = z + up}, gz, gn) then
      local g = gz:f32(0)
      local e = math.abs(g - z)
      if g ~= 0 and e < best then best, bz = e, g end
      if best < 0.6 then break end
    end
  end
  return bz
end

-- Una freccia ">" fatta di due bracci. O: punta. F: avanti. S: di lato. Ogni braccio e' un quadrilatero.
local function chevron(c, ox, oy, oz, fx, fy, fz, sx, sy, sz, w, l, alpha)
  local half, thick = w / 2, l * 0.5
  local drawn = false
  for side = -1, 1, 2 do
    local hx, hy, hz = sx * half * side, sy * half * side, sz * half * side
    local back = l - thick
    local p = camera.shape(c, {
      ox, oy, oz,
      ox + hx - fx * back, oy + hy - fy * back, oz + hz - fz * back,
      ox + hx - fx * l, oy + hy - fy * l, oz + hz - fz * l,
      ox - fx * thick, oy - fy * thick, oz - fz * thick,
    })
    if p then vh.draw.poly(p, rgba(alpha)) drawn = true end
  end
  return drawn
end

local function wipe() places, places_id, near = {}, nil, nil end
local instant_until = 0     -- mentre si regola dal menu i punti nuovi compaiono subito, senza dissolvenza

-- Quanto gira la strada subito dopo S: gradi in radianti, positivo a sinistra. 0 se va quasi dritta.
local function bend(r, s, fx, fy)
  local most = 0
  for _, d in ipairs({14, 22, 30}) do
    if s - d - 4 > 0 then
      local gx, gy = R.heading(r, s - d + 4, s - d - 4)
      if gx then
        local a = math.atan(fx * gy - fy * gx, fx * gx + fy * gy)
        if math.abs(a) > math.abs(most) then most = a end
      end
    end
  end
  return math.abs(most) < math.rad(15) and 0 or clamp(most, -math.pi / 2, math.pi / 2)
end

-- Il punto K, a K * STEP metri dalla destinazione e SIDE metri a destra. Il suolo si cerca una volta sola.
local function place(r, k, step, side, budget, now)
  local p = places[k]
  if not p then
    local s = k * step
    local fx, fy = R.heading(r, s + 2, s - 2)
    if not fx then return nil, budget end
    local x, y, z = R.at(r, s)
    local _, _, z1 = R.at(r, s + 2)
    local _, _, z2 = R.at(r, s - 2)
    p = {x = x + fy * side, y = y - fx * side, z = z, hx = fx, hy = fy, rx = fy, ry = -fx,
         slope = clamp((z2 - z1) / 4, -0.5, 0.5), turn = bend(r, s, fx, fy), retry = 0,
         born = now < instant_until and now - 3000 or now, seen_at = 0, seen = true, vis = 1}
    places[k] = p
  end
  if not p.solid and budget > 0 and now >= p.retry then
    budget = budget - 1
    local g = ground(p.x, p.y, p.z)
    if g then
      p.solid, p.z = true, g
    else
      p.retry = now + RETRY_MS
    end
  end
  return p, budget
end

-- Si vede il punto dalla telecamera? Il raggio attraversa i vetri e si ferma 1,5 m prima. Anche la tua auto copre,
-- tranne quando la telecamera e' dentro.
local function visible(c, car, x, y, z)
  local dx, dy, dz = x - c.x, y - c.y, z - c.z
  local l = math.sqrt(dx * dx + dy * dy + dz * dz)
  if l < 4 then return true end
  local k = (l - 1.5) / l
  local hit, why = vh.raycast({x = c.x, y = c.y, z = c.z}, {x = c.x + dx * k, y = c.y + dy * k, z = c.z + dz * k},
                              {ignore = c.inside and car or nil, options = 7})
  if why then rays_bad = rays_bad + 1 elseif rays_bad > 0 then rays_bad = rays_bad - 1 end
  return not hit
end

-- Ricontrolla le frecce che aspettano da piu' tempo, poche per fotogramma.
local function look(list, c, car, lift, now)
  for _ = 1, cfg.RAYS do
    local old
    for _, p in ipairs(list) do if now - p.seen_at >= SEEN_MS and (not old or p.seen_at < old.seen_at) then old = p end end
    if not old then return end
    local first = old.seen_at == 0
    old.seen_at = now
    old.seen = visible(c, car, old.x, old.y, old.z + lift)
    if first then old.vis = old.seen and 1 or 0 end
  end
end

local function fade(p, dt)
  local step = dt / HIDE_MS
  p.vis = clamp(p.vis + (p.seen and step or -step), 0, 1)
  return p.vis
end

-- Rivolte a chi arriva. Punta in su: avanti. Inclinata o di lato: la strada gira da quella parte.
-- Dal menu si girano in tre modi: ROTATE nel piano della freccia, YAW come una porta, PITCH in avanti fino a terra.
local function draw_arrow(c, p, alpha)
  local a, yaw, pitch, l = p.turn - math.rad(cfg.ROTATE), math.rad(cfg.YAW), math.rad(cfg.PITCH), cfg.SIZE
  local cy, sy = math.cos(yaw), math.sin(yaw)
  local rx, ry = p.rx * cy - p.hx * sy, p.ry * cy - p.hy * sy            -- la destra della freccia
  local k = math.sin(pitch)
  local uz = math.cos(pitch) + p.slope * cy * k                          -- il suo "su"; sdraiata segue la salita
  local ux, uy = (p.hx * cy + p.rx * sy) * k, (p.hy * cy + p.ry * sy) * k
  local ca, sa = math.cos(a), math.sin(a)
  local tx, ty, tz = ux * ca - rx * sa, uy * ca - ry * sa, uz * ca       -- verso la punta
  return chevron(c, p.x + tx * l / 2, p.y + ty * l / 2, p.z + cfg.HEIGHT + tz * l / 2, tx, ty, tz,
                 rx * ca + ux * sa, ry * ca + uy * sa, uz * sa, l * 1.15, l, alpha * cfg.OPACITY)
end

local function draw(r, me, car, speed, now)
  if r.id ~= places_id then wipe() places_id = r.id pick_color(r.slot) end
  local s, off = R.project(r, me.x, me.y, me.z, near)
  if off > 20 and near then s, off = R.project(r, me.x, me.y, me.z) end
  near = s
  if off > OFF_ROUTE then wipe() return string.format("fuori dal percorso (%.0f m)", off) end
  local c = camera.read()
  if not c then return "telecamera non leggibile" end
  c.inside = (c.x - me.x) ^ 2 + (c.y - me.y) ^ 2 < 2.5 ^ 2
  local dt = clamp(now - last_ms, 0, 100)
  last_ms = now

  local step, start = cfg.SPACING, cfg.MIN_DIST
  local most = clamp(cfg.MAX_DIST + speed * 2, cfg.MAX_DIST, math.max(cfg.MAX_DIST, cfg.MAX_SPEED))
  local first, last = math.floor((s - start) / step), math.max(1, math.ceil((s - most) / step))
  for k in pairs(places) do if k > first + 3 or k < last - 3 then places[k] = nil end end

  local list, budget, solid = {}, GROUND_A_FRAME, 0
  for k = first, last, -1 do        -- prima i piu' vicini: a loro tocca il suolo per primi
    local p
    p, budget = place(r, k, step, cfg.SIDE, budget, now)
    if p then
      p.ahead = s - k * step
      list[#list + 1] = p
      if p.solid then solid = solid + 1 end
    end
  end

  local rays = cfg.HIDE_BEHIND and rays_bad < 20
  if rays then look(list, c, car, cfg.HEIGHT, now) end
  local drawn, hidden = 0, 0
  for _, p in ipairs(list) do
    -- senza suolo certo si aspetta un attimo, per non disegnare a mezz'aria
    local age = now - p.born - (p.solid and 0 or 1000)
    p.alpha = clamp(math.min((most - p.ahead) / 20, (p.ahead - start) / 3, age / APPEAR_MS), 0, 1)
    if rays then
      p.alpha = p.alpha * fade(p, dt)
      if p.vis < 0.02 then hidden = hidden + 1 end
    end
    if p.alpha >= 0.02 and draw_arrow(c, p, p.alpha) then
      drawn = drawn + 1
    end
  end
  if not cfg.DEBUG then return "" end

  local check = list[2]       -- la nostra telecamera contro il calcolo del gioco, solo per la riga di stato
  local wx, wy
  if check then wx, wy = vh.world_to_screen({x = check.x, y = check.y, z = check.z}) end
  local mine = wx and camera.shape(c, {check.x, check.y, check.z})
  local cam = mine and string.format(", telecamera %.3f", math.max(math.abs(mine[1] - wx), math.abs(mine[2] - wy))) or ""
  return string.format("%s, %s, mancano %.0f m, %d disegnate, %d coperte, %d/%d a terra, lato %.1f, #%06X%s%s", cfg.START,
                       gps.status, s, drawn, hidden, solid, #list, off, color, cam,
                       rays_bad >= 20 and ", raggi non disponibili" or "")
end

-- In pausa niente e nessuno si muove. Se il gioco dice "pausa" mentre l'auto si sposta, la risposta vuol dire altro
-- in questa versione, e da li' in poi non le crediamo piu'.
local stood, pause_lies
local function in_pause(at)
  local moved = stood and (at.x - stood.x) ^ 2 + (at.y - stood.y) ^ 2 > 1e-4
  stood = at
  if pause_lies then return false end
  local p = vh.native(PAUSED)
  if p == true or math.type(p) == "integer" and p & 0xFF ~= 0 then
    if moved then pause_lies = true vh.log("il controllo della pausa non e' affidabile qui: spento") end
    return not moved
  end
  return false
end

local function frame(now)
  if OLD then return "ViceLua.asi e' troppo vecchio: serve la versione 0.31 o successiva" end
  if cfg.START == "spento" then return "spento" end
  local me = vh.native("PLAYER::PLAYER_PED_ID")
  if not me then wipe() return "nessun giocatore" end
  if vh.native("CAM::IS_SCREEN_FADED_OUT") and not vh.native("CAM::IS_SCREEN_FADED_IN") then return "schermo nero" end
  local car = vh.native("PED::GET_VEHICLE_PED_IS_USING", me, false)
  if not car then gps.forget() wipe() return "sali su un veicolo" end
  local at = vh.native("ENTITY::GET_ENTITY_COORDS", car, false)
  if in_pause(at) then return nil end
  local r = gps.update(at, now)
  if not r then wipe() return gps.status end
  return draw(r, at, car, vh.native("ENTITY::GET_ENTITY_SPEED", car), now)
end

-- VIModLoader all'avvio nomina solo ViceLua.asi: che la mod c'e' lo dice lei, quando la partita si vede.
local hello_at, hello_done
local function hello(now)
  if hello_done then return end
  if not hello_at then
    if not vh.native("PLAYER::PLAYER_PED_ID") then return end
    if vh.native("CAM::IS_SCREEN_FADED_OUT") and not vh.native("CAM::IS_SCREEN_FADED_IN") then return end
    hello_at = now
  end
  local age = now - hello_at
  if age >= HELLO_MS then hello_done = true return end
  local seen = clamp(math.min(age / 300, (HELLO_MS - age) / 500), 0, 1)
  local function ink(c, a) return c << 8 | math.floor(a * seen + 0.5) end
  local x, y, w = 0.365, 0.06, 0.27
  vh.draw.rect(x, y, w, 0.085, ink(0x0E1016, 0xD8))
  vh.draw.rect(x, y, w, 0.004, ink(0xFF3FA4, 0xFF))
  if logo then vh.draw.image(logo, x + 0.010, y + 0.014, 0.034, 0, seen) end
  vh.draw.text(NAME .. " caricata", x + 0.053, y + 0.018, 0.026, ink(0xFFFFFF, 0xFF))
  vh.draw.text("touchpad + croce: menu", x + 0.053, y + 0.050, 0.019, ink(0x9AA0AE, 0xFF))
end

local broken
-- Ogni modifica si vede subito. Solo queste spostano i punti o ne cambiano il colore.
local MOVES = {START = true, SIDE = true, SPACING = true, COLOR = true}
menu.start(function(key)
  if key and not MOVES[key] then return end
  instant_until = vh.ticks() + 600
  wipe()
end, logo)
vh.hotkey(cfg.KEY, function() if not broken then menu.toggle(vh.ticks()) end end)
vh.hotkey(cfg.MODE_KEY, function()
  settings.change(settings.rows[1], 1, vh.ticks())
  wipe()
  vh.notify("GPS HUD: " .. cfg.START)
end)
vh.on_unload(settings.save)

vh.on_frame(function()
  local now = vh.ticks()
  if not broken then
    local ok, got = pcall(frame, now)
    if ok then status = got else
      broken, status = true, "ERRORE: " .. tostring(got)
      vh.log(status)
    end
  end
  if not broken then
    local ok, why = pcall(function() menu.frame(now) settings.tick(now) hello(now) end)
    if not ok then broken, status = true, "ERRORE nel menu: " .. tostring(why) vh.log(status) end
  end
  if status and (cfg.DEBUG or broken) then
    vh.draw.text(NAME .. ": " .. status, 0.02, 0.02, 0.02, broken and 0xFF5050FF or 0xFFFFFFFF)
    if now >= logged_at and status ~= last_logged then
      logged_at, last_logged = now + 5000, status
      vh.log(status)
    end
  end
end)

vh.log(NAME .. " caricata, modo " .. cfg.START)
