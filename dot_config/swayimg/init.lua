-- Open a normal tiled window instead of floating over the terminal.
swayimg.overlay = false

-- Include subdirectories.
swayimg.imagelist.recursive = true

-- Keep thumbnails in ~/.cache/swayimg between runs.
swayimg.gallery.pstore = true

-- Larger thumbnails, shaped like the image instead of cropped to a square.
swayimg.gallery.thumb_size = 400
swayimg.gallery.aspect = "keep"

-- Show the full path in the otherwise empty bottom right corner.
swayimg.viewer.text = { bottomright = { "{path}" } }
swayimg.gallery.text = { bottomright = { "{path}" } }

local function quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function exists(path)
  local f = io.open(path)
  if f then f:close() end
  return f ~= nil
end

-- Marked images, or the current one if none are marked.
local function targets(mode)
  local paths = {}
  for _, entry in ipairs(swayimg.imagelist.get()) do
    if entry.mark then table.insert(paths, entry.path) end
  end
  if #paths == 0 then
    local image = mode.get_image()
    if image then table.insert(paths, image.path) end
  end
  return paths
end

-- Run command on the targets, then drop the files it moved from the list.
local function act(mode, command, verb)
  local paths = targets(mode)
  if #paths == 0 then return end
  local quoted = {}
  for i, path in ipairs(paths) do quoted[i] = quote(path) end
  os.execute(command .. " " .. table.concat(quoted, " "))
  local gone = {}
  for _, path in ipairs(paths) do
    if not exists(path) then table.insert(gone, path) end
  end
  swayimg.imagelist.remove(gone)
  swayimg.text.status = verb .. " " .. #gone .. " of " .. #paths
end

-- hjkl: move the selection in the gallery, pan like the arrows in the viewer.
local keys = { h = { "left", 1, 0 }, j = { "down", 0, -1 },
               k = { "up", 0, 1 }, l = { "right", -1, 0 } }
for key, k in pairs(keys) do
  swayimg.gallery.on_key(key, function() swayimg.gallery.select(k[1]) end)
  swayimg.viewer.on_key(key, function()
    local pos, wnd = swayimg.viewer.get_position(), swayimg.get_window_size()
    swayimg.viewer.set_abs_position(pos.x + math.floor(k[2] * wnd.width / 10),
                                    pos.y + math.floor(k[3] * wnd.height / 10))
  end)
end

-- g/G: first and last image in the gallery.
swayimg.gallery.on_key("g", function() swayimg.gallery.select("first") end)
swayimg.gallery.on_key("Shift-g", function() swayimg.gallery.select("last") end)

-- n/p: next and previous image.
swayimg.viewer.on_key("n", function() swayimg.viewer.open("next") end)
swayimg.viewer.on_key("p", function() swayimg.viewer.open("prev") end)

-- _ and |: flip vertically and horizontally.
swayimg.viewer.on_key("Shift-underscore", swayimg.viewer.flip_vertical)
swayimg.viewer.on_key("Shift-bar", swayimg.viewer.flip_horizontal)

-- q: back to the gallery from an image, quit from the gallery.
swayimg.viewer.on_key("q", function() swayimg.mode = "gallery" end)
swayimg.gallery.on_key("q", function() swayimg.exit() end)

-- 0: zoom to 100%.
swayimg.viewer.on_key("0", function() swayimg.viewer.set_fix_scale("real") end)

for _, mode in ipairs({ swayimg.viewer, swayimg.gallery }) do
  -- m: toggle mark.
  mode.on_key("m", function() mode.mark_image() end)
  -- v: play the current file on loop in mpv, detached from swayimg.
  mode.on_key("v", function()
    local image = mode.get_image()
    if not image then return end
    os.execute("setsid -f mpv --loop-file=inf -- " .. quote(image.path) .. " >/dev/null 2>&1")
  end)
  -- y: copy the current image's path to the clipboard.
  mode.on_key("y", function()
    local image = mode.get_image()
    if not image then return end
    local clip = io.popen("clip", "w")
    clip:write(image.path)
    clip:close()
    swayimg.text.status = "Copied " .. image.path
  end)
  mode.on_key("Ctrl-i", function() act(mode, "photo-import", "Imported") end)
  mode.on_key("Ctrl-d", function() act(mode, "gio trash --", "Trashed") end)
end
