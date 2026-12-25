-- Standalone: works with Execute and Live Reload.
local owner = game:GetService("Players").LocalPlayer
local previous = owner:FindFirstChild("_CCGiftESPStop")
if previous then
    if previous:IsA("BindableEvent") then previous:Fire() end
    previous:Destroy()
end
local stopEvent = Instance.new("BindableEvent")
stopEvent.Name = "_CCGiftESPStop"
stopEvent.Parent = owner
local running = true
local connections = {}
local cleanups = {}
local STATE = {}
function STATE.alive() return running end
function STATE.onCleanup(callback) table.insert(cleanups, callback) end
function STATE.connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end
stopEvent.Event:Connect(function()
    if not running then return end
    running = false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    for _, callback in ipairs(cleanups) do pcall(callback) end
end)
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
local enabled = true
local marks = {}
local status = Drawing.new("Text")
status.Size = 17
status.Outline = true
status.Color = Color3.fromRGB(255, 225, 90)
status.Position = Vector2.new(15, 95)
status.Visible = true

local function removeMark(m)
    m.text:Remove()
    m.line:Remove()
end

STATE.onCleanup(function()
    status:Remove()
    for _, m in pairs(marks) do removeMark(m) end
    table.clear(marks)
end)

STATE.connect(Input.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.F6 then enabled = not enabled end
end)

task.spawn(function()
while STATE.alive() do
    local folder = workspace:FindFirstChild("XmasMyPresents")
    local camera = workspace.CurrentCamera
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local seen = {}
    local count = 0
    if folder and camera then
        for _, gift in ipairs(folder:GetChildren()) do
            local part = if gift:IsA("BasePart") then gift else gift:FindFirstChildWhichIsA("BasePart", true)
            if part then
                count += 1
                seen[gift] = true
                local m = marks[gift]
                if not m then
                    local t = Drawing.new("Text")
                    t.Size = 19
                    t.Center = true
                    t.Outline = true
                    t.Color = Color3.fromRGB(80, 255, 130)
                    local l = Drawing.new("Line")
                    l.Color = t.Color
                    l.Thickness = 2
                    m = {text = t, line = l}
                    marks[gift] = m
                end
                local point, visible = camera:WorldToViewportPoint(part.Position)
                local viewport = camera.ViewportSize
                local center = viewport / 2
                local pos = Vector2.new(point.X, point.Y)
                if not visible then
                    local direction = pos - center
                    if point.Z <= 0 then direction = -direction end
                    if direction.Magnitude < 0.1 then direction = Vector2.new(0, -1) end
                    local half = center - Vector2.new(85, 55)
                    local factor = math.min(half.X / math.max(math.abs(direction.X), 0.01), half.Y / math.max(math.abs(direction.Y), 0.01))
                    pos = center + direction * factor
                end
                local distance = if root then math.floor((root.Position - part.Position).Magnitude) else 0
                m.text.Text = string.format("QUA %d | %d studs%s", count, distance, if visible then "" else " >>")
                m.text.Position = pos - Vector2.new(0, 22)
                m.text.Visible = enabled
                m.line.From = Vector2.new(center.X, viewport.Y - 45)
                m.line.To = pos
                m.line.Visible = enabled
            end
        end
    end
    for gift, m in pairs(marks) do
        if not seen[gift] then
            removeMark(m)
            marks[gift] = nil
        end
    end
    local inWinter = root and (root.Position - Vector3.new(9000, 502, 4970)).Magnitude < 700
    status.Text = if not enabled then "Gift ESP: OFF | F6" elseif not inWinter then "Gift ESP: vao Teleport > Winter Wonderland | F6" elseif count == 0 then "Gift ESP: 0 qua hien co - cho dot spawn (~4 phut) | F6" else string.format("Gift ESP: %d qua | F6 bat/tat", count)
    task.wait(0.15)
end
end)

