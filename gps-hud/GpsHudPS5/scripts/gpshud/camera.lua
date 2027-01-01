-- Dal mondo allo schermo, con la telecamera del gioco. Calcolo preso da debugdraw di ViceHook (MIT, Ethan Aldrich).
local C = {}
local NEAR = 0.5

function C.read()
  local w, h = vh.screen()
  if not (w and h and w > 0 and h > 0) then w, h = 16, 9 end
  local fov = vh.native("CAM::GET_GAMEPLAY_CAM_FOV")
  if not (fov > 1 and fov < 179) then return nil end
  local at, turn = vh.native("CAM::GET_GAMEPLAY_CAM_COORD"), vh.native("CAM::GET_GAMEPLAY_CAM_ROT", 2)
  local sp, cp, sy, cy = math.sin(turn.x), math.cos(turn.x), math.sin(turn.z), math.cos(turn.z)
  local t = 2 * math.tan(math.rad(fov) / 2)
  return {x = at.x, y = at.y, z = at.z, rx = cy, ry = sy, ux = sy * sp, uy = -cy * sp, uz = cp,
          fx = -sy * cp, fy = cy * cp, fz = sp, sx = t * w / h, sy = t}
end

-- Punti {x, y, z, ...} del mondo -> {x, y, ...} dello schermo (0..1). nil se dietro la telecamera o fuori schermo.
function C.shape(c, p)
  local out, left, right, up, down = {}, true, true, true, true
  for i = 1, #p, 3 do
    local x, y, z = p[i] - c.x, p[i + 1] - c.y, p[i + 2] - c.z
    local d = x * c.fx + y * c.fy + z * c.fz
    if not (d >= NEAR) then return nil end
    local sx = 0.5 + (x * c.rx + y * c.ry) / (d * c.sx)
    local sy = 0.5 - (x * c.ux + y * c.uy + z * c.uz) / (d * c.sy)
    left, right, up, down = left and sx < 0, right and sx > 1, up and sy < 0, down and sy > 1
    out[#out + 1], out[#out + 2] = sx, sy
  end
  if left or right or up or down then return nil end
  return out
end

return C
