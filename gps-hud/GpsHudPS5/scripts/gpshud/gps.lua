-- Legge il percorso della minimappa con le funzioni del gioco: nessun indirizzo di memoria.
--   _GET_POINTS_COUNT_OF_ROUTE_IN_GPS_SLOT(slot) e _GET_POINT_OF_ROUTE_IN_GPS_SLOT(slot, int* indice, Vector3* punto)
-- Il gioco non controlla il numero di slot: mai fuori da 0..7.
local R = require("route")
local G = {status = "avvio"}
local COUNT, POINT = 0x5A9D873E78161EBA, 0xD60E129B40A3CD50
local SLOTS, MOST, CHUNK, LOOK_MS = 8, 12000, 250, 250
local START_NEAR = 150     -- il percorso deve passare entro questi metri dall'auto

local index, out = vh.buffer(16), vh.buffer(32)
local route, slot          -- quello in uso
local job                  -- quello che si sta leggendo
local look_at = 0

local function count(s)
  local n = vh.native(COUNT, s)
  return n >= 2 and n <= MOST and n or 0
end

local function point(s, i)
  index:set_i32(0, i)
  out:set_u32(0, 0x7FC00000)   -- NaN: se il gioco non scrive niente ce ne accorgiamo, qualunque cosa risponda
  if not vh.native(POINT, s, index, out) then return nil end
  local p = out:vector(0)
  if p.x ~= p.x or p.y ~= p.y or p.z ~= p.z or (p.x == 0 and p.y == 0 and p.z == 0) then return nil end
  return p
end

local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- Il punto E contando dalla destinazione (0 = la destinazione).
local function from_end(s, n, e, flipped) return point(s, flipped and e or n - 1 - e) end

-- Lo slot 0 e' quello del segnaposto; gli altri servono per le missioni.
local function choose(me)
  for s = 0, SLOTS - 1 do
    local n = count(s)
    if n > 0 then
      local a, b = point(s, 0), point(s, n - 1)
      if a and b then
        local da, db = far(a, me), far(b, me)
        if math.min(da, db) < START_NEAR then return s, n, da > db end
      end
    end
  end
end

-- Lo stesso percorso di prima, solo piu' corto? Confronta la destinazione e un punto in mezzo.
local function same(r, s, n, flipped)
  if not r or r.slot ~= s or r.flipped ~= flipped or n > r.count then return false end
  for _, e in ipairs({0, n // 2, math.max(0, n - 4)}) do
    local p, q = from_end(s, n, e, flipped), r.raw[e + 1]
    if not p or not q or far(p, q) > 1 then return false end
  end
  return true
end

local function read_on()
  local j = job
  local n = count(j.slot)
  if n == 0 or n > j.count then job = nil return end   -- cambiato mentre lo leggevo: si ricomincia
  local first = from_end(j.slot, n, 0, j.flipped)
  if not first or (j.raw[1] and far(first, j.raw[1]) > 1) then job = nil return end
  for _ = 1, CHUNK do
    if j.e >= n then
      job = nil
      if j.r.n >= 2 then
        j.r.raw, j.r.slot, j.r.count, j.r.flipped, j.r.id = j.raw, j.slot, j.count, j.flipped, j.id
        route = j.r
      end
      return
    end
    local p = from_end(j.slot, n, j.e, j.flipped)
    if not p then job = nil return end
    j.e = j.e + 1
    j.raw[j.e] = p
    R.add(j.r, p.x, p.y, p.z)
  end
end

local ids = 0
-- Una volta per fotogramma. Da' il percorso, o nil.
function G.update(me, now)
  if now >= look_at then
    look_at = now + LOOK_MS
    local s, n, flipped = choose(me)
    if not s then
      route, job = nil, nil
      G.status = "nessun percorso: metti un segnaposto"
      return nil
    end
    if not same(route, s, n, flipped) then
      if not (job and job.slot == s and job.flipped == flipped and n <= job.count) then
        ids = ids + 1
        job = {slot = s, count = n, flipped = flipped, e = 0, raw = {}, r = R.new(), id = ids}
      end
    else
      job = nil
    end
    G.status = string.format("slot %d, %d punti", s, n)
  end
  if job then read_on() end
  return route
end

function G.forget() route, job, look_at = nil, nil, 0 end

return G
