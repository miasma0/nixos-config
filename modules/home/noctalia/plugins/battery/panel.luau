local ROOT = "/sys/class/power_supply/"

local function read(path)
  local raw = noctalia.readFile(path)
  return raw and (raw:gsub("%s+$", "")) or nil
end

local function packs()
  local names = noctalia.listDir(ROOT) or {}
  table.sort(names)
  local found = {}
  for _, name in ipairs(names) do
    if name:match("^BAT") then
      local dir = ROOT .. name .. "/"
      local now = tonumber(read(dir .. "energy_now"))
      local full = tonumber(read(dir .. "energy_full"))
      local design = tonumber(read(dir .. "energy_full_design"))
      if now and full and design and full > 0 and design > 0 then
        table.insert(found, {
          name = name, now = now, full = full, design = design,
          status = read(dir .. "status") or "Unknown",
        })
      end
    end
  end
  return found
end

local function meter(title, value, detail)
  return ui.column({ gap = 4 }, {
    ui.row({ justify = "space_between" }, {
      ui.label({ text = title, fontWeight = "bold" }),
      ui.label({ text = string.format("%.0f%%", value * 100) }),
    }),
    ui.progress({ progress = math.min(value, 1), height = 8 }),
    ui.label({ text = detail, fontSize = 12, color = "on_surface_variant" }),
  })
end

local function render()
  local rows = {}
  local now, full = 0, 0
  for _, p in ipairs(packs()) do
    now, full = now + p.now, full + p.full
    table.insert(rows, meter(p.name, p.now / p.full,
      string.format("%s · health %.0f%% · %.1f of %.1f Wh",
        p.status, 100 * p.full / p.design, p.full / 1e6, p.design / 1e6)))
  end
  if full > 0 then
    table.insert(rows, 1, meter("Total", now / full, "All packs combined"))
  else
    rows = { ui.label({ text = "No battery found." }) }
  end
  panel.render(ui.column({ gap = 16, padding = 8 }, rows))
end

noctalia.setUpdateInterval(5000)

function onOpen()
  render()
end

function update()
  render()
end
