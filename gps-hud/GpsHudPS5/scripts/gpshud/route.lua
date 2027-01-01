-- Solo calcoli, nessuna chiamata al gioco. Un percorso va dalla DESTINAZIONE (punto 1) verso l'auto: il gioco toglie i
-- punti gia' superati, quindi contare dalla fine lascia ferme le frecce. d[i]: metri che mancano dal punto i.
local R = {}

function R.new() return {n = 0, x = {}, y = {}, z = {}, d = {}} end

function R.add(r, x, y, z)
  local n = r.n
  if n > 0 then
    local step = math.sqrt((x - r.x[n]) ^ 2 + (y - r.y[n]) ^ 2)
    if step < 0.05 then return end
    r.d[n + 1] = r.d[n] + step
  else
    r.d[1] = 0.0
  end
  r.n = n + 1
  r.x[n + 1], r.y[n + 1], r.z[n + 1] = x, y, z
end

-- Il punto a S metri dalla destinazione.
function R.at(r, s)
  if s <= 0 then return r.x[1], r.y[1], r.z[1] end
  if s >= r.d[r.n] then return r.x[r.n], r.y[r.n], r.z[r.n] end
  local lo, hi = 1, r.n
  while hi - lo > 1 do
    local mid = (lo + hi) // 2
    if r.d[mid] <= s then lo = mid else hi = mid end
  end
  local t = (s - r.d[lo]) / (r.d[hi] - r.d[lo])
  return r.x[lo] + (r.x[hi] - r.x[lo]) * t, r.y[lo] + (r.y[hi] - r.y[lo]) * t, r.z[lo] + (r.z[hi] - r.z[lo]) * t
end

-- Direzione di marcia (verso la destinazione) tra S + BACK e S + FRONT. nil se i due punti coincidono.
function R.heading(r, back, front)
  local ax, ay = R.at(r, back)
  local bx, by = R.at(r, front)
  local dx, dy = bx - ax, by - ay
  local l = math.sqrt(dx * dx + dy * dy)
  if l < 0.1 then return nil end
  return dx / l, dy / l
end

-- Dove si trova P: metri che mancano, distanza dal percorso. NEAR: cerca solo vicino a quel valore.
function R.project(r, px, py, pz, near)
  local best, s, off = math.huge, 0, math.huge
  for i = 1, r.n - 1 do
    if not near or (r.d[i + 1] > near - 150 and r.d[i] < near + 80) then
      local ax, ay = r.x[i], r.y[i]
      local dx, dy = r.x[i + 1] - ax, r.y[i + 1] - ay
      local t = ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)
      t = t < 0 and 0 or t > 1 and 1 or t
      local far = math.sqrt((ax + dx * t - px) ^ 2 + (ay + dy * t - py) ^ 2)
      local z = r.z[i] + (r.z[i + 1] - r.z[i]) * t
      local score = far + math.max(0, math.abs(pz - z) - 4)   -- un ponte resta un ponte
      if score < best then best, s, off = score, r.d[i] + (r.d[i + 1] - r.d[i]) * t, far end
    end
  end
  return s, off
end

return R
