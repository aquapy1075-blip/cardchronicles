-- Footprints quest entrance guide | standalone Execute
assert(game.GameId == 9844129216, "Run this in Anime Card Chronicles.")
local player = game:GetService("Players").LocalPlayer
local previous = player:FindFirstChild("_CCFootprintsGuideStop")
if previous then
    if previous:IsA("BindableEvent") then previous:Fire() end
    previous:Destroy()
end
local alive = true
local stopEvent = Instance.new("BindableEvent")
stopEvent.Name = "_CCFootprintsGuideStop"
stopEvent.Parent = player
local line = Drawing.new("Line")
line.Color = Color3.fromRGB(255, 225, 40)
line.Thickness = 2.5
local label = Drawing.new("Text")
label.Color = line.Color
label.Size, label.Center, label.Outline = 20, true, true
local marker = Drawing.new("Circle")
marker.Color, marker.Thickness, marker.Radius = line.Color, 2, 10
local connection
local function stop()
    if not alive then return end
    alive = false
    if connection then connection:Disconnect() end
    line:Remove()
    label:Remove()
    marker:Remove()
    if stopEvent.Parent then stopEvent:Destroy() end
end
connection = stopEvent.Event:Connect(stop)
local function update()
    local trail = workspace:FindFirstChild("XmasTrail")
    if trail and #trail:GetChildren() > 0 then stop(); return end
    local map = workspace:FindFirstChild("WinterWonderland")
    local prompts = map and map:FindFirstChild("SaveChristmasPrompts")
    local target = prompts and prompts:FindFirstChild("XmasTrailPrompt")
    local camera = workspace.CurrentCamera
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not target or not target:IsA("BasePart") or not camera or not root then
        line.Visible, label.Visible, marker.Visible = false, false, false
        stopEvent:SetAttribute("Visible", false)
        return
    end
    local point, visible = camera:WorldToViewportPoint(target.Position + Vector3.new(0, 2, 0))
    local viewport = camera.ViewportSize
    local center = viewport / 2
    local position = Vector2.new(point.X, point.Y)
    if not visible then
        local direction = position - center
        if point.Z <= 0 then direction = -direction end
        if direction.Magnitude < 0.01 then direction = Vector2.new(0, -1) end
        local half = Vector2.new(math.max(20, center.X - 120), math.max(20, center.Y - 60))
        local scale = math.min(half.X / math.max(0.01, math.abs(direction.X)),
            half.Y / math.max(0.01, math.abs(direction.Y)))
        position = center + direction * scale
    end
    local distance = (root.Position - target.Position).Magnitude
    line.From = Vector2.new(center.X, viewport.Y - 40)
    line.To = position
    marker.Position = position
    label.Position = position - Vector2.new(0, 30)
    label.Text = string.format("FOOTPRINTS | %d studs%s", math.floor(distance),
        if distance <= 10 then " | E: Follow" elseif visible then "" else " >>")
    line.Visible, label.Visible, marker.Visible = true, true, true
    stopEvent:SetAttribute("Visible", true)
    stopEvent:SetAttribute("Distance", math.floor(distance))
end
task.spawn(function()
    while alive do
        local ok, err = pcall(update)
        if not ok then stop(); warn("[CC Footprints Guide] " .. tostring(err)); break end
        task.wait(0.1)
    end
end)
