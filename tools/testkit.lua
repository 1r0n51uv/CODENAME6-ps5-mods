-- Base dei test: il gioco finto di ViceHook, i controlli e il salvataggio di cio' che la mod disegna.
local root, out = assert(os.getenv("ROOT"), "lancia tools/test.sh"), os.getenv("OUT")
local tools = root .. "/.deps/vicehook/template-lua/tools/"
package.path = tools .. "?.lua;" .. tools .. "lib/?.lua;" .. package.path
local kit = {fake = dofile(tools .. "fake-game.lua"), mod = arg[1]}
local pass, fail = 0, 0
function kit.check(what, ok, detail)
  print((ok and "ok   " or "FAIL ") .. what .. (detail ~= nil and ("  [" .. tostring(detail) .. "]") or ""))
  if ok then pass = pass + 1 else fail = fail + 1 end
end
function kit.polys()
  local t = {}
  for _, d in ipairs(kit.fake.draws) do if (d.kind or d[1]) == "poly" then t[#t + 1] = d end end
  return t
end
function kit.texts()
  local t = {}
  for _, d in ipairs(kit.fake.draws) do if (d.kind or d[1]) == "text" then t[#t + 1] = d.text or d[2] end end
  return t
end
function kit.picture(id) for name, n in pairs(kit.fake.textures) do if n == id then return name end end end
-- L'ultimo fotogramma in build/<mod>/NAME.tsv. tools/preview.py ne fa un'immagine.
function kit.dump(name)
  local f = assert(io.open(out .. "/" .. name .. ".tsv", "w"))
  for _, d in ipairs(kit.fake.draws) do
    local k = d.kind or d[1]
    if k == "poly" then f:write("P\t", table.concat(d.points or d[2], " "), "\t", d.color or d[3], "\n")
    elseif k == "rect" then f:write(table.concat({"R", d.x or d[2], d.y or d[3], d.w or d[4], d.h or d[5], d.color or d[6]}, "\t"), "\n")
    elseif k == "image" then f:write(table.concat({"I", d.x, d.y, d.w, d.opacity, kit.mod .. "/" .. (kit.picture(d.id) or "")}, "\t"), "\n")
    elseif k == "text" then f:write(table.concat({"T", d.x or d[3], d.y or d[4], d.size or d[5], d.color or d[6], d.align or d[7] or 0, d.text or d[2]}, "\t"), "\n") end
  end
  f:close()
end
function kit.done() print(pass .. " ok, " .. fail .. " falliti") os.exit(fail == 0 and 0 or 1) end
return kit
