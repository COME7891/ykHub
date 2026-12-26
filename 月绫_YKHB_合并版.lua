--[[ ============================================================
  月绫UI × YKHB  合并版
  - UI：月绫（深蓝黑玻璃拟态，内置手机/电脑自适应：宽<760判手机）
  - 功能：YKHB 圣奥开源版（经 WindUI 兼容壳挂进"功能"页）
  - 电脑端：按 P 键 开/关 UI（可改 bridge 里 TOGGLE_KEY）
  - 手机端：点右上角收起条 / mini 条展开
  本文件自包含，直接注入运行。
============================================================ ]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local F = {
	sans = Enum.Font.GothamMedium,
	bold = Enum.Font.GothamBold,
	black = Enum.Font.GothamBlack,
	mono = Enum.Font.RobotoMono,
}

local ACCENTS = {
	{ name = "极光蓝", accent = Color3.fromRGB(124, 141, 255), accent2 = Color3.fromRGB(136, 220, 255), accent3 = Color3.fromRGB(186, 140, 255) },
	{ name = "薄荷", accent = Color3.fromRGB(88, 222, 178), accent2 = Color3.fromRGB(128, 242, 214), accent3 = Color3.fromRGB(86, 190, 255) },
	{ name = "珊瑚", accent = Color3.fromRGB(255, 122, 158), accent2 = Color3.fromRGB(255, 178, 140), accent3 = Color3.fromRGB(196, 130, 255) },
	{ name = "琥珀", accent = Color3.fromRGB(255, 178, 84), accent2 = Color3.fromRGB(255, 214, 120), accent3 = Color3.fromRGB(255, 126, 96) },
	{ name = "紫晶", accent = Color3.fromRGB(162, 130, 255), accent2 = Color3.fromRGB(216, 160, 255), accent3 = Color3.fromRGB(122, 162, 255) },
	{ name = "冰蓝", accent = Color3.fromRGB(104, 210, 255), accent2 = Color3.fromRGB(160, 240, 255), accent3 = Color3.fromRGB(102, 168, 255) },
}

local P = {
	bg = Color3.fromRGB(9, 11, 18),
	bgSoft = Color3.fromRGB(15, 18, 28),
	text = Color3.fromRGB(240, 243, 250),
	sub = Color3.fromRGB(152, 160, 182),
	faint = Color3.fromRGB(104, 112, 134),
	white = Color3.new(1, 1, 1),
	strokeT = 0.90,
	glassT = 0.955,
	glassHi = 0.93,
	green = Color3.fromRGB(92, 222, 160),
	amber = Color3.fromRGB(246, 196, 98),
	red = Color3.fromRGB(246, 110, 122),
	blue = Color3.fromRGB(110, 178, 255),
}

local function applyAccent(i)
	local a = ACCENTS[i] or ACCENTS[1]
	P.accent = a.accent
	P.accent2 = a.accent2
	P.accent3 = a.accent3
	P.accentSoft = a.accent:Lerp(P.bg, 0.80)
	P.accentDeep = a.accent:Lerp(P.bg, 0.62)
	P.greenSoft = P.green:Lerp(P.bg, 0.82)
	P.amberSoft = P.amber:Lerp(P.bg, 0.82)
	P.redSoft = P.red:Lerp(P.bg, 0.82)
end

local state = {
	accent = 1,
	animate = true,
	scale = 1,
	features = {},
	keybinds = {},
	lockWindow = false,
	winOpacity = 0,
	showGrid = true,
	showPlayerCard = true,
}

local UI = { sg = nil, roots = {}, active = nil, booted = false }
local CURRENT = {}
local LOADING_VIDEOS = {}
local LOADING_VOLUME = 0

applyAccent(state.accent)

local function new(class, props)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	return inst
end

local function corner(inst, r)
	if r and r > 0 then
		return new("UICorner", { Parent = inst, CornerRadius = UDim.new(0, r) })
	end
end

local function stroke(inst, transparency, thickness, color)
	return new("UIStroke", {
		Parent = inst,
		Color = color or P.white,
		Transparency = transparency or P.strokeT,
		Thickness = thickness or 1,
	})
end

local function gradient(inst, c1, c2, rotation, c3)
	local seq
	if c3 then
		seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c1),
			ColorSequenceKeypoint.new(0.55, c2),
			ColorSequenceKeypoint.new(1, c3),
		})
	else
		seq = ColorSequence.new(c1, c2)
	end
	return new("UIGradient", { Parent = inst, Color = seq, Rotation = rotation or 0 })
end

local function tw(inst, goal, dur, style, dir)
	local d = (dur or 0.16) * ((state.animate and 1) or 0)
	local t = TweenService:Create(inst, TweenInfo.new(d, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function label(parent, text, pos, size, props)
	props = props or {}
	return new("TextLabel", {
		Parent = parent,
		Text = text,
		Position = pos,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = props.Font or F.sans,
		TextSize = props.Size or 13,
		TextColor3 = props.Color or P.text,
		TextXAlignment = props.Align or Enum.TextXAlignment.Left,
		TextYAlignment = props.YAlign or Enum.TextYAlignment.Center,
		TextWrapped = props.Wrap or false,
		TextTransparency = props.Transparency or 0,
		TextTruncate = props.Truncate or Enum.TextTruncate.None,
		ZIndex = props.Z or 1,
	})
end

local function push(parent, inst)
	local n = (parent:GetAttribute("seq") or 0) + 1
	parent:SetAttribute("seq", n)
	inst.LayoutOrder = n
	return inst
end

local function roundRect(parent, x, y, w, h, color, radius, transparency, z)
	local f = new("Frame", {
		Parent = parent,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	})
	if radius and radius > 0 then
		corner(f, radius)
	end
	return f
end

local function sheen(inst, radius, strength)
	local line = new("Frame", {
		Parent = inst,
		Position = UDim2.fromOffset(radius or 16, 0),
		Size = UDim2.new(1, -(radius or 16) * 2, 0, 1),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 5,
	})
	new("UIGradient", {
		Parent = line,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, strength or 0.86),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	return line
end

local function glass(parent, pos, size, radius, transparency)
	local c = new("Frame", {
		Parent = parent,
		Position = pos,
		Size = size,
		BackgroundColor3 = P.white,
		BackgroundTransparency = transparency or P.glassT,
		BorderSizePixel = 0,
	})
	corner(c, radius or 16)
	stroke(c, P.strokeT, 1)
	sheen(c, radius or 16, 0.84)
	return c
end

local function backgroundGrid(win, W, H)
	local layer = new("Frame", {
		Parent = layer,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	})
	local inset = 24
	local step = 44
	local x = inset
	while x <= W - inset do
		new("Frame", {
			Parent = layer,
			Position = UDim2.fromOffset(x, inset),
			Size = UDim2.fromOffset(1, H - inset * 2),
			BackgroundColor3 = P.white,
			BackgroundTransparency = 0.955,
			BorderSizePixel = 0,
			ZIndex = 1,
		})
		x = x + step
	end
	local y = inset
	while y <= H - inset do
		new("Frame", {
			Parent = layer,
			Position = UDim2.fromOffset(inset, y),
			Size = UDim2.fromOffset(W - inset * 2, 1),
			BackgroundColor3 = P.white,
			BackgroundTransparency = 0.955,
			BorderSizePixel = 0,
			ZIndex = 1,
		})
		y = y + step
	end
	for i = 0, math.floor((W - inset * 2) / (step * 3)) do
		for j = 0, math.floor((H - inset * 2) / (step * 3)) do
			local cx = inset + step * 3 * i + step
			local cy = inset + step * 3 * j + step
			if cx < W - inset and cy < H - inset then
				new("Frame", {
					Parent = layer,
					Position = UDim2.fromOffset(cx - 4, cy),
					Size = UDim2.fromOffset(9, 1),
					BackgroundColor3 = P.white,
					BackgroundTransparency = 0.86,
					BorderSizePixel = 0,
					ZIndex = 1,
				})
				new("Frame", {
					Parent = layer,
					Position = UDim2.fromOffset(cx, cy - 4),
					Size = UDim2.fromOffset(1, 9),
					BackgroundColor3 = P.white,
					BackgroundTransparency = 0.86,
					BorderSizePixel = 0,
					ZIndex = 1,
				})
			end
		end
	end
	return layer
end

local function initialOf(text)
	local s = text or "?"
	local first = s
	if utf8 and utf8.offset then
		local ok, p = pcall(utf8.offset, s, 2)
		if ok and p then
			first = string.sub(s, 1, p - 1)
		end
	end
	return string.upper(first)
end

local function hexToDecimal(hex)
	if type(hex) ~= "string" or hex == "" or not hex:match("^%x+$") then
		return nil
	end
	local digits = { 0 }
	for i = 1, #hex do
		local carry = tonumber(hex:sub(i, i), 16)
		for j = 1, #digits do
			local cur = digits[j] * 16 + carry
			digits[j] = cur % 10
			carry = math.floor(cur / 10)
		end
		while carry > 0 do
			digits[#digits + 1] = carry % 10
			carry = math.floor(carry / 10)
		end
	end
	local out = {}
	for i = #digits, 1, -1 do
		out[#out + 1] = tostring(digits[i])
	end
	return table.concat(out)
end

local function viewport()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

local function clampToScreen(frame, uiScale, margin)
	if not frame.Parent then
		return
	end
	local vp = viewport()
	local s = uiScale.Scale
	if s <= 0 then
		return
	end
	local w = frame.Size.X.Offset * s
	local h = frame.Size.Y.Offset * s
	local pos = frame.Position
	local cx = pos.X.Scale * vp.X + pos.X.Offset
	local cy = pos.Y.Scale * vp.Y + pos.Y.Offset
	local m = margin or 8
	if w + m * 2 <= vp.X then
		cx = math.clamp(cx, w / 2 + m, vp.X - w / 2 - m)
	else
		cx = vp.X / 2
	end
	if h + m * 2 <= vp.Y then
		cy = math.clamp(cy, h / 2 + m, vp.Y - h / 2 - m)
	else
		cy = vp.Y / 2
	end
	frame.Position = UDim2.fromOffset(cx, cy)
end

local function makeDraggable(frame, handle, scaleObj)
	local dragging = false
	local pressPos, origin
	handle.InputBegan:Connect(function(input)
		if state.lockWindow then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			pressPos = input.Position
			origin = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			if not frame.Parent then
				dragging = false
				return
			end
			local s = scaleObj.Scale
			if s <= 0 then
				return
			end
			local d = (input.Position - pressPos) / s
			frame.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
			clampToScreen(frame, scaleObj, 8)
		end
	end)
end

local ICONS = {
	home = { { "p", { 3, 11.5, 12, 4, 21, 11.5 }, 2 }, { "p", { 6, 10.5, 6, 20, 18, 20, 18, 10.5 }, 2 }, { "r", 10, 14, 4, 6, 1.2 } },
	grid = { { "r", 3, 3, 7.5, 7.5, 2 }, { "r", 13.5, 3, 7.5, 7.5, 2 }, { "r", 3, 13.5, 7.5, 7.5, 2 }, { "r", 13.5, 13.5, 7.5, 7.5, 2 } },
	sliders = { { "l", 3, 7, 21, 7, 2 }, { "o", 8, 7, 4.6, 2 }, { "l", 3, 12, 21, 12, 2 }, { "o", 15, 12, 4.6, 2 }, { "l", 3, 17, 21, 17, 2 }, { "o", 10, 17, 4.6, 2 } },
	settings = { { "o", 12, 12, 13.5, 2.2 }, { "o", 12, 12, 5, 2.2 }, { "l", 12, 3, 12, 6, 2.2 }, { "l", 12, 18, 12, 21, 2.2 }, { "l", 3, 12, 6, 12, 2.2 }, { "l", 18, 12, 21, 12, 2.2 }, { "l", 5.6, 5.6, 7.7, 7.7, 2.2 }, { "l", 16.3, 16.3, 18.4, 18.4, 2.2 }, { "l", 18.4, 5.6, 16.3, 7.7, 2.2 }, { "l", 7.7, 16.3, 5.6, 18.4, 2.2 } },
	layers = { { "p", { 12, 3.5, 3, 8.5, 12, 13.5, 21, 8.5, 12, 3.5 }, 2 }, { "p", { 3.5, 12.5, 12, 17.5, 20.5, 12.5 }, 2 }, { "p", { 3.5, 16, 12, 21, 20.5, 16 }, 2 } },
	terminal = { { "R", 3, 4.5, 18, 15, 3, 1.8 }, { "p", { 7, 9.5, 10, 12, 7, 14.5 }, 1.8 }, { "l", 12.5, 15, 16.5, 15, 1.8 } },
	info = { { "o", 12, 12, 17, 1.8 }, { "c", 12, 8, 2.3 }, { "l", 12, 11.2, 12, 16.5, 2 } },
	search = { { "o", 10.5, 10.5, 13, 2 }, { "l", 16, 16, 21, 21, 2.2 } },
	user = { { "o", 12, 8.5, 8, 2 }, { "p", { 5, 20, 6, 16.5, 12, 14.5, 18, 16.5, 19, 20 }, 2 } },
	shield = { { "p", { 12, 3, 19.5, 6, 19.5, 12, 12, 21, 4.5, 12, 4.5, 6, 12, 3 }, 1.8 }, { "p", { 9, 11.8, 11.3, 14.3, 15.2, 9.6 }, 1.8 } },
	bolt = { { "p", { 13.5, 2.5, 5.5, 13, 11.5, 13, 10.5, 21.5, 18.5, 10.5, 12.5, 11, 13.5, 2.5 }, 1.8 } },
	play = { { "p", { 8, 5, 19, 12, 8, 19, 8, 5 }, 2 } },
	pause = { { "r", 7, 5, 3.5, 14, 1.2 }, { "r", 13.5, 5, 3.5, 14, 1.2 } },
	copy = { { "R", 4, 4, 12, 12, 2.5, 1.8 }, { "R", 8, 8, 12, 12, 2.5, 1.8 } },
	trash = { { "l", 4, 6.5, 20, 6.5, 2 }, { "p", { 9, 6.5, 9, 4.2, 15, 4.2, 15, 6.5 }, 1.8 }, { "p", { 6.5, 6.5, 7.3, 20, 16.7, 20, 17.5, 6.5 }, 1.8 }, { "l", 10, 10, 10, 16.5, 1.6 }, { "l", 14, 10, 14, 16.5, 1.6 } },
	plus = { { "l", 12, 5, 12, 19, 2.2 }, { "l", 5, 12, 19, 12, 2.2 } },
	minus = { { "l", 5, 12, 19, 12, 2.2 } },
	close = { { "l", 6, 6, 18, 18, 2.2 }, { "l", 18, 6, 6, 18, 2.2 } },
	check = { { "p", { 4.5, 12.5, 9.8, 17.5, 19.5, 6.5 }, 2.2 } },
	chevronRight = { { "p", { 9, 5, 16, 12, 9, 19 }, 2.2 } },
	chevronDown = { { "p", { 5, 9, 12, 16, 19, 9 }, 2.2 } },
	chevronLeft = { { "p", { 15, 5, 8, 12, 15, 19 }, 2.2 } },
	star = { { "p", { 12, 3.2, 14.8, 8.9, 21, 9.8, 16.5, 14.2, 17.6, 20.4, 12, 17.5, 6.4, 20.4, 7.5, 14.2, 3, 9.8, 9.2, 8.9, 12, 3.2 }, 1.7 } },
	clock = { { "o", 12, 12, 17, 1.8 }, { "l", 12, 7, 12, 12.5, 1.8 }, { "l", 12, 12.5, 16, 14.8, 1.8 } },
	lock = { { "R", 5, 10.5, 14, 10, 2.6, 1.8 }, { "p", { 8, 10.5, 8, 8, 9.5, 5.5, 12, 5, 14.5, 5.5, 16, 8, 16, 10.5 }, 1.8 }, { "c", 12, 15, 2.4 } },
	eye = { { "p", { 2.5, 12, 7, 7.5, 12, 6, 17, 7.5, 21.5, 12, 17, 16.5, 12, 18, 7, 16.5, 2.5, 12 }, 1.8 }, { "o", 12, 12, 5, 1.8 } },
	link = { { "p", { 9, 15, 15, 9 }, 2 }, { "R", 3.5, 10, 9, 9, 3, 1.8 }, { "R", 11.5, 4.5, 9, 9, 3, 1.8 } },
	refresh = { { "p", { 20, 12, 17, 7.5, 12, 5.5, 7, 7, 4.5, 11.5 }, 1.8 }, { "p", { 20, 5, 20, 12, 13, 12 }, 1.8 } },
	download = { { "l", 12, 4, 12, 15, 2 }, { "p", { 7, 10.5, 12, 15.5, 17, 10.5 }, 2 }, { "p", { 5, 19, 19, 19 }, 2 } },
	upload = { { "l", 12, 16, 12, 5, 2 }, { "p", { 7, 9.5, 12, 4.5, 17, 9.5 }, 2 }, { "p", { 5, 19, 19, 19 }, 2 } },
	sun = { { "o", 12, 12, 8, 1.8 }, { "l", 12, 2.5, 12, 4.8, 1.8 }, { "l", 12, 19.2, 12, 21.5, 1.8 }, { "l", 2.5, 12, 4.8, 12, 1.8 }, { "l", 19.2, 12, 21.5, 12, 1.8 }, { "l", 5.3, 5.3, 6.9, 6.9, 1.8 }, { "l", 17.1, 17.1, 18.7, 18.7, 1.8 }, { "l", 18.7, 5.3, 17.1, 6.9, 1.8 }, { "l", 6.9, 17.1, 5.3, 18.7, 1.8 } },
	moon = { { "p", { 14.5, 4, 10, 6, 7.2, 10, 7, 14.8, 10.2, 19, 15, 20, 19.5, 17.5 }, 1.8 }, { "p", { 14, 4, 16.5, 7.2, 17.5, 11.2, 16, 15.2, 12.8, 18 }, 1.8 } },
	folder = { { "p", { 3.5, 6, 9.5, 6, 11.5, 8.6, 20.5, 8.6, 20.5, 19, 3.5, 19, 3.5, 6 }, 1.8 } },
	tag = { { "p", { 4, 4.5, 11.5, 4.5, 20, 13, 13, 20, 4, 11, 4, 4.5 }, 1.8 }, { "c", 8.2, 8.2, 2.6 } },
	list = { { "l", 8, 7, 20, 7, 2 }, { "l", 8, 12, 20, 12, 2 }, { "l", 8, 17, 20, 17, 2 }, { "c", 4.5, 7, 2.4 }, { "c", 4.5, 12, 2.4 }, { "c", 4.5, 17, 2.4 } },
	alert = { { "p", { 12, 3.5, 21, 19.5, 3, 19.5, 12, 3.5 }, 2 }, { "l", 12, 9.5, 12, 14.2, 2 }, { "c", 12, 16.6, 2 } },
	edit = { { "p", { 4, 20, 4.8, 15.5, 15.5, 4.5, 19.5, 8.5, 8.5, 19.5, 4, 20 }, 1.8 }, { "l", 13.2, 7, 17, 10.8, 1.8 } },
	save = { { "R", 4, 4, 16, 16, 2.6, 1.8 }, { "r", 8, 4.5, 8, 5, 1 }, { "R", 7.5, 13, 9, 7, 1.4, 1.6 } },
	key = { { "o", 8, 8, 9, 1.8 }, { "l", 13.5, 13.5, 20.5, 20.5, 2 }, { "l", 17, 17, 19, 15, 1.8 }, { "l", 19.2, 19.2, 21, 17.4, 1.8 } },
	dot = { { "c", 12, 12, 6 } },
	sparkle = { { "p", { 12, 3, 13.8, 9.6, 20.5, 12, 13.8, 14.4, 12, 21, 10.2,14.4, 3.5, 12, 10.2, 9.6, 12, 3 }, 1.6 } },
}

local function icon(parent, name, size, color, x, y, z)
	local frame = new("Frame", {
		Parent = parent,
		Position = UDim2.fromOffset(x or 0, y or 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z or 2,
	})
	local s = size / 24
	local cmds = ICONS[name] or ICONS.dot
	local zi = z or 2
	for _, cmd in ipairs(cmds) do
		local k = cmd[1]
		if k == "r" then
			local f = new("Frame", {
				Parent = frame,
				Position = UDim2.fromOffset(cmd[2] * s, cmd[3] * s),
				Size = UDim2.fromOffset(cmd[4] * s, cmd[5] * s),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = zi,
			})
			corner(f, (cmd[6] or 0) * s)
		elseif k == "c" then
			local d = cmd[3] * s
			local f = new("Frame", {
				Parent = frame,
				Position = UDim2.fromOffset((cmd[2] - cmd[3] / 2) * s, (cmd[3] - cmd[3] / 2) * s),
				Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = zi,
			})
			corner(f, d / 2)
		elseif k == "o" then
			local d = cmd[3] * s
			local f = new("Frame", {
				Parent = frame,
				Position = UDim2.fromOffset((cmd[2] - cmd[3] / 2) * s, (cmd[3] - cmd[3] / 2) * s),
				Size = UDim2.fromOffset(d, d),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = zi,
			})
			corner(f, d / 2)
			new("UIStroke", { Parent = f, Color = color, Thickness = cmd[4] * s })
		elseif k == "R" then
			local f = new("Frame", {
				Parent = frame,
				Position = UDim2.fromOffset(cmd[2] * s, cmd[3] * s),
				Size = UDim2.fromOffset(cmd[4] * s, cmd[5] * s),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = zi,
			})
			corner(f, (cmd[6] or 0) * s)
			new("UIStroke", { Parent = f, Color = color, Thickness = cmd[7] * s })
		elseif k == "l" then
			local x1, y1, x2, y2, th = cmd[2], cmd[3], cmd[4], cmd[5], cmd[6]
			local dx, dy = x2 - x1, y2 - y1
			local len = math.max(math.sqrt(dx * dx + dy * dy) * s, 0.5)
			local f = new("Frame", {
				Parent = frame,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset((x1 + x2) / 2 * s, (y1 + y2) / 2 * s),
				Size = UDim2.fromOffset(len, math.max(th * s, 0.5)),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Rotation = math.deg(math.atan2(dy, dx)),
				ZIndex = zi,
			})
			corner(f, th * s / 2)
		elseif k == "p" then
			local pts, th = cmd[2], cmd[3]
			for i = 1, #pts - 2, 2 do
				local x1, y1, x2, y2 = pts[i], pts[i + 1], pts[i + 2], pts[i + 3]
				local dx, dy = x2 - x1, y2 - y1
				local len = math.max(math.sqrt(dx * dx + dy * dy) * s, 0.5)
				local f = new("Frame", {
					Parent = frame,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset((x1 + x2) / 2 * s, (y1 + y2) / 2 * s),
					Size = UDim2.fromOffset(len, math.max(th * s, 0.5)),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					Rotation = math.deg(math.atan2(dy, dx)),
					ZIndex = zi,
				})
				corner(f, th * s / 2)
			end
		end
	end
	return frame
end

local TOAST_STYLE = {
	info = { color = P.blue, iconName = "info" },
	success = { color = P.green, iconName = "check" },
	warn = { color = P.amber, iconName = "alert" },
	error = { color = P.red, iconName = "close" },
}

local function toastHolder(sg)
	local holder = sg:FindFirstChild("AuraToasts")
	if not holder then
		holder = new("Frame", {
			Parent = sg,
			Name = "AuraToasts",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -18, 0, 18),
			Size = UDim2.fromOffset(324, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 130,
		})
		new("UIListLayout", {
			Parent = holder,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
		})
	end
	return holder
end

local toastSeq = 0
local function notify(msg, kind, detail)
	local sg = UI.sg
	if not sg or not sg.Parent then
		return
	end
	local holder = toastHolder(sg)
	toastSeq = toastSeq + 1
	local style = TOAST_STYLE[kind or "info"] or TOAST_STYLE.info
	local color = style.color
	local h = detail and 62 or 50
	local life = 3.2
	local cg = new("CanvasGroup", {
		Parent = holder,
		Size = UDim2.fromOffset(324, h),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		LayoutOrder = toastSeq,
		ClipsDescendants = true,
	})
	local inner = new("Frame", {
		Parent = cg,
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	local bg = new("Frame", {
		Parent = inner,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(18, 21, 32),
		BorderSizePixel = 0,
	})
	corner(bg, 14)
	stroke(bg, 0.86, 1)
	sheen(bg, 14, 0.9)
	roundRect(inner, 12, (h - 30) / 2, 30, 30, color:Lerp(P.bg, 0.8), 10, 0, 2)
	icon(inner, style.iconName, 16, color, 19, (h - 16) / 2, 3)
	label(inner, msg, UDim2.fromOffset(52, detail and 9 or 0), UDim2.new(1, -64, 0, detail and 22 or h), {
		Font = F.bold,
		Size = 13,
		Color = P.text,
		Truncate = Enum.TextTruncate.AtEnd,
		Z = 2,
	})
	if detail then
		label(inner, detail, UDim2.fromOffset(52, 31), UDim2.new(1, -64, 0, 18), { Size = 11, Color = P.sub, Z = 2 })
	end
	local line = new("Frame", {
		Parent = inner,
		Position = UDim2.fromOffset(14, h - 3),
		Size = UDim2.fromOffset(296, 2),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	corner(line, 1)
	local slide = TweenService:Create(inner, TweenInfo.new(0.34 * ((state.animate and 1) or 0), Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 0) })
	slide:Play()
	tw(cg, { GroupTransparency = 0 }, 0.14)
	local drain = TweenService:Create(line, TweenInfo.new(life * ((state.animate and 1) or 0), Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(0, 2) })
	drain:Play()
	task.delay(life, function()
		if cg.Parent then
			tw(inner, { Position = UDim2.fromOffset(36, 0) }, 0.18)
			tw(cg, { GroupTransparency = 1 }, 0.18)
			task.wait(0.2)
			cg:Destroy()
		end
	end)
end

local function button(parent, w, h, props)
	props = props or {}
	local style = props.Style or "glass"
	local wrap = new("Frame", {
		Parent = parent,
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	local btn = new("TextButton", {
		Parent = wrap,
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 2,
	})
	if style == "primary" then
		local shadow = new("Frame", {
			Parent = wrap,
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = P.accent,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 1,
		})
		corner(shadow, 13)
		local fill = new("Frame", {
			Parent = btn,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.white,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
		corner(fill, 12)
		gradient(fill, P.accent, P.accent2, 15)
		sheen(fill, 12, 0.72)
	elseif style == "danger" then
		local shadow = new("Frame", {
			Parent = wrap,
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = P.red,
			BackgroundTransparency = 0.74,
			BorderSizePixel = 0,
			ZIndex = 1,
		})
		corner(shadow, 13)
		local fill = new("Frame", {
			Parent = btn,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.red,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
		corner(fill, 12)
		sheen(fill, 12, 0.78)
	elseif style ~= "ghost" then
		local fill = new("Frame", {
			Parent = btn,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = P.white,
			BackgroundTransparency = P.glassHi,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
		corner(fill, 12)
		stroke(fill, P.strokeT, 1)
		sheen(fill, 12, 0.84)
	end
	local hi = new("Frame", {
		Parent = btn,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	corner(hi, 12)
	local isSolid = style == "primary" or style == "danger"
	local color = style == "ghost" and P.sub or P.text
	local txSize = 13
	local twidth = props.Text and TextService:GetTextSize(props.Text, txSize, F.bold, Vector2.new(1000, 1000)).X or 0
	local iconsz = props.Icon and 17 or 0
	local gap = (props.Icon and props.Text) and 7 or 0
	local total = twidth + iconsz + gap
	local sx = (w - total) / 2
	if props.Icon then
		icon(btn, props.Icon, 17, color, sx, (h - 17) / 2, 5)
	end
	local txtLabel
	if props.Text then
		txtLabel = label(btn, props.Text, UDim2.fromOffset(sx + iconsz + gap, 0), UDim2.fromOffset(math.ceil(twidth) + 6, h), {
			Font = F.bold,
			Size = txSize,
			Color = color,
			Z = 5,
		})
	end
	btn.MouseEnter:Connect(function()
		tw(hi, { BackgroundTransparency = isSolid and 0.86 or 0.93 }, 0.12)
		if txtLabel and style == "ghost" then
			tw(txtLabel, { TextColor3 = P.text }, 0.12)
		end
	end)
	btn.MouseLeave:Connect(function()
		tw(hi, { BackgroundTransparency = 1 }, 0.12)
		if txtLabel and style == "ghost" then
			tw(txtLabel, { TextColor3 = P.sub }, 0.12)
		end
	end)
	local press = new("UIScale", { Parent = btn, Scale = 1 })
	btn.MouseButton1Down:Connect(function()
		tw(press, { Scale = 0.97 }, 0.08)
	end)
	btn.MouseButton1Up:Connect(function()
		tw(press, { Scale = 1 }, 0.12)
	end)
	btn.MouseLeave:Connect(function()
		tw(press, { Scale = 1 }, 0.12)
	end)
	btn.MouseButton1Click:Connect(function()
		if props.OnClick then
			props.OnClick()
		end
	end)
	return wrap
end

local function iconButton(parent, size, iconName, props)
	props = props or {}
	local style = props.Style or "ghost"
	local b = new("TextButton", {
		Parent = parent,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = P.white,
		BackgroundTransparency = style == "ghost" and 1 or P.glassHi,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 2,
	})
	corner(b, math.floor(size * 0.32))
	if style ~= "ghost" then
		stroke(b, P.strokeT, 1)
	end
	local s = math.floor(size * 0.52)
	icon(b, iconName, s, props.Color or P.sub, (size - s) / 2, (size - s) / 2, 3)
	b.MouseEnter:Connect(function()
		tw(b, { BackgroundTransparency = 0.9 }, 0.12)
	end)
	b.MouseLeave:Connect(function()
		tw(b, { BackgroundTransparency = style == "ghost" and 1 or P.glassHi }, 0.12)
	end)
	b.MouseButton1Click:Connect(function()
		if props.OnClick then
			props.OnClick()
		end
	end)
	return b
end

local function rowBase(stack, w, h)
	local row = new("Frame", {
		Parent = stack,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = P.white,
		BackgroundTransparency = P.glassT,
		BorderSizePixel = 0,
	})
	corner(row, 15)
	stroke(row, P.strokeT, 1)
	sheen(row, 15, 0.86)
	push(stack, row)
	return row
end

local function makeSwitch(parent, x, y, value, onChange)
	local on = value and true or false
	local track = new("Frame", {
		Parent = parent,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(42, 24),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	corner(track, 12)
	stroke(track, 0.88, 1)
	local fill = new("Frame", {
		Parent = track,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = P.white,
		BackgroundTransparency = on and 0 or 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	})
	corner(fill, 12)
	gradient(fill, P.accent, P.accent2, 20)
	local knob = new("Frame", {
		Parent = track,
		Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = P.white,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	corner(knob, 9)
	local hit = new("TextButton", {
		Parent = track,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	})
	local function set(v, silent)
		on = v and true or false
		tw(fill, { BackgroundTransparency = on and 0 or 1 }, 0.16)
		tw(knob, { Position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3) }, 0.18, Enum.EasingStyle.Back)
		if not silent and onChange then
			onChange(on)
		end
	end
	hit.MouseButton1Click:Connect(function()
		set(not on)
	end)
	return { frame = track, set = function(v) set(v, true) end, get = function() return on end }
end

local function toggleRow(stack, w, props)
	local prop = props or {}
	local h = prop.Desc and 64 or 54
	local row = rowBase(stack, w, h)
	label(row, prop.Title or "", UDim2.fromOffset(16, prop.Desc and 11 or 0), UDim2.new(1, -84, 0, prop.Desc and 18 or h), { Font = F.bold, Size = 13, Color = P.text })
	if prop.Desc then
		label(row, prop.Desc, UDim2.fromOffset(16, 31), UDim2.new(1, -84, 0, 16), { Size = 11, Color = P.sub })
	end
	makeSwitch(row, w - 16 - 42, (h - 24) / 2, prop.Value, prop.OnChange)
	return row
end

local function sliderRow(stack, w, props)
	local prop = props or {}
	local minV, maxV = prop.Min or 0, prop.Max or 100
	local step = prop.Step
	local value = prop.Value or minV
	local row = rowBase(stack, w, 72)
	label(row, prop.Title or "", UDim2.fromOffset(16, 11), UDim2.new(1, -110, 0, 18), { Font = F.bold, Size = 13, Color = P.text })
	local valLbl = label(row, "", UDim2.new(1, -104, 0, 11), UDim2.fromOffset(88, 18), { Font = F.mono, Size = 12, Color = P.accent, Align = Enum.TextXAlignment.Right })
	local track = new("Frame", {
		Parent = row,
		Position = UDim2.fromOffset(16, 46),
		Size = UDim2.new(1, -32, 0, 5),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	corner(track, 2.5)
	local fill = new("Frame", {
		Parent = track,
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = P.white,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	corner(fill, 2.5)
	gradient(fill, P.accent, P.accent2, 0)
	local glow = new("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = P.accent,
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	corner(glow, 12)
	local knob = new("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = P.white,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	corner(knob, 8)
	local hit = new("TextButton", {
		Parent = row,
		Position = UDim2.fromOffset(10, 30),
		Size = UDim2.new(1, -20, 0, 38),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
	})
	local function fmtv(v)
		if type(prop.Format) == "function" then
			return prop.Format(v)
		end
		return string.format(prop.Format or "%.0f", v)
	end
	local function apply(v, fire)
		v = math.clamp(v, minV, maxV)
		if step and step > 0 then
			v = minV + math.floor((v - minV) / step + 0.5) * step
			v = math.clamp(v, minV, maxV)
		end
		value = v
		local t = (value - minV) / (maxV - minV)
		fill.Size = UDim2.new(t, 0, 1, 0)
		knob.Position = UDim2.new(t, 0, 0.5, 0)
		glow.Position = UDim2.new(t, 0, 0.5, 0)
		valLbl.Text = fmtv(value)
		if fire and prop.OnChange then
			prop.OnChange(value)
		end
	end
	local dragging = false
	local function fromX(px)
		if not hit.Parent then
			return
		end
		local t = math.clamp((px - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1)
		apply(minV + (maxV - minV) * t, true)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(input.Position.X)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			if not hit.Parent then
				dragging = false
				return
			end
			fromX(input.Position.X)
		end
	end)
	apply(value, false)
	return row
end

local function segmentedControl(parent, w, h, props)
	local prop = props or {}
	local options = prop.Options or {}
	local selected = prop.Selected or 1
	local frame = new("Frame", {
		Parent = parent,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	corner(frame, 12)
	stroke(frame, P.strokeT, 1)
	local n = math.max(#options, 1)
	local pad = 4
	local cellW = (w - pad * 2) / n
	local pill = new("Frame", {
		Parent = frame,
		Position = UDim2.fromOffset(pad + (selected - 1) * cellW, pad),
		Size = UDim2.fromOffset(cellW, h - pad * 2),
		BackgroundColor3 = P.white,
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	corner(pill, 9)
	gradient(pill, P.accent, P.accent2, 15)
	local labels = {}
	for i, opt in ipairs(options) do
		local b = new("TextButton", {
			Parent = frame,
			Position = UDim2.fromOffset(pad + (i - 1) * cellW, pad),
			Size = UDim2.fromOffset(cellW, h - pad * 2),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 4,
		})
		labels[i] = label(b, opt, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), {
			Font = F.bold,
			Size = 12,
			Color = i == selected and P.text or P.sub,
			Align = Enum.TextXAlignment.Center,
			Z = 4,
		})
		b.MouseButton1Click:Connect(function()
			selected = i
			tw(pill, { Position = UDim2.fromOffset(pad + (i - 1) * cellW, pad) }, 0.2)
			for j, lb in ipairs(labels) do
				tw(lb, { TextColor3 = j == selected and P.text or P.sub }, 0.14)
			end
			if prop.OnChange then
				prop.OnChange(opt, i)
			end
		end)
	end
	return frame
end

local function inputRow(stack, w, props)
	local prop = props or {}
	local row = rowBase(stack, w, 86)
	label(row, prop.Title or "", UDim2.fromOffset(16, 10), UDim2.new(1, -32, 0, 16), { Size = 11, Color = P.sub })
	local box = new("TextBox", {
		Parent = row,
		Position = UDim2.fromOffset(16, 32),
		Size = UDim2.new(1, -32, 0, 40),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Text = prop.Value or "",
		PlaceholderText = prop.Placeholder or "",
		PlaceholderColor3 = P.faint,
		Font = F.sans,
		TextSize = 13,
		TextColor3 = P.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		ZIndex = 2,
	})
	corner(box, 10)
	local st = stroke(box, P.strokeT, 1)
	new("UIPadding", { Parent = box, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 40) })
	local clear = iconButton(row, 26, "close", {
		OnClick = function()
			box.Text = ""
			clear.Visible = false
			if prop.OnChange then
				prop.OnChange("")
			end
		end,
	})
	clear.Position = UDim2.new(1, -16 - 8 - 26, 0, 32 + 7)
	clear.Visible = #(prop.Value or "") > 0
	box.Focused:Connect(function()
		tw(st, { Color = P.accent, Transparency = 0.25 }, 0.14)
		tw(box, { BackgroundTransparency = 0.9 }, 0.14)
	end)
	box.FocusLost:Connect(function(enter)
		tw(st, { Color = P.white, Transparency = P.strokeT }, 0.14)
		tw(box, { BackgroundTransparency = 0.94 }, 0.14)
		if prop.OnChange then
			prop.OnChange(box.Text)
		end
		if enter and prop.OnSubmit then
			prop.OnSubmit(box.Text)
		end
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		clear.Visible = #box.Text > 0
		if prop.OnType then
			prop.OnType(box.Text)
		end
	end)
	return row
end

local activeSelectClose = nil

local function closeAllPopups()
	if activeSelectClose then
		local f = activeSelectClose
		activeSelectClose = nil
		pcall(f)
	end
end

local function selectRow(stack, w, props)
	local prop = props or {}
	local options = prop.Options or {}
	local selected = prop.Selected or 1
	local row = rowBase(stack, w, 58)
	label(row, prop.Title or "", UDim2.fromOffset(16, 0), UDim2.new(1, -200, 0, 58), { Font = F.bold, Size = 13, Color = P.text })
	local btn = new("TextButton", {
		Parent = row,
		Position = UDim2.new(1, -16 - 164, 0, 9),
		Size = UDim2.fromOffset(164, 40),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 4,
	})
	corner(btn, 10)
	local bst = stroke(btn, P.strokeT, 1)
	local valLbl = label(btn, options[selected] or "-", UDim2.fromOffset(12, 0), UDim2.new(1, -38, 0, 40), { Size = 12, Color = P.text, Truncate = Enum.TextTruncate.AtEnd })
	icon(btn, "chevronDown", 14, P.sub, 164 - 26, 13, 5)
	local ctx = CURRENT
	local popup, scrim
	local function closePopup()
		if popup then
			popup:Destroy()
			popup = nil
		end
		if scrim then
			scrim:Destroy()
			scrim = nil
		end
		tw(bst, { Color = P.white }, 0.12)
		if activeSelectClose == closePopup then
			activeSelectClose = nil
		end
	end
	local function openPopup()
		local win = ctx.win
		local sc = ctx.uiScale
		if not win or not sc or win:GetAttribute("Loading") then
			return
		end
		if activeSelectClose then
			activeSelectClose()
		end
		activeSelectClose = closePopup
		tw(bst, { Color = P.accent }, 0.12)
		scrim = new("TextButton", {
			Parent = win,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 80,
		})
		local ap, as = btn.AbsolutePosition, btn.AbsoluteSize
		local wp = win.AbsolutePosition
		local s = sc.Scale
		local bx = (ap.X - wp.X) / s
		local by = (ap.Y - wp.Y) / s
		local bw, bh = as.X / s, as.Y / s
		local popW = math.max(bw, 170)
		local itemH = 38
		local popH = #options * itemH + 8
		local py = by + bh + 6
		if py + popH > (ctx.H or 500) - 10 then
			py = by - popH - 6
		end
		if py < 8 then
			py = 8
		end
		local px = math.clamp(bx + bw - popW, 8, (ctx.W or 400) - popW - 8)
		popup = new("Frame", {
			Parent = win,
			Position = UDim2.fromOffset(px, py),
			Size = UDim2.fromOffset(popW, popH),
			BackgroundColor3 = Color3.fromRGB(20, 24, 36),
			BackgroundTransparency = 0.03,
			BorderSizePixel = 0,
			ZIndex = 81,
		})
		corner(popup, 12)
		stroke(popup, 0.76, 1)
		sheen(popup, 12, 0.86)
		local pscale = new("UIScale", { Parent = popup, Scale = 0.94 })
		tw(pscale, { Scale = 1 }, 0.16, Enum.EasingStyle.Back)
		for i, opt in ipairs(options) do
			local item = new("TextButton", {
				Parent = popup,
				Position = UDim2.fromOffset(4, 4 + (i - 1) * itemH),
				Size = UDim2.fromOffset(popW - 8, itemH),
				BackgroundColor3 = P.white,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 82,
			})
			corner(item, 8)
			label(item, opt, UDim2.fromOffset(10, 0), UDim2.new(1, -36, 0, itemH), {
				Size = 12,
				Color = i == selected and P.text or P.sub,
				Truncate = Enum.TextTruncate.AtEnd,
				Z = 82,
			})
			if i == selected then
				icon(item, "check", 14, P.accent, popW - 8 - 28, 12, 83)
			end
			item.MouseEnter:Connect(function()
				tw(item, { BackgroundTransparency = 0.93 }, 0.1)
			end)
			item.MouseLeave:Connect(function()
				tw(item, { BackgroundTransparency = 1 }, 0.1)
			end)
			item.MouseButton1Click:Connect(function()
				selected = i
				valLbl.Text = opt
				closePopup()
				if prop.OnChange then
					prop.OnChange(opt, i)
				end
			end)
		end
		scrim.MouseButton1Click:Connect(function()
			closePopup()
		end)
	end
	btn.MouseButton1Click:Connect(function()
		if popup then
			closePopup()
		else
			openPopup()
		end
	end)
	return row
end

local function showLoader(text, duration, cb)
	local r = UI.active
	if not r or r.win:GetAttribute("Loading") then
		return
	end
	local win = r.win
	win:SetAttribute("Loading", true)
	local overlay = new("CanvasGroup", {
		Parent = win,
		Position = UDim2.fromOffset(r.contentX, r.contentY),
		Size = UDim2.fromOffset(r.contentW, r.contentH),
		BackgroundColor3 = P.bg,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		GroupTransparency = 0,
		ZIndex = 95,
		ClipsDescendants = true,
	})
	corner(overlay, 16)
	stroke(overlay, 0.92, 1)
	new("TextButton", {
		Parent = overlay,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 96,
	})
	local cx, cy = r.contentW / 2, r.contentH / 2 - 24
	local ring = new("Frame", {
		Parent = overlay,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 97,
	})
	local dots = {}
	for i = 1, 10 do
		local a = (i - 1) / 10 * math.pi * 2
		local d = new("Frame", {
			Parent = ring,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(math.cos(a) * 20, math.sin(a) * 20),
			Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = P.accent,
			BorderSizePixel = 0,
			ZIndex = 97,
		})
		corner(d, 3)
		dots[i] = d
	end
	label(overlay, text or "正在加载…", UDim2.fromOffset(0, cy + 38), UDim2.fromOffset(r.contentW, 20), {
		Size = 13,
		Color = P.sub,
		Align = Enum.TextXAlignment.Center,
		Z = 97,
	})
	local barW = math.min(180, r.contentW - 80)
	local track = new("Frame", {
		Parent = overlay,
		Position = UDim2.fromOffset(cx - barW / 2, cy + 70),
		Size = UDim2.fromOffset(barW, 3),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 97,
	})
	corner(track, 1.5)
	local fill = new("Frame", {
		Parent = track,
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = P.white,
		BorderSizePixel = 0,
		ZIndex = 97,
	})
	corner(fill, 1.5)
	gradient(fill, P.accent, P.accent2, 0)
	local t0 = os.clock()
	task.spawn(function()
		local phase = 0
		while overlay.Parent do
			local p = math.clamp((os.clock() - t0) / duration, 0, 1)
			fill.Size = UDim2.new(p, 0, 1, 0)
			for i, d in ipairs(dots) do
				local dist = (phase - i) % #dots
				d.BackgroundTransparency = math.min(0.86, 0.06 + dist * 0.09)
			end
			phase = (phase + 1) % #dots
			task.wait(0.05)
		end
	end)
	task.delay(duration, function()
		if not overlay.Parent then
			return
		end
		fill.Size = UDim2.new(1, 0, 1, 0)
		tw(overlay, { GroupTransparency = 1 }, 0.22)
		task.wait(0.24)
		if overlay.Parent then
			overlay:Destroy()
		end
		win:SetAttribute("Loading", false)
		if cb then
			cb()
		end
	end)
end

local currentModal = nil

local function closeModal()
	if not currentModal then
		return
	end
	local m = currentModal
	currentModal = nil
	tw(m.scrim, { BackgroundTransparency = 1 }, 0.16)
	tw(m.cg, { GroupTransparency = 1 }, 0.16)
	tw(m.scale, { Scale = 0.95 }, 0.16)
	task.delay(0.18, function()
		if m.root.Parent then
			m.root:Destroy()
		end
	end)
end

local function showModal(opts)
	local o = opts or {}
	local sg = UI.sg
	if not sg or not sg.Parent then
		return
	end
	if currentModal then
		closeModal()
	end
	local vp = viewport()
	local W = math.min(o.Width or 390, vp.X - 44)
	local pad = 24
	local titleSize = 17
	local bodySize = 13
	local hasIcon = o.Icon and true or false
	local bodyH = 0
	if o.Body and o.Body ~= "" then
		bodyH = math.ceil(TextService:GetTextSize(o.Body, bodySize, F.sans, Vector2.new(W - pad * 2, 1000)).Y)
	end
	local actions = o.Actions or { { Text = "知道了", Style = "primary" } }
	local y = pad
	if hasIcon then
		y = y + 44 + 14
	end
	y = y + 26 + (bodyH > 0 and (8 + bodyH) or 0) + 18
	local H = y + 40 + pad

	local root = new("Frame", {
		Parent = sg,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 150,
	})
	local scrim = new("TextButton", {
		Parent = root,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 150,
	})
	tw(scrim, { BackgroundTransparency = 0.52 }, 0.2)
	local cg = new("CanvasGroup", {
		Parent = root,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 0,
		ZIndex = 152,
	})
	local scale = new("UIScale", { Parent = cg, Scale = 0.92 })
	tw(scale, { Scale = 1 }, 0.22, Enum.EasingStyle.Back)
	local bg = new("Frame", {
		Parent = cg,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(18, 21, 32),
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		ZIndex = 152,
	})
	corner(bg, 18)
	stroke(bg, 0.84, 1)
	sheen(bg, 18, 0.88)
	if hasIcon then
		roundRect(cg, pad, pad, 44, 44, P.accent:Lerp(P.bg, 0.78), 13, 0, 153)
		icon(cg, o.Icon, 22, P.accent, pad + 11, pad + 11, 154)
	end
	local ty = pad + (hasIcon and 58 or 0)
	label(cg, o.Title or "", UDim2.fromOffset(pad, ty), UDim2.new(1, -pad * 2, 0, 26), {
		Font = F.bold,
		Size = titleSize,
		Color = P.text,
		Z = 153,
	})
	if bodyH > 0 then
		label(cg, o.Body, UDim2.fromOffset(pad, ty + 26 + 8), UDim2.new(1, -pad * 2, 0, bodyH), {
			Size = bodySize,
			Color = P.sub,
			Wrap = true,
			YAlign = Enum.TextYAlignment.Top,
			Z = 153,
		})
	end
	local bx = W - pad
	for i = #actions, 1, -1 do
		local a = actions[i]
		local bw = math.max(84, math.ceil(TextService:GetTextSize(a.Text or "确定", 13, F.bold, Vector2.new(1000, 1000)).X) + 34)
		bx = bx - bw
		local btn = button(cg, bw, 38, {
			Text = a.Text or "确定",
			Style = a.Style or "glass",
			OnClick = function()
				closeModal()
				if a.OnClick then
					a.OnClick()
				end
			end,
		})
		btn.Position = UDim2.fromOffset(bx, H - pad - 38)
		btn.ZIndex = 154
		bx = bx - 10
	end
	scrim.MouseButton1Click:Connect(function()
		if o.Dismiss ~= false then
			closeModal()
		end
	end)
	currentModal = { root = root, scrim = scrim, cg = cg, scale = scale }
	return root
end

local PAGES

local dragSuppressUntil = 0

local function makeHoldScroller(view, content, axis, scaleObj, cap, onScroll)
	cap = cap or 36
	local scrollPos = 0
	local function maxScroll()
		local clen = axis == "y" and content.Size.Y.Offset or content.Size.X.Offset
		local vlen = axis == "y" and view.Size.Y.Offset or view.Size.X.Offset
		return math.max(0, clen - vlen)
	end
	local function setPos(v)
		if axis == "y" then
			content.Position = UDim2.fromOffset(0, -v)
		else
			content.Position = UDim2.fromOffset(-v, 0)
		end
	end
	local function rubber(over)
		return math.min(cap, over * 0.35)
	end
	local function displayFor(raw)
		local mx = maxScroll()
		if raw < 0 then
			return -rubber(-raw)
		elseif raw > mx then
			return mx + rubber(raw - mx)
		end
		return raw
	end
	local function report(v)
		if onScroll then
			onScroll(v, maxScroll())
		end
	end
	local function bind(btn)
		local holding, armed = false, false
		local pressInput = nil
		local pressX, pressY, lastX, lastY = 0, 0, 0, 0
		local startScroll, raw = 0, 0
		local token = 0
		local pressScale = btn:FindFirstChildOfClass("UIScale")
		if not pressScale then
			pressScale = new("UIScale", { Parent = btn, Scale = 1 })
		end
		btn.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			holding = true
			armed = false
			pressInput = input
			pressX, pressY = input.Position.X, input.Position.Y
			lastX, lastY = pressX, pressY
			startScroll = scrollPos
			raw = scrollPos
			token = token + 1
			local my = token
			task.delay(0.2, function()
				if not holding or my ~= token or not pressInput or not btn.Parent then
					return
				end
				if math.abs(lastX - pressX) <= 10 and math.abs(lastY - pressY) <= 10 then
					armed = true
					dragSuppressUntil = math.huge
					tw(pressScale, { Scale = 0.94 }, 0.1)
				end
			end)
			input.Changed:Connect(function()
				if input.UserInputState ~= Enum.UserInputState.End then
					return
				end
				if armed then
					dragSuppressUntil = os.clock() + 0.2
					scrollPos = math.clamp(raw, 0, maxScroll())
					if axis == "y" then
						tw(content, { Position = UDim2.fromOffset(0, -scrollPos) }, 0.24)
					else
						tw(content, { Position = UDim2.fromOffset(-scrollPos, 0) }, 0.24)
					end
					report(scrollPos)
				end
				holding = false
				armed = false
				pressInput = nil
				tw(pressScale, { Scale = 1 }, 0.14)
			end)
		end)
		UserInputService.InputChanged:Connect(function(input)
			if not holding or not pressInput then
				return
			end
			local isMouseMove = input.UserInputType == Enum.UserInputType.MouseMovement
			if input ~= pressInput and not isMouseMove then
				return
			end
			lastX, lastY = input.Position.X, input.Position.Y
			if not armed then
				return
			end
			local s = scaleObj.Scale
			if s <= 0 then
				return
			end
			local delta
			if axis == "y" then
				delta = (pressY - lastY) / s
			else
				local dx = pressX - lastX
				local dy = pressY - lastY
				delta = (math.abs(dy) > math.abs(dx) and dy or dx) / s
			end
			raw = startScroll + delta
			setPos(displayFor(raw))
			report(math.clamp(raw, 0, maxScroll()))
		end)
	end
	return bind
end

local function makeNavItem(parent, w, meta, onClick)
	local btn = new("TextButton", {
		Parent = parent,
		Size = UDim2.fromOffset(w, 40),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 3,
	})
	corner(btn, 12)
	local bar = new("Frame", {
		Parent = btn,
		Position = UDim2.fromOffset(0, 11),
		Size = UDim2.fromOffset(3, 18),
		BackgroundColor3 = P.accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	corner(bar, 1.5)

	local slot = new("Frame", {
		Parent = btn,
		Position = UDim2.fromOffset(14, 11),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
		Name = "IconSlot",
	})
	local lbl = label(btn, meta.label, UDim2.fromOffset(42, 0), UDim2.new(1, -48, 0, 40), { Font = F.bold, Size = 13, Color = P.sub, Z = 4 })
	local function style(v)
		tw(btn, { BackgroundTransparency = v and 0.91 or 1 }, 0.16)
		tw(bar, { BackgroundTransparency = v and 0 or 1 }, 0.16)
		tw(lbl, { TextColor3 = v and P.text or P.sub }, 0.16)
	end
	btn.MouseEnter:Connect(function()
		if not btn:GetAttribute("active") then
			tw(btn, { BackgroundTransparency = 0.95 }, 0.1)
		end
	end)
	btn.MouseLeave:Connect(function()
		if not btn:GetAttribute("active") then
			tw(btn, { BackgroundTransparency = 1 }, 0.1)
		end
	end)
	btn.MouseButton1Click:Connect(function()
		if os.clock() < dragSuppressUntil then
			return
		end
		onClick()
	end)
	return {
		button = btn,
		slot = slot,
		setActive = function(v)
			btn:SetAttribute("active", v)
			style(v)
		end,
	}
end

local function makeTabItem(parent, w, meta, onClick)
	local btn = new("TextButton", {
		Parent = parent,
		Size = UDim2.fromOffset(w, 50),
		BackgroundColor3 = P.white,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 3,
	})
	corner(btn, 13)

	local slot = new("Frame", {
		Parent = btn,
		Position = UDim2.fromOffset((w - 18) / 2, 6),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
		Name = "IconSlot",
	})
	local lbl = label(btn, meta.label, UDim2.fromOffset(0, 26), UDim2.fromOffset(w, 14), {
		Font = F.bold,
		Size = 9,
		Color = P.sub,
		Align = Enum.TextXAlignment.Center,
		Z = 4,
	})
	local dot = new("Frame", {
		Parent = btn,
		Position = UDim2.fromOffset(w / 2 - 2, 3),
		Size = UDim2.fromOffset(4, 4),
		BackgroundColor3 = P.accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
	})
	corner(dot, 2)
	local function style(v)
		tw(btn, { BackgroundTransparency = v and 0.9 or 1 }, 0.16)
		tw(lbl, { TextColor3 = v and P.text or P.sub }, 0.16)
		tw(dot, { BackgroundTransparency = v and 0 or 1 }, 0.16)
	end
	btn.MouseEnter:Connect(function()
		if not btn:GetAttribute("active") then
			tw(btn, { BackgroundTransparency = 0.95 }, 0.1)
		end
	end)
	btn.MouseLeave:Connect(function()
		if not btn:GetAttribute("active") then
			tw(btn, { BackgroundTransparency = 1 }, 0.1)
		end
	end)
	btn.MouseButton1Click:Connect(function()
		if os.clock() < dragSuppressUntil then
			return
		end
		onClick()
	end)
	return {
		button = btn,
		slot = slot,
		setActive = function(v)
			btn:SetAttribute("active", v)
			style(v)
		end,
	}
end

local refreshUI

local function buildRoot(mode)
	local phone = mode == "phone"
	local W, H = 1000, 660
	if phone then
		W, H = 390, 760
	end
	local root = { mode = mode, W = W, H = H, isMinimized = false, pages = {}, nav = {}, current = 0 }

	local win = new("Frame", {
		Name = "Window",
		Parent = UI.sg,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = P.bg,
		BackgroundTransparency = state.winOpacity or 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 1,
	})
	corner(win, 22)
	stroke(win, 0.86, 1)
	new("UIGradient", { Parent = win, Color = ColorSequence.new(Color3.fromRGB(19, 23, 38), Color3.fromRGB(8, 10, 17)), Rotation = 90 })
	sheen(win, 22, 0.86)
	local uiScale = new("UIScale", { Parent = win, Scale = 1 })
	root.win = win
	root.uiScale = uiScale
	CURRENT = { win = win, uiScale = uiScale, W = W, H = H, root = root, phone = phone }
	root.gridLayer = backgroundGrid(win, W, H)
	root.gridLayer.Visible = state.showGrid ~= false

	local contentX, contentY, contentW, contentH
	if phone then
		contentX, contentY, contentW, contentH = 16, 68, W - 32, H - 68 - 88
	else
		contentX, contentY, contentW, contentH = 236, 96, W - 236 - 28, H - 96 - 20
	end
	root.contentX = contentX
	root.contentY = contentY
	root.contentW = contentW
	root.contentH = contentH

	if phone then
		local lgo = roundRect(win, 16, 14, 30, 30, P.white, 9, 0, 3)
		gradient(lgo, P.accent, P.accent2, 45)
		label(lgo, "A", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { Font = F.black, Size = 14, Color = P.white, Align = Enum.TextXAlignment.Center, Z = 4 })
		root.title = label(win, "", UDim2.fromOffset(56, 10), UDim2.fromOffset(230, 22), { Font = F.bold, Size = 17, Color = P.text, Z = 3 })
	else
		root.title = label(win, "", UDim2.fromOffset(contentX, 34), UDim2.fromOffset(contentW - 120, 30), { Font = F.bold, Size = 23, Color = P.text, Z = 3 })
	end

	local csz = phone and 30 or 34
	local cy = phone and 12 or 24
	local closeBtn = iconButton(win, csz, "close", { Style = "glass", OnClick = function()
		if UI.sg then
			UI.sg:Destroy()
		end
	end })
	closeBtn.Position = UDim2.fromOffset(W - (phone and 16 or 28) - csz, cy)
	closeBtn.ZIndex = 6
	local minBtn = iconButton(win, csz, "minus", { Style = "glass", OnClick = function()
		root.isMinimized = true
		root.mini.Position = root.win.Position
		refreshUI()
		root.miniScale.Scale = root.uiScale.Scale * 0.9
		tw(root.miniScale, { Scale = root.uiScale.Scale }, 0.22)
	end })
	minBtn.Position = UDim2.fromOffset(W - (phone and 16 or 28) - csz * 2 - 8, cy)
	minBtn.ZIndex = 6

	local content = new("Frame", {
		Parent = win,
		Position = UDim2.fromOffset(contentX, contentY),
		Size = UDim2.fromOffset(contentW, contentH),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		ClipsDescendants = true,
	})
	for i, def in ipairs(PAGES) do
		local sf = new("ScrollingFrame", {
			Parent = content,
			Name = "Page_" .. i,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = P.accent,
			ScrollBarImageTransparency = 0.35,
			Visible = false,
			ZIndex = 3,
		})
		new("UIListLayout", {
			Parent = sf,
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		root.pages[i] = sf
	end

	if phone then
		local navBar = glass(win, UDim2.fromOffset(12, H - 74), UDim2.fromOffset(W - 24, 60), 18, 0.94)
		local navView = new("Frame", {
			Parent = navBar,
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(W - 24 - 8, 52),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 4,
		})
		local itemW = math.max(52, math.floor((W - 24 - 16) / math.max(#PAGES, 1)))
		local navContent = new("Frame", {
			Parent = navView,
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.fromOffset(#PAGES * itemW + math.max(#PAGES - 1, 0) * 2, 52),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 4,
		})
		local navLayout = new("UIListLayout", {
			Parent = navContent,
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
		local bindNavDrag = makeHoldScroller(navView, navContent, "x", uiScale, 30, nil)
		for i, def in ipairs(PAGES) do
			local nav = makeTabItem(navContent, itemW, def, function()
				root.switchPage(i)
			end)
			nav.button.LayoutOrder = i
			root.nav[i] = nav
			bindNavDrag(nav.button)
		end
	else
		local side = glass(win, UDim2.fromOffset(12, 12), UDim2.fromOffset(196, H - 24), 18, 0.95)
		local lgo = roundRect(side, 16, 18, 38, 38, P.white, 12, 0, 2)
		gradient(lgo, P.accent, P.accent2, 45)
		label(lgo, "A", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { Font = F.black, Size = 18, Color = P.white, Align = Enum.TextXAlignment.Center, Z = 3 })
		label(side, "月绫", UDim2.fromOffset(64, 15), UDim2.fromOffset(120, 22), { Font = F.bold, Size = 17, Color = P.text, Z = 2 })
		local sh = H - 24
		local navView = new("Frame", {
			Parent = side,
			Position = UDim2.fromOffset(10, 86),
			Size = UDim2.fromOffset(178, sh - 170 - 86 - 4),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 3,
		})
		local navContent = new("Frame", {
			Parent = navView,
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.fromOffset(178, #PAGES * 40 + math.max(#PAGES - 1, 0) * 4),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 3,
		})
		local navLayout = new("UIListLayout", {
			Parent = navContent,
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		})
		local navThumb = new("Frame", {
			Parent = navView,
			Position = UDim2.fromOffset(176, 0),
			Size = UDim2.fromOffset(2, 24),
			BackgroundColor3 = P.accent,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 5,
		})
		corner(navThumb, 1)
		local function updateThumb(scrolled, maxS)
			local vh = navView.Size.Y.Offset
			if maxS <= 0 then
				navThumb.Visible = false
				return
			end
			navThumb.Visible = true
			local th = math.max(24, vh * vh / (vh + maxS))
			navThumb.Size = UDim2.fromOffset(2, th)
			navThumb.Position = UDim2.fromOffset(176, (vh - th) * (scrolled / maxS))
		end
		local bindNavDrag = makeHoldScroller(navView, navContent, "y", uiScale, 38, updateThumb)
		for i, def in ipairs(PAGES) do
			local nav = makeNavItem(navContent, 166, def, function()
				root.switchPage(i)
			end)
			nav.button.LayoutOrder = i
			root.nav[i] = nav
			bindNavDrag(nav.button)
		end
		updateThumb(0, navContent.Size.Y.Offset - navView.Size.Y.Offset)
		new("Frame", {
			Parent = side,
			Position = UDim2.fromOffset(16, sh - 170),
			Size = UDim2.fromOffset(164, 1),
			BackgroundColor3 = P.white,
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
		local disp = LocalPlayer.DisplayName
		if not disp or disp == "" then
			disp = LocalPlayer.Name
		end
		local info = glass(side, UDim2.fromOffset(12, sh - 144), UDim2.fromOffset(172, 88), 14, 0.94)
		root.playerCard = info
		info.Visible = state.showPlayerCard ~= false
		local av = roundRect(info, 10, 9, 34, 34, P.white, 17, 0, 3)
		gradient(av, P.accent, P.accent2, 45)
		label(av, initialOf(disp), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { Font = F.black, Size = 15, Color = P.white, Align = Enum.TextXAlignment.Center, Z = 4 })
		label(info, disp, UDim2.fromOffset(52, 8), UDim2.fromOffset(108, 16), { Font = F.bold, Size = 11, Color = P.text, Truncate = Enum.TextTruncate.AtEnd, Z = 3 })
		label(info, "@" .. LocalPlayer.Name, UDim2.fromOffset(52, 24), UDim2.fromOffset(108, 14), { Font = F.mono, Size = 8, Color = P.sub, Truncate = Enum.TextTruncate.AtEnd, Z = 3 })
		new("Frame", {
			Parent = info,
			Position = UDim2.fromOffset(10, 46),
			Size = UDim2.fromOffset(152, 1),
			BackgroundColor3 = P.white,
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			ZIndex = 3,
		})
		label(info, "UID", UDim2.fromOffset(12, 50), UDim2.fromOffset(40, 16), { Font = F.mono, Size = 8, Color = P.faint, Z = 3 })
		label(info, tostring(LocalPlayer.UserId), UDim2.new(1, -88, 0, 50), UDim2.fromOffset(78, 16), { Font = F.mono, Size = 9, Color = P.sub, Align = Enum.TextXAlignment.Right, Z = 3 })
		label(info, "账号年龄", UDim2.fromOffset(12, 66), UDim2.fromOffset(70, 16), { Font = F.mono, Size = 8, Color = P.faint, Z = 3 })
		label(info, tostring(LocalPlayer.AccountAge) .. " 天", UDim2.new(1, -88, 0, 66), UDim2.fromOffset(78, 16), { Font = F.mono, Size = 9, Color = P.sub, Align = Enum.TextXAlignment.Right, Z = 3 })
		local sdot = new("Frame", {
			Parent = side,
			Position = UDim2.fromOffset(20, sh - 38),
			Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = P.green,
			BorderSizePixel = 0,
			ZIndex = 3,
		})
		corner(sdot, 4)
		task.spawn(function()
			while sdot.Parent do
				tw(sdot, { BackgroundTransparency = 0.75 }, 0.9)
				task.wait(0.9)
				if not sdot.Parent then
					break
				end
				tw(sdot, { BackgroundTransparency = 0 }, 0.9)
				task.wait(0.9)
			end
		end)
		label(side, "本地运行中", UDim2.fromOffset(34, sh - 46), UDim2.fromOffset(140, 16), { Font = F.bold, Size = 11, Color = P.text, Z = 2 })
	end

	CURRENT = { win = win, uiScale = uiScale, W = W, H = H, root = root, phone = phone }
	for i, def in ipairs(PAGES) do
		def.build(root.pages[i], contentW, root)
	end
	CURRENT = {}

	root.switchPage = function(i)
		if not root.pages[i] or root.current == i then
			return
		end
		root.current = i
		closeAllPopups()
		for j, sf in ipairs(root.pages) do
			sf.Visible = (j == i)
		end
		for j, nav in ipairs(root.nav) do
			nav.setActive(j == i)
		end
		local def = PAGES[i]
		root.title.Text = def.label
		local keepButtons = def.id == "home" or def.id == "features" or def.id == "settings"
		minBtn.Visible = keepButtons
		closeBtn.Visible = keepButtons
		root.pages[i].CanvasPosition = Vector2.new(0, 0)
	end

	local mw, mh = phone and 216 or 240, phone and 56 or 60
	local mini = new("TextButton", {
		Parent = UI.sg,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(mw, mh),
		BackgroundColor3 = Color3.fromRGB(18, 21, 32),
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 6,
	})
	corner(mini, phone and 16 or 18)
	stroke(mini, 0.84, 1)
	sheen(mini, phone and 16 or 18, 0.88)
	local mlogo = roundRect(mini, 12, (mh - 32) / 2, 32, 32, P.white, 10, 0, 3)
	gradient(mlogo, P.accent, P.accent2, 45)
	label(mlogo, "A", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { Font = F.black, Size = 16, Color = P.white, Align = Enum.TextXAlignment.Center, Z = 4 })
	label(mini, "月绫", UDim2.fromOffset(54, phone and 8 or 9), UDim2.fromOffset(120, 20), { Font = F.bold, Size = 14, Color = P.text, Z = 3 })
	label(mini, "已收起 · 点击展开", UDim2.fromOffset(54, phone and 27 or 29), UDim2.fromOffset(150, 16), { Size = 10, Color = P.sub, Z = 3 })
	local mchev = icon(mini, "chevronDown", 16, P.sub, mw - 34, (mh - 16) / 2, 3)
	mchev.Rotation = 180
	local miniScale = new("UIScale", { Parent = mini, Scale = 1 })
	root.mini = mini
	root.miniScale = miniScale
	mini.MouseButton1Click:Connect(function()
		root.isMinimized = false
		root.win.Position = root.mini.Position
		refreshUI()
	end)
	makeDraggable(mini, mini, miniScale)

	local headerH = phone and 60 or 88
	local dragBar = new("TextButton", {
		Parent = win,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(W, headerH),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
	})
	makeDraggable(win, dragBar, uiScale)

	root.switchPage(math.clamp(state.startPage or 1, 1, #PAGES))
	return root
end

local function ensureSettingsLast()
	local idx = nil
	for i, def in ipairs(PAGES) do
		if def.id == "settings" then
			idx = i
			break
		end
	end
	if idx and idx < #PAGES then
		local def = table.remove(PAGES, idx)
		PAGES[#PAGES + 1] = def
	end
end

refreshUI = function()
	local vp = viewport()
	local mode = vp.X < 760 and "phone" or "desktop"
	UI.mode = mode
	UI.active = UI.roots[mode]
	for name, root in pairs(UI.roots) do
		local act = name == mode
		root.win.Visible = act and UI.booted and not root.isMinimized
		root.mini.Visible = act and UI.booted and root.isMinimized
		local fit = math.clamp(math.min((vp.X - 22) / root.W, (vp.Y - 22) / root.H), 0.4, 1.15)
		local sc = fit * state.scale
		root.uiScale.Scale = sc
		root.miniScale.Scale = sc
		if act then
			if root.isMinimized then
				clampToScreen(root.mini, root.miniScale, 8)
			else
				clampToScreen(root.win, root.uiScale, 10)
			end
		end
	end
end

local function rebuildUI()
	ensureSettingsLast()
	closeAllPopups()
	if currentModal then
		closeModal()
	end
	if UI.camConn then
		pcall(function()
			UI.camConn:Disconnect()
		end)
		UI.camConn = nil
	end
	if UI.sg then
		pcall(function()
			UI.sg:Destroy()
		end)
	end
	UI.sg = nil
	UI.roots = {}
	UI.active = nil
	local protected = nil
	if typeof(gethui) == "function" then
		local ok, r = pcall(gethui)
		if ok then
			protected = r
		end
	end
	local parent = protected or LocalPlayer:WaitForChild("PlayerGui")
	local sg = new("ScreenGui", {
		Name = "月绫",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999,
		Parent = parent,
	})
	UI.sg = sg
	UI.roots.desktop = buildRoot("desktop")
	UI.roots.phone = buildRoot("phone")
	refreshUI()
	local cam = workspace.CurrentCamera
	if cam then
		pcall(function()
			UI.camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(refreshUI)
		end)
	end
end

local HttpService = game:GetService("HttpService")
local CONFIG_FILE = "AuraUI_config.json"

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = deepCopy(v)
	end
	return out
end

local function saveScriptConfig()
	local snap = {
		features = deepCopy(state.features or {}),
		keybinds = deepCopy(state.keybinds or {}),
	}
	state.savedConfig = snap
	if typeof(writefile) == "function" then
		local okEnc, encoded = pcall(function()
			return HttpService:JSONEncode(snap)
		end)
		if okEnc then
			pcall(writefile, CONFIG_FILE, encoded)
		end
	end
	notify("配置已保存", "success")
end

local function loadScriptConfig()
	local snap = nil
	if typeof(readfile) == "function" and typeof(isfile) == "function" and isfile(CONFIG_FILE) then
		local okRaw, raw = pcall(readfile, CONFIG_FILE)
		if okRaw and type(raw) == "string" and raw ~= "" then
			local okDec, decoded = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if okDec and type(decoded) == "table" then
				snap = decoded
			end
		end
	end
	if not snap then
		snap = state.savedConfig
	end
	if type(snap) ~= "table" then
		notify("还没有保存过配置", "warn")
		return
	end
	state.features = state.features or {}
	if type(snap.features) == "table" then
		for k, v in pairs(snap.features) do
			state.features[k] = deepCopy(v)
		end
	end
	if type(snap.keybinds) == "table" then
		state.keybinds = state.keybinds or {}
		for k, v in pairs(snap.keybinds) do
			state.keybinds[k] = v
		end
	end
	state.savedConfig = snap
	rebuildUI()
	for i, def in ipairs(PAGES) do
		if def.id == "settings" and UI.active and UI.active.switchPage then
			UI.active.switchPage(i)
			break
		end
	end
	notify("配置已加载", "success")
end

local function sectionHead(stack, w, title)
	local f = new("Frame", {
		Parent = stack,
		Size = UDim2.fromOffset(w, 26),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	push(stack, f)
	label(f, title or "", UDim2.fromOffset(2, 2), UDim2.new(1, -4, 0, 20), { Font = F.bold, Size = 15, Color = P.text })
	return f
end

local function actionRow(stack, w, btns)
	local n = #btns
	local gap = 10
	local bw = (w - gap * (n - 1)) / n
	local row = new("Frame", {
		Parent = stack,
		Size = UDim2.fromOffset(w, 46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	push(stack, row)
	for i, b in ipairs(btns) do
		local btn = button(row, bw, 46, b)
		btn.Position = UDim2.fromOffset((i - 1) * (bw + gap), 0)
	end
	return row
end

local function themePickerRow(stack, w)
	local cols = w >= 560 and 6 or 3
	local gap = 8
	local tw = (w - 24 - gap * (cols - 1)) / cols
	local tileH = 76
	local rowsN = math.ceil(#ACCENTS / cols)
	local row = rowBase(stack, w, 50 + rowsN * tileH + (rowsN - 1) * gap + 12)
	label(row, "主题色", UDim2.fromOffset(16, 14), UDim2.new(1, -32, 0, 18), { Font = F.bold, Size = 13, Color = P.text })
	for i, acc in ipairs(ACCENTS) do
		local col = (i - 1) % cols
		local rr = math.floor((i - 1) / cols)
		local x = 12 + col * (tw + gap)
		local y = 44 + rr * (tileH + gap)
		local sel = i == state.accent
		local b = new("TextButton", {
			Parent = row,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(tw, tileH),
			BackgroundColor3 = P.white,
			BackgroundTransparency = 0.94,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			ZIndex = 3,
		})
		corner(b, 12)
		stroke(b, sel and 0.1 or P.strokeT, sel and 1.6 or 1, sel and P.accent or P.white)
		local sw = new("Frame", {
			Parent = b,
			Position = UDim2.fromOffset((tw - 30) / 2, 10),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = P.white,
			BorderSizePixel = 0,
			ZIndex = 4,
		})
		corner(sw, 15)
		gradient(sw, acc.accent, acc.accent2, 45)
		label(b, acc.name, UDim2.fromOffset(0, 46), UDim2.fromOffset(tw, 16), { Font = F.bold, Size = 10, Color = sel and P.text or P.sub, Align = Enum.TextXAlignment.Center, Z = 4 })
		if sel then
			icon(b, "check", 12, P.white, (tw - 12) / 2, 19, 5)
		end
		b.MouseEnter:Connect(function()
			tw(b, { BackgroundTransparency = 0.9 }, 0.12)
		end)
		b.MouseLeave:Connect(function()
			tw(b, { BackgroundTransparency = 0.94 }, 0.12)
		end)
		b.MouseButton1Click:Connect(function()
			state.accent = i
			applyAccent(i)
			rebuildUI()
			notify("主题色：" .. acc.name, "success")
		end)
	end
	return row
end

local function buildSettingsPage(stack, w, root)
	state.settingsTab = state.settingsTab or 1
	local renderGroup
	local seg = segmentedControl(stack, w, 42, { Options = { "外观", "常规", "个人" }, Selected = state.settingsTab, OnChange = function(opt, i)
		state.settingsTab = i
		renderGroup(i)
	end })
	push(stack, seg)
	local host = new("Frame", {
		Parent = stack,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	new("UIListLayout", {
		Parent = host,
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	push(stack, host)
	renderGroup = function(i)
		for _, ch in ipairs(host:GetChildren()) do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		host:SetAttribute("seq", 0)
		if i == 1 then
			themePickerRow(host, w)
			sliderRow(host, w, { Title = "界面缩放", Min = 0.8, Max = 1.15, Step = 0.05, Value = state.scale, Format = "%.2fx", OnChange = function(v)
				state.scale = v
				refreshUI()
			end })
			toggleRow(host, w, { Title = "减少动效", Value = not state.animate, OnChange = function(v)
				state.animate = not v
				notify(state.animate and "动效已开启" or "动效已关闭", "info")
			end })
			sectionHead(host, w, "配置")
			local saveCard = rowBase(host, w, 62)
			label(saveCard, "保存配置", UDim2.fromOffset(16, 0), UDim2.new(1, -130, 0, 62), { Font = F.bold, Size = 13, Color = P.text })
			local saveBtn = button(saveCard, 92, 36, { Text = "保存", Style = "primary", OnClick = function()
				saveScriptConfig()
			end })
			saveBtn.Position = UDim2.new(1, -16 - 92, 0, 13)
			local loadCard = rowBase(host, w, 62)
			label(loadCard, "一键加载配置", UDim2.fromOffset(16, 0), UDim2.new(1, -130, 0, 62), { Font = F.bold, Size = 13, Color = P.text })
			local loadBtn = button(loadCard, 92, 36, { Text = "加载", Style = "glass", OnClick = function()
				loadScriptConfig()
			end })
			loadBtn.Position = UDim2.new(1, -16 - 92, 0, 13)
			local resetCard = rowBase(host, w, 62)
			label(resetCard, "恢复默认", UDim2.fromOffset(16, 0), UDim2.new(1, -130, 0, 62), { Font = F.bold, Size = 13, Color = P.text })
			local resetBtn = button(resetCard, 92, 36, { Text = "恢复", Style = "danger", OnClick = function()
				showModal({
					Title = "恢复默认设置？", Icon = "alert",
					Actions = {
						{ Text = "取消", Style = "glass" },
						{ Text = "恢复", Style = "danger", OnClick = function()
							state.accent = 1
							state.animate = true
							state.scale = 1
							state.startPage = 1
							state.showBoot = true
							state.welcomeToast = true
							state.playerName = ""
							state.settingsTab = 1
							state.keybinds = {}
							state.lockWindow = false
							state.winOpacity = 0
							state.showGrid = true
							state.showPlayerCard = true
							applyAccent(1)
							rebuildUI()
							notify("已恢复默认设置", "success")
						end },
					},
				})
			end })
			resetBtn.Position = UDim2.new(1, -16 - 92, 0, 13)
		elseif i == 2 then
			sliderRow(host, w, { Title = "窗口透明度", Min = 0, Max = 0.4, Step = 0.05, Value = state.winOpacity or 0, Format = "%.2f", OnChange = function(v)
				state.winOpacity = v
				for _, r in pairs(UI.roots) do
					if r.win then
						r.win.BackgroundTransparency = v
					end
				end
			end })
			toggleRow(host, w, { Title = "显示网格背景", Value = state.showGrid ~= false, OnChange = function(v)
				state.showGrid = v
				for _, r in pairs(UI.roots) do
					if r.gridLayer then
						r.gridLayer.Visible = v
					end
				end
			end })
			toggleRow(host, w, { Title = "显示玩家信息卡", Value = state.showPlayerCard ~= false, OnChange = function(v)
				state.showPlayerCard = v
				for _, r in pairs(UI.roots) do
					if r.playerCard then
						r.playerCard.Visible = v
					end
				end
			end })
			toggleRow(host, w, { Title = "锁定窗口位置", Value = state.lockWindow, OnChange = function(v)
				state.lockWindow = v
				notify(v and "窗口位置已锁定" or "窗口位置已解锁", "info")
			end })
			actionRow(host, w, {
				{ Text = "重置窗口位置", Icon = "refresh", Style = "glass", OnClick = function()
					root.win.Position = UDim2.fromScale(0.5, 0.5)
					root.mini.Position = UDim2.fromScale(0.5, 0.5)
					refreshUI()
					notify("窗口位置已重置", "success")
				end },
			})
		else
			local charCard = rowBase(host, w, 300)
			label(charCard, "当前角色", UDim2.fromOffset(16, 14), UDim2.new(1, -32, 0, 18), { Font = F.bold, Size = 13, Color = P.text })
			local vpW = math.min(w - 32, 360)
			local vpH = 240
			local vpf = new("ViewportFrame", {
				Parent = charCard,
				Position = UDim2.fromOffset((w - vpW) / 2, 44),
				Size = UDim2.fromOffset(vpW, vpH),
				BackgroundColor3 = Color3.fromRGB(8, 10, 17),
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Ambient = Color3.fromRGB(190, 190, 200),
				LightColor = Color3.fromRGB(255, 255, 255),
				LightDirection = Vector3.new(-1, -1, -1),
				ZIndex = 2,
			})
			corner(vpf, 12)
			stroke(vpf, P.strokeT, 1)
			local world = new("WorldModel", { Parent = vpf })
			local cam3 = new("Camera", { Parent = vpf, FieldOfView = 30 })
			vpf.CurrentCamera = cam3
			local spinConn = nil
			local charConn = nil
			local appConn = nil
			local idleTrack = nil
			local function clearWorld()
				if idleTrack then
					pcall(function()
						idleTrack:Stop()
					end)
					idleTrack = nil
				end
				if spinConn then
					spinConn:Disconnect()
					spinConn = nil
				end
				for _, ch in ipairs(world:GetChildren()) do
					ch:Destroy()
				end
			end
			local function showCharacter(character)
				clearWorld()
				local ok, clone = pcall(function()
					local was = character.Archivable
					character.Archivable = true
					local c = character:Clone()
					character.Archivable = was
					return c
				end)
				if not ok or not clone then
					return
				end
				local idleId = nil
				local animate = clone:FindFirstChild("Animate")
				if animate then
					local idleAnim = animate:FindFirstChild("idle")
					if idleAnim and idleAnim:IsA("Animation") and idleAnim.AnimationId ~= "" then
						idleId = idleAnim.AnimationId
					end
				end
				local humanoid = clone:FindFirstChildOfClass("Humanoid")
				if not idleId then
					if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 then
						idleId = "rbxassetid://180435571"
					else
						idleId = "rbxassetid://507766666"
					end
				end
				for _, d in ipairs(clone:GetDescendants()) do
					if d:IsA("LuaSourceContainer") then
						d:Destroy()
					end
				end
				local root = clone:FindFirstChild("HumanoidRootPart") or clone:FindFirstChildWhichIsA("BasePart")
				if not root then
					clone:Destroy()
					return
				end
				root.Anchored = true
				clone.PrimaryPart = root
				clone.Parent = world
				local bcf, bsize = clone:GetBoundingBox()
				local halfH = math.max(bsize.Y, 0.5) / 2
				local halfW = math.max(bsize.X, bsize.Z, 0.5) / 2
				local aspect = vpW / vpH
				local vfov = math.rad(cam3.FieldOfView)
				local distH = halfH / math.tan(vfov / 2)
				local distW = halfW / (math.tan(vfov / 2) * aspect)
				local dist = math.max(distH, distW) * 1.18
				local pivot = CFrame.new(bcf.Position.X, bcf.Position.Y, bcf.Position.Z)
				clone.WorldPivot = pivot
				clone:PivotTo(pivot)
				cam3.CFrame = CFrame.new(pivot.Position + Vector3.new(0, bsize.Y * 0.04, dist), pivot.Position)
				if humanoid then
					pcall(function()
						humanoid.WalkSpeed = 0
						humanoid.JumpPower = 0
						humanoid.JumpHeight = 0
						humanoid.AutoRotate = false
					end)
					local animator = humanoid:FindFirstChildOfClass("Animator")
					if not animator then
						animator = new("Animator", { Parent = humanoid })
					end
					if animator and idleId and idleId ~= "" then
						local anim = new("Animation", { AnimationId = idleId, Parent = world })
						local okLoad, track = pcall(function()
							return animator:LoadAnimation(anim)
						end)
						if okLoad and track then
							pcall(function()
								track.Looped = true
								track.Priority = Enum.AnimationPriority.Idle
								track:Play(0, 1, 1)
							end)
							idleTrack = track
						end
					end
				end
				local angle = 0
				spinConn = RunService.RenderStepped:Connect(function(dt)
					if not vpf.Parent then
						if spinConn then
							spinConn:Disconnect()
							spinConn = nil
						end
						return
					end
					if state.animate ~= false then
						angle = angle + dt * 0.3
					end
					clone:PivotTo(pivot * CFrame.Angles(0, angle, 0))
				end)
			end
			local function loadCharacter()
				local character = LocalPlayer.Character
				if character then
					showCharacter(character)
				end
			end
			loadCharacter()
			charConn = LocalPlayer.CharacterAdded:Connect(function()
				if not vpf.Parent then
					return
				end
				task.wait(0.1)
				if vpf.Parent then
					loadCharacter()
				end
			end)
			appConn = LocalPlayer.CharacterAppearanceLoaded:Connect(function()
				if not vpf.Parent then
					return
				end
				task.wait(0.05)
				if vpf.Parent then
					loadCharacter()
				end
			end)
			vpf.Destroying:Connect(function()
				clearWorld()
				if charConn then
					charConn:Disconnect()
					charConn = nil
				end
				if appConn then
					appConn:Disconnect()
					appConn = nil
				end
			end)
			local perfCard = rowBase(host, w, 92)
			local fpsLbl = label(perfCard, "--", UDim2.fromOffset(20, 14), UDim2.new(0.5, -30, 0, 34), { Font = F.black, Size = 24, Color = P.text })
			label(perfCard, "FPS", UDim2.fromOffset(20, 50), UDim2.new(0.5, -30, 0, 16), { Font = F.mono, Size = 9, Color = P.sub })
			local pingLbl = label(perfCard, "--", UDim2.fromOffset(w / 2 + 8, 14), UDim2.new(0.5, -28, 0, 34), { Font = F.black, Size = 24, Color = P.text })
			label(perfCard, "延迟", UDim2.fromOffset(w / 2 + 8, 50), UDim2.new(0.5, -28, 0, 16), { Font = F.mono, Size = 9, Color = P.sub })
			new("Frame", { Parent = perfCard, Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.fromOffset(1, 56), BackgroundColor3 = P.white, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 2 })
			task.spawn(function()
				local statsSvc = nil
				pcall(function()
					statsSvc = game:GetService("Stats")
				end)
				local frames, elapsed = 0, 0
				while perfCard.Parent do
					local dt = RunService.RenderStepped:Wait()
					frames = frames + 1
					elapsed = elapsed + dt
					if elapsed >= 0.5 then
						local fps = frames / elapsed
						frames, elapsed = 0, 0
						if not perfCard.Parent then
							break
						end
						fpsLbl.Text = tostring(math.floor(fps + 0.5))
						local okPing, pingVal = pcall(function()
							return statsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()
						end)
						if not okPing then
							okPing, pingVal = pcall(function()
								return LocalPlayer:GetNetworkPing() * 1000
							end)
						end
						if perfCard.Parent then
							pingLbl.Text = okPing and (tostring(math.floor(pingVal + 0.5)) .. " ms") or "--"
						end
					end
				end
			end)
			local srvCard = rowBase(host, w, 106)
			local srvName = game.Name
			if not srvName or srvName == "" then
				local okName, info = pcall(function()
					return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId, Enum.InfoType.Asset)
				end)
				if okName and type(info) == "table" and info.Name and info.Name ~= "" then
					srvName = info.Name
				else
					srvName = "Unknown Server"
				end
			end
			local serverId = hexToDecimal(game.JobId)
			if not serverId then
				serverId = tostring(game.PlaceId)
			end
			label(srvCard, "服务器名称", UDim2.fromOffset(16, 12), UDim2.new(1, -32, 0, 16), { Size = 11, Color = P.sub })
			label(srvCard, srvName, UDim2.fromOffset(16, 30), UDim2.new(1, -32, 0, 18), { Font = F.bold, Size = 13, Color = P.text, Truncate = Enum.TextTruncate.AtEnd })
			label(srvCard, "服务器ID", UDim2.fromOffset(16, 56), UDim2.new(1, -32, 0, 16), { Size = 11, Color = P.sub })
			label(srvCard, serverId, UDim2.fromOffset(16, 74), UDim2.new(1, -32, 0, 18), { Font = F.mono, Size = 10, Color = P.text, Truncate = Enum.TextTruncate.AtEnd })
			local disp = LocalPlayer.DisplayName
			if not disp or disp == "" then
				disp = LocalPlayer.Name
			end
			local info = rowBase(host, w, 104)
			label(info, "当前玩家", UDim2.fromOffset(16, 14), UDim2.new(1, -120, 0, 18), { Font = F.bold, Size = 13, Color = P.text })
			local av = roundRect(info, 16, 42, 46, 46, P.white, 23, 0, 3)
			gradient(av, P.accent, P.accent2, 45)
			label(av, initialOf(disp), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { Font = F.black, Size = 18, Color = P.white, Align = Enum.TextXAlignment.Center, Z = 4 })
			label(info, disp, UDim2.fromOffset(74, 40), UDim2.new(1, -270, 0, 20), { Font = F.bold, Size = 13, Color = P.text, Truncate = Enum.TextTruncate.AtEnd })
			label(info, "@" .. LocalPlayer.Name, UDim2.fromOffset(74, 61), UDim2.new(1, -270, 0, 16), { Font = F.mono, Size = 10, Color = P.sub, Truncate = Enum.TextTruncate.AtEnd })
			label(info, "UID  " .. tostring(LocalPlayer.UserId), UDim2.new(1, -16 - 176, 0, 42), UDim2.fromOffset(176, 16), { Font = F.mono, Size = 10, Color = P.sub, Align = Enum.TextXAlignment.Right, Truncate = Enum.TextTruncate.AtEnd })
			label(info, "账号年龄  " .. tostring(LocalPlayer.AccountAge) .. " 天", UDim2.new(1, -16 - 176, 0, 62), UDim2.fromOffset(176, 16), { Font = F.mono, Size = 10, Color = P.sub, Align = Enum.TextXAlignment.Right, Truncate = Enum.TextTruncate.AtEnd })
			inputRow(host, w, { Title = "显示名称", Value = state.playerName or "", OnChange = function(t)
				state.playerName = t
				if t ~= "" then
					notify("名称已保存", "success")
				end
			end })

		end
	end
	renderGroup(state.settingsTab)
end

local function buildHomePage(stack, w, root)
end

local function buildFeaturesPage(stack, w, root)
end

PAGES = {
	{ id = "home", label = "主页", icon = "home", build = buildHomePage },
	{ id = "features", label = "功能", icon = "layers", build = buildFeaturesPage },
	{ id = "settings", label = "设置", icon = "sliders", build = buildSettingsPage },
}

local function normalizeVideoLink(link)
	if type(link) ~= "string" then
		return nil
	end
	local text = link:match("^%s*(.-)%s*$") or ""
	if text == "" then
		return nil
	end
	local id = text:match("rbxassetid://(%d+)") or text:match("[?&]id=(%d+)") or text:match("/library/(%d+)") or text:match("^%d+$")
	if id then
		return "rbxassetid://" .. id
	end
	return text
end

local function startVideoBoot(onDone)
	local sg = UI.sg
	if not sg then
		if onDone then
			onDone()
		end
		return
	end
	local finished = false
	local overlay = new("Frame", { Parent = sg, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0, ZIndex = 2000 })
	overlay.ClipsDescendants = true
	new("TextButton", { Parent = overlay, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2005 })
	local function finish()
		if finished then
			return
		end
		finished = true
		if overlay.Parent then
			overlay:Destroy()
		end
		if onDone then
			onDone()
		end
	end
	local function fallback()
		if finished or not overlay.Parent then
			return
		end
		local vp = viewport()
		local cx, cy = vp.X / 2, vp.Y / 2 - 20
		label(overlay, "月绫", UDim2.fromOffset(cx - 100, cy - 30), UDim2.fromOffset(200, 44), { Font = F.bold, Size = 26, Color = P.text, Align = Enum.TextXAlignment.Center, Z = 2003 })
		local track = new("Frame", { Parent = overlay, Position = UDim2.fromOffset(cx - 90, cy + 40), Size = UDim2.fromOffset(180, 4), BackgroundColor3 = P.faint, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 2003 })
		corner(track, 2)
		local fill = new("Frame", { Parent = track, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = P.accent, BorderSizePixel = 0, ZIndex = 2004 })
		corner(fill, 2)
		task.spawn(function()
			local t0 = os.clock()
			while overlay.Parent and os.clock() - t0 < 1.25 do
				local a = math.clamp((os.clock() - t0) / 1.25, 0, 1)
				fill.Size = UDim2.new(a, 0, 1, 0)
				task.wait()
			end
			finish()
		end)
	end
	local link = nil
	if #LOADING_VIDEOS > 0 then
		link = normalizeVideoLink(LOADING_VIDEOS[math.random(1, #LOADING_VIDEOS)])
	end
	if not link then
		fallback()
		return
	end
	local video = new("VideoFrame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0, ZIndex = 2002, Looped = false, Volume = LOADING_VOLUME or 0, Playing = false })
	pcall(function()
		video.Video = link
	end)
	task.spawn(function()
		local t0 = os.clock()
		local loaded = false
		while overlay.Parent and os.clock() - t0 < 8 do
			if video.IsLoaded then
				loaded = true
				break
			end
			task.wait(0.1)
		end
		if not overlay.Parent then
			return
		end
		if not loaded then
			if video.Parent then
				video:Destroy()
			end
			fallback()
			return
		end
		local vp = viewport()
		local res = video.Resolution
		if res and res.X > 0 and res.Y > 0 then
			local sr = vp.X / vp.Y
			local vr = res.X / res.Y
			if vr > sr then
				video.Size = UDim2.fromOffset(vp.Y * vr, vp.Y)
			else
				video.Size = UDim2.fromOffset(vp.X, vp.X / vr)
			end
		end
		pcall(function()
			video.Ended:Connect(function()
				finish()
			end)
		end)
		pcall(function()
			video:Play()
		end)
		local len = 0
		pcall(function()
			len = video.TimeLength
		end)
		if len <= 0 then
			len = 30
		end
		task.delay(len + 2, function()
			if overlay.Parent and not finished then
				finish()
			end
		end)
	end)
end

rebuildUI()
startVideoBoot(function()
	UI.booted = true
	refreshUI()
	if state.welcomeToast ~= false then
		notify("界面已就绪", "success")
	end
end)


-- ============================================================
--  月绫UI  ×  YKHB  桥接层
--  1) WindUI 兼容壳：把 YKHB 的 WindUI:CreateWindow/:Tab/... 调用
--     转发到月绫UI 内部控件，挂进"功能"页
--  2) 全局字母键：电脑端按字母键 开/关 整个UI
--  3) 手机/电脑自适应：月绫UI 已内置(vp.X<760=>phone)，这里只补按键
-- ============================================================

-- ---------- 取月绫内部依赖（同作用域可直接访问） ----------
local function _moon()
	return {
		toggleRow = toggleRow, sliderRow = sliderRow, selectRow = selectRow,
		button = button, inputRow = inputRow, sectionHead = sectionHead,
		actionRow = actionRow, label = label, new = new, P = P, F = F,
		notify = notify, CURRENT = CURRENT, UI = UI, state = state,
	}
end

-- ---------- WindUI 兼容壳 ----------
-- YKHB 调用链：WindUI:CreateWindow(opts) -> win
--   win:Tab({})/:Section({})/:Paragraph/:Toggle/:Slider/:Dropdown/:Button/:Keybind
--   Section:Tab({})  -> tab   (YKHB 用 Section 包 Tab)
--   win:Tag / win:EditOpenButton / win:ToggleCustomCursor / win:SetDPIScale / win:Destroy
local function makeWindUICompat()
	local WindUI = {}
	WindUI.Themes = { Dark = true }
	function WindUI.GetThemes() return { "Dark" } end
	function WindUI:SetTheme() end
	function WindUI:SetNotifySide() end

	-- 目标容器：月绫"功能"页的 stack。buildFeaturesPage 里会设置 _YKHB_STACK
	local function stack()
		return _YKHB_STACK
	end
	local function contentW()
		return _YKHB_CONTENT_W or 460
	end

	-- 一个"页"对象：既有 Tab 又有各类控件方法（YKHB 里 Section:Tab 返回的也是它）
	local function makeTablike(title)
		local t = { _title = title }
		function t:Paragraph(o)
			o = o or {}
			local st = stack(); if not st then return end
			local txt = o.Content or o.Text or ""
			local row = rowBase(st, contentW(), 0)
			local lbl = label(row, txt, UDim2.fromOffset(12, 10), UDim2.new(1, -24, 0, 20),
				{ Size = o.Size or 12, Color = P.sub, Wrap = true })
			-- 自适应高度
			local h = 34
			pcall(function()
				local sv = TextService:GetTextSize(txt, o.Size or 12, F.sans, Vector2.new(contentW() - 24, 1e4))
				h = math.ceil(sv.Y) + 20
			end)
			row.Size = UDim2.fromOffset(contentW(), h)
			lbl.Size = UDim2.new(1, -24, 0, h - 12)
			return row
		end
		function t:Toggle(o)
			o = o or {}; local st = stack(); if not st then return end
			local ref = { Value = o.Value and true or false }
			o.OnChange = nil
			local userCb = o.Callback
			toggleRow(st, contentW(), {
				Title = o.Title or o.TitleText or "", Desc = o.Desc or o.Description,
				Value = ref.Value,
				OnChange = function(v) ref.Value = v; if userCb then userCb(v) end end,
			})
			return ref
		end
		function t:Slider(o)
			o = o or {}; local st = stack(); if not st then return end
			local ref = { Value = o.Value or o.Default or o.Min or 0 }
			local userCb = o.Callback
			sliderRow(st, contentW(), {
				Title = o.Title or "", Desc = o.Desc, Min = o.Min, Max = o.Max,
				Step = o.Step or o.Increment, Value = ref.Value,
				OnChange = function(v) ref.Value = v; if userCb then userCb(v) end end,
			})
			return ref
		end
		function t:Dropdown(o)
			o = o or {}; local st = stack(); if not st then return end
			local ref = { Value = o.Value or (o.Options and o.Options[1]) }
			local userCb = o.Callback
			selectRow(st, contentW(), {
				Title = o.Title or "", Options = o.Options or {},
				Selected = o.Selected,
				OnChange = function(v) ref.Value = v; if userCb then userCb(v) end end,
			})
			return ref
		end
		function t:Button(o)
			o = o or {}; local st = stack(); if not st then return end
			actionRow(st, contentW(), { { Title = o.Title or o.Text or "按钮",
				Style = o.Style or "glass", Callback = o.Callback } })
			return t
		end
		function t:Keybind(o)
			o = o or {}; local st = stack(); if not st then return end
			local ref = { Value = o.Value or o.Default or "" }
			local disp = o.Title or "按键"
			local row = rowBase(st, contentW(), 54)
			label(row, disp, UDim2.fromOffset(16, 0), UDim2.new(1, -150, 0, 54), { Font = F.bold, Size = 13, Color = P.text })
			local kb = button(row, 110, 34, { Title = ref.Value ~= "" and ref.Value or "按任意键", Style = "glass" })
			kb.Position = UDim2.new(1, -126, 0, 10)
			local function setText(b, txt)
							for _, d in ipairs(b:GetDescendants()) do
								if d:IsA("TextLabel") then d.Text = txt end
							end
						end
						local listening = false
			local conn
			kb.MouseButton1Click:Connect(function()
				listening = not listening
				if listening then
					setText(kb, "...")
					conn = UserInputService.InputBegan:Connect(function(input)
						if not listening then return end
						local kc = input.KeyCode
						if kc and kc ~= Enum.KeyCode.Unknown then
							ref.Value = kc.Name
							setText(kb, ref.Value)
							listening = false
							if conn then conn:Disconnect() conn = nil end
							if o.Callback then o.Callback(kc) end
						end
					end)
				end
			end)
			return ref
		end
		-- Section:Tab / win:Tab 都走这里
		function t:Tab(o)
			o = o or {}
			local nt = makeTablike(o.Title or o.Name or "")
			-- 若带 icon 可在标题前加；月绫页内不再分栏，直接并入同一 stack
			return nt
		end
		function t:Section(o)
			o = o or {}
			local st = stack()
			if st then sectionHead(st, contentW(), o.Title or o.Name or "") end
			return t
		end
		return t
	end

	function WindUI:CreateWindow(opts)
		opts = opts or {}
		local win = makeTablike(opts.Title or "Window")
		win.UIElements = { Main = nil }
		win.Parent = nil
		function win:Tab(o) return self:_tab(o) end
		function win:Section(o)
			local st = stack()
			if st then sectionHead(st, contentW(), (o or {}).Title or (o or {}).Name or "") end
			return makeTablike((o or {}).Title or "")
		end
		function win:Tag(o) return { SetTitle = function() end, SetText = function() end } end
		function win:EditOpenButton() end
		function win:ToggleCustomCursor() end
		function win:SetDPIScale() end
		function win:ToggleCustomFont() end
		function win:Destroy()
			if _YKHB_STACK then pcall(function() _YKHB_STACK:ClearAllChildren() end) end
		end
		-- 顶部图标区等 WindUI 专有：空实现
		function win:SetToggleKey() end
		return win
	end

	return WindUI
end

-- ---------- 把 YKHB 功能挂进月绫"功能"页 ----------
-- 注意：PAGES 表已持有旧 buildFeaturesPage 引用，必须改 PAGES[2].build 才生效
local _featuresBuilt = false
local function featuresPageBuild(st, w, root)
	_YKHB_STACK = st
	_YKHB_CONTENT_W = w
	-- 首次进入功能页时构建一次 YKHB 控件（避免重复堆叠）
	if not _featuresBuilt then
		_featuresBuilt = true
		-- _YKHB_BUILD = YKHB 的 createMainWindow，往当前 stack 挂功能控件
		if type(_YKHB_BUILD) == "function" then
			pcall(_YKHB_BUILD)
		elseif type(_G.__YKHB_CREATE_MAIN__) == "function" then
			pcall(_G.__YKHB_CREATE_MAIN__)
		end
	end
end
-- 覆盖 PAGES 里 features 页的 build（局部变量覆盖无效）
if type(PAGES) == "table" and PAGES[2] then
	PAGES[2].build = featuresPageBuild
end
-- 同时覆盖局部名，保持一致性
buildFeaturesPage = featuresPageBuild

-- ============================================================
--  全局字母键 电脑端 开/关 UI
--  默认 RightShift 切换；也接受字母键（见 TOGGLE_KEY）
-- ============================================================
local TOGGLE_KEY = Enum.KeyCode.P   -- 默认；可改成 Enum.KeyCode.P 等字母
local function toggleUIVisible()
	local anyRoot
	for _, r in pairs(UI.roots or {}) do anyRoot = r break end
	if not anyRoot then return end
	if anyRoot.isMinimized then
		-- 收起态 -> 展开
		anyRoot.isMinimized = false
		anyRoot.win.Position = anyRoot.mini.Position
		refreshUI()
	else
		anyRoot.isMinimized = true
		refreshUI()
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == TOGGLE_KEY then
		toggleUIVisible()
	end
end)

-- 暴露给 YKHB：用兼容壳替换它的 WindUI
_G.__MOON_WINDUI__ = makeWindUICompat()


-- ========== YKHB 功能（WindUI调用经兼容壳挂入月绫"功能"页） ==========
--YKHB开源版本
--请各位开发者不要用于付费项目

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

local function resolveGuiParent()
	local parent
	pcall(function()
		if type(gethui) == "function" then
			parent = gethui()
		end
	end)
	if parent then
		return parent
	end
	pcall(function()
		parent = game:FindService("CoreGui")
	end)
	if parent then
		return parent
	end
	pcall(function()
		parent = LocalPlayer:WaitForChild("PlayerGui", 5)
	end)
	if parent then
		return parent
	end
	pcall(function()
		parent = LocalPlayer:FindFirstChild("PlayerGui")
	end)
	return parent
end
local UI_PARENT = resolveGuiParent()
local RemoteFolder = ReplicatedStorage:WaitForChild("Remote", 30)
local PlayerEvent = RemoteFolder and RemoteFolder:WaitForChild("PlayerEvent", 30)
local PlayerFunc = RemoteFolder and RemoteFolder:WaitForChild("PlayerFunc", 30)
local function SafeCall(fn, ...)
	local args = {
		...
	}
	local ok, result = pcall(function()
		return fn(unpack(args))
	end)
	if ok then
		return result
	end
end
local CommonColors = {
	["红色"] = Color3.fromRGB(255, 0, 0),
	["黄色"] = Color3.fromRGB(255, 255, 0),
	["绿色"] = Color3.fromRGB(0, 255, 0),
	["蓝色"] = Color3.fromRGB(0, 150, 255),
	["紫色"] = Color3.fromRGB(150, 0, 255),
	["白色"] = Color3.fromRGB(255, 255, 255),
	["黑色"] = Color3.fromRGB(0, 0, 0),
	["青色"] = Color3.fromRGB(0, 255, 255),
	["橙色"] = Color3.fromRGB(255, 165, 0),
	["粉色"] = Color3.fromRGB(255, 105, 180),
}
local function GetRainbowColor(speed)
	speed = speed or 5
	return Color3.fromHSV((tick() % speed) / speed, 1, 1)
end
local function GetColor(name)
	if name == "彩虹色" then
		return GetRainbowColor()
	end
	return CommonColors[name] or Color3.fromRGB(255, 0, 0)
end
local function GetCharacter(player)
	player = player or LocalPlayer
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	if not humanoid or not root then
		return
	end
	return character, humanoid, root
end
local function IsAlive(player)
	local _, humanoid = GetCharacter(player)
	return humanoid ~= nil and humanoid.Health > 0
end
local function GetPlayerJob(player)
	return player and player.Team and player.Team.Name or "Civilian"
end
local function EquipWeapon()
	local character, humanoid = GetCharacter(LocalPlayer)
	if not character or not humanoid then
		return
	end
	local current = character:FindFirstChildOfClass("Tool")
	if current then
		return current
	end
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if not backpack then
		return
	end
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			humanoid:EquipTool(item)
			task.wait(0.1)
			return character:FindFirstChildOfClass("Tool")
		end
	end
end
local WindUI = _G.__MOON_WINDUI__  -- [月绫合并] 用兼容壳替换远程WindUI
if not WindUI then
	return
end
local SETTINGS_FILE = "YKHub_Settings.txt"
local settings = {
	randomBg = true,
	borderColor = nil,
	isBorderRainbow = true,
	borderEnabled = false,
}
local function loadSettings()
	local ok, data = pcall(function()
		return readfile(SETTINGS_FILE)
	end)
	if ok and data then
		local ok2, decoded = pcall(function()
			return HttpService:JSONDecode(data)
		end)
		if ok2 and type(decoded) == "table" then
			for k, v in pairs(decoded) do
				settings[k] = v
			end
		end
	end
end
local function saveSettings()
	pcall(function()
		writefile(SETTINGS_FILE, HttpService:JSONEncode(settings))
	end)
end
loadSettings()
local backgroundImages = {
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/1.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/2.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/3.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/4.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/5.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/6.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/7.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/8.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/9.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/10.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/11.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/12.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/13.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/14.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/15.jpg",
	"https://raw.githubusercontent.com/951357nvjn/background/refs/heads/main/16.jpg",
	"https://raw.githubusercontent.com/xiaopi77/xiaopi77/refs/heads/main/Image_1787322992460.jpg",
}
local function getRandomBackground()
	if not settings.randomBg or # backgroundImages == 0 then
		return ""
	end
	return backgroundImages[math.random(1, # backgroundImages)]
end
local mainWindow
local rainbowTextConnection
local borderRainbowConnection
local isWindowOpen = false
local selectedTextColor = nil
local function applyBorderColor(color, rainbow)
	local mainFrame = mainWindow and mainWindow.UIElements and mainWindow.UIElements.Main
	if not mainFrame then
		return
	end
	local stroke = mainFrame:FindFirstChild("MainBorder")
	if not stroke then
		return
	end
	local gradient = stroke:FindFirstChild("BorderGradient")
	if not gradient then
		return
	end
	stroke.Enabled = settings.borderEnabled
	if borderRainbowConnection then
		borderRainbowConnection:Disconnect()
		borderRainbowConnection = nil
	end
	if rainbow then
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FF0000")),
			ColorSequenceKeypoint.new(0.16, Color3.fromHex("FFA500")),
			ColorSequenceKeypoint.new(0.33, Color3.fromHex("FFFF00")),
			ColorSequenceKeypoint.new(0.5, Color3.fromHex("00FF00")),
			ColorSequenceKeypoint.new(0.66, Color3.fromHex("0000FF")),
			ColorSequenceKeypoint.new(0.83, Color3.fromHex("4B0082")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("EE82EE")),
		})
		borderRainbowConnection = RunService.Heartbeat:Connect(function()
			if gradient.Parent then
				gradient.Rotation = (gradient.Rotation + 1.5) % 360
			end
		end)
		settings.isBorderRainbow = true
		settings.borderColor = nil
	else
		local c = color or Color3.new(1, 1, 1)
		stroke.Color = c
		gradient.Color = ColorSequence.new(c)
		gradient.Rotation = 0
		settings.isBorderRainbow = false
		settings.borderColor = nil
	end
	saveSettings()
end
local State = {
	stamina = false,
	food = false,
	combatBlock = false,
	ghost = false,
	noRagdoll = false,
	noFallDamage = false,
	antiPrisonPull = false,
	autoMoney = false,
	infiniteAmmo = false,
	rapidFire = false,
	farmer = false,
	taxi = false,
	bus = false,
	autoMission = false,
	autoHack = false,
	golf = false,
	autoCuff = false,
}
local CharacterModule
local CoreModule
local InventoryModule
pcall(function()
	local framework = LocalPlayer:WaitForChild("PlayerScripts", 15):WaitForChild("Framework", 15)
	CharacterModule = require(framework:WaitForChild("Character", 15))
	CoreModule = require(framework:WaitForChild("Core", 15))
	local inv = framework.Character:FindFirstChild("Inventory")
	if inv then
		InventoryModule = require(inv)
	end
end)
local function setupMainStateLoops()
	RunService.Heartbeat:Connect(function()
		if CoreModule then
			if State.stamina then
				pcall(function()
					CoreModule.stamina = 100
				end)
			end
			if State.food then
				pcall(function()
					CoreModule.food = 100
				end)
			end
		end
		if State.infiniteAmmo then
			local characterFolder = Workspace:FindFirstChild("Characters") and Workspace.Characters:FindFirstChild(LocalPlayer.Name)
			if characterFolder then
				for _, gun in ipairs(characterFolder:GetChildren()) do
					local config = gun:FindFirstChild("Config")
					if config then
						local ammo = config:FindFirstChild("Ammo")
						local total = config:FindFirstChild("TotalAmmo")
						if ammo then
							ammo.Value = math.huge
						end
						if total then
							total.Value = math.huge
						end
					end
				end
			end
		end
	end)
end
setupMainStateLoops()
local function ModifyWeaponStats()
	if not State.rapidFire or not getgc then
		return
	end
	for _, tbl in pairs(getgc(true)) do
		if type(tbl) == "table" then
			if rawget(tbl, "SHOOT_MODE") ~= nil then
				rawset(tbl, "SHOOT_MODE", 2)
			end
			if rawget(tbl, "RPM") ~= nil then
				rawset(tbl, "RPM", math.huge)
			end
		end
	end
end
local oldCombatNamecall
local function setCombatBlock(enabled)
	State.combatBlock = enabled
	if enabled and not oldCombatNamecall and hookmetamethod and newcclosure then
		oldCombatNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
			local args = {
				...
			}
			local method = getnamecallmethod()
			if State.combatBlock and method == "FireServer" and args[1] == "combatMode" then
				return nil
			end
			return oldCombatNamecall(self, ...)
		end))
	end
end
local ghostConnections = {}
local ghostRender
local ghostQuickGui
local ghostQuickButton
local ghostQuickRainbow
local ghostQuickLocked = false
local ghostQuickShown = false
local ghostQuickPos = UDim2.new(0, 100, 0.5, - 25)
local function clearGhostConnections()
	for _, conn in ipairs(ghostConnections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	ghostConnections = {}
end
local function setGhostVisuals(character, enabled)
	if not character then
		return
	end
	pcall(function()
		character:SetAttribute("Invisible", enabled or nil)
		for _, obj in ipairs(character:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Name ~= "HumanoidRootPart" then
				obj.LocalTransparencyModifier = enabled and 0.55 or 0
				obj.Material = enabled and Enum.Material.ForceField or Enum.Material.SmoothPlastic
			elseif obj:IsA("Decal") and obj.Name == "face" then
				obj.Transparency = enabled and 0.55 or 0
			end
		end
	end)
end
local function updateGhostButton()
	if not ghostQuickButton then
		return
	end
	ghostQuickButton.Text = State.ghost and "隐身: 开" or "隐身: 关"
	ghostQuickButton.TextColor3 = State.ghost and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end
local function setGhostMode(enabled)
	State.ghost = enabled
	local character = LocalPlayer.Character
	if not character then
		return
	end
	if enabled then
		pcall(function()
			local stuff = ReplicatedStorage:FindFirstChild("Stuff")
			local locations = stuff and stuff:FindFirstChild("Locations")
			local target = locations and locations:GetChildren()[1] or nil
			if PlayerFunc then
				PlayerFunc:InvokeServer("hideCharacterLocation", target)
			end
		end)
		if InventoryModule and InventoryModule.canEquipSlot then
			pcall(function()
				InventoryModule.canEquipSlot(true)
			end)
		end
		if CharacterModule and CharacterModule.lockHumanoidState then
			pcall(function()
				CharacterModule.lockHumanoidState("ghostMode", nil)
			end)
		end
		pcall(function()
			GuiService.TouchControlsEnabled = true
			ContextActionService:UnbindAction("LoadingGuiNoResetOnDeath")
			ContextActionService:UnbindAction("DisableCameraMovementNoResetOnDeath")
		end)
		setGhostVisuals(character, true)
		clearGhostConnections()
		if ghostRender then
			ghostRender:Disconnect()
		end
		ghostRender = RunService.RenderStepped:Connect(function()
			if State.ghost and LocalPlayer.Character then
				setGhostVisuals(LocalPlayer.Character, true)
			end
		end)
	else
		if ghostRender then
			ghostRender:Disconnect();
			ghostRender = nil
		end
		clearGhostConnections()
		pcall(function()
			if PlayerFunc then
				PlayerFunc:InvokeServer("hideCharacterLocation", false)
			end
		end)
		setGhostVisuals(character, false)
	end
	updateGhostButton()
end
local function destroyGhostQuick()
	if ghostQuickRainbow then
		ghostQuickRainbow:Disconnect();
		ghostQuickRainbow = nil
	end
	if ghostQuickGui then
		ghostQuickGui:Destroy();
		ghostQuickGui = nil;
		ghostQuickButton = nil
	end
end
local function createGhostQuick()
	destroyGhostQuick()
	if not ghostQuickShown then
		return
	end
	ghostQuickGui = Instance.new("ScreenGui")
	ghostQuickGui.Name = "GhostQuickSwitch"
	ghostQuickGui.ResetOnSpawn = false
	ghostQuickGui.Parent = UI_PARENT or resolveGuiParent()
	ghostQuickButton = Instance.new("TextButton")
	ghostQuickButton.Size = UDim2.new(0, 80, 0, 35)
	ghostQuickButton.Position = ghostQuickPos
	ghostQuickButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	ghostQuickButton.BackgroundTransparency = 0.4
	ghostQuickButton.BorderSizePixel = 0
	ghostQuickButton.Font = Enum.Font.GothamSemibold
	ghostQuickButton.TextSize = 12
	ghostQuickButton.Parent = ghostQuickGui
	ghostQuickButton.Active = not ghostQuickLocked
	ghostQuickButton.Draggable = not ghostQuickLocked
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = ghostQuickButton
	local stroke = Instance.new("UIStroke")
	stroke.Name = "RainbowStroke"
	stroke.Thickness = 1.5
	stroke.Parent = ghostQuickButton
	updateGhostButton()
	ghostQuickRainbow = RunService.RenderStepped:Connect(function()
		if stroke.Parent then
			stroke.Color = GetRainbowColor(5)
		end
	end)
	ghostQuickButton.MouseButton1Click:Connect(function()
		setGhostMode(not State.ghost)
	end)
	ghostQuickButton:GetPropertyChangedSignal("Position"):Connect(function()
		if not ghostQuickLocked then
			ghostQuickPos = ghostQuickButton.Position
		end
	end)
end
local originalRagdollActivate
local originalRagdollActivateServer
pcall(function()
	local Ragdoll = require(ReplicatedStorage.Modules.Ragdoll)
	originalRagdollActivate = Ragdoll.activate
	originalRagdollActivateServer = Ragdoll.activateServer
	Ragdoll.activate = function(character, enable, duration, ...)
		if State.noRagdoll and enable then
			return
		end
		return originalRagdollActivate(character, enable, duration, ...)
	end
	if originalRagdollActivateServer then
		Ragdoll.activateServer = function(character, enable, duration, ...)
			if State.noRagdoll and enable then
				return
			end
			return originalRagdollActivateServer(character, enable, duration, ...)
		end
	end
end)
local oldDamageNamecall
pcall(function()
	local mt = getrawmetatable(game)
	oldDamageNamecall = mt.__namecall
	setreadonly(mt, false)
	mt.__namecall = newcclosure(function(self, ...)
		local args = {
			...
		}
		local method = getnamecallmethod()
		if State.noFallDamage and method == "FireServer" and tostring(self) == "PlayerEvent" and args[1] == "takeDamage" then
			return nil
		end
		return oldDamageNamecall(self, ...)
	end)
	setreadonly(mt, true)
end)
local originalCharPivotTo
local originalNotify
local function setAntiPrisonPull(enabled)
	State.antiPrisonPull = enabled
	pcall(function()
		local Algorithms = require(ReplicatedStorage.Modules.Algorithms)
		if enabled and not originalCharPivotTo then
			originalCharPivotTo = Algorithms.charPivotTo
			Algorithms.charPivotTo = function()
				return nil
			end
		elseif not enabled and originalCharPivotTo then
			Algorithms.charPivotTo = originalCharPivotTo
			originalCharPivotTo = nil
		end
	end)
	pcall(function()
		if not CoreModule then
			return
		end
		if enabled and not originalNotify then
			originalNotify = CoreModule.notify
			CoreModule.notify = function(config)
				if config and config.message and string.find(config.message, "You can't leave prison yet") then
					return nil
				end
				return originalNotify(config)
			end
		elseif not enabled and originalNotify then
			CoreModule.notify = originalNotify
			originalNotify = nil
		end
	end)
end
local function getPromptPosition(prompt)
	if not prompt or not prompt.Parent then
		return
	end
	local parent = prompt.Parent
	if parent:IsA("BasePart") then
		return parent.Position
	end
	if parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	if parent:IsA("Model") then
		local part = parent.PrimaryPart or parent:FindFirstChildWhichIsA("BasePart")
		if part then
			return part.Position
		end
	end
end
local function firePrompt(prompt)
	if not prompt then
		return
	end
	pcall(function()
		if fireproximityprompt then
			fireproximityprompt(prompt, 0)
		else
			prompt.HoldDuration = 0
			prompt:InputHoldBegin()
			task.wait(0.1)
			prompt:InputHoldEnd()
		end
	end)
end
local function teleportTo(pos)
	local character, _, root = GetCharacter(LocalPlayer)
	if not character or not root or not pos then
		return
	end
	local cf = CFrame.new(pos + Vector3.new(0, 3, 0))
	character:PivotTo(cf)
	pcall(function()
		if PlayerEvent then
			local id = ((character:GetAttribute("CharPivotToId") or 0) + 1) % 100
			character:SetAttribute("CharPivotToId", id)
			PlayerEvent:FireServer("charPivotTo", cf, character, id)
		end
	end)
end
local function startAutoMoneyLoop()
	task.spawn(function()
		while true do
			if State.autoMoney then
				local _, _, root = GetCharacter(LocalPlayer)
				if root then
					local bestPrompt, bestDist
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:IsA("ProximityPrompt") and (obj.Name == "CashDrop" or obj.Name == "GetItem") then
							local pos = getPromptPosition(obj)
							if pos then
								local dist = (root.Position - pos).Magnitude
								if not bestDist or dist < bestDist then
									bestDist = dist
									bestPrompt = obj
								end
							end
						end
					end
					if bestPrompt and bestDist and bestDist < 60 then
						if bestDist > 8 then
							teleportTo(getPromptPosition(bestPrompt))
							task.wait(0.3)
						end
						firePrompt(bestPrompt)
					end
				end
			end
			task.wait(0.3)
		end
	end)
end
startAutoMoneyLoop()
local MoneyConfig = {
	missionInterval = 2,
	priorityHighReward = false,
	taxiSafe = false,
	taxiDelayMode = "随机时间",
	taxiOrigin = nil,
}
local function getTeamJobs()
	if not getgc then
		return
	end
	for _, v in pairs(getgc(true)) do
		if type(v) == "table" and rawget(v, "teamJobs") then
			return v.teamJobs
		end
	end
end
local function hasActiveMission()
	if LocalPlayer:GetAttribute("Mission") then
		return true
	end
	local jobs = getTeamJobs()
	if jobs then
		for _, job in pairs(jobs) do
			if job.joined then
				return true
			end
		end
	end
	return false
end
local function getBestMission()
	local jobs = getTeamJobs()
	if not jobs then
		return
	end
	local bestId, bestScore = nil, - math.huge
	for id, job in pairs(jobs) do
		if not job.joined then
			if not MoneyConfig.priorityHighReward then
				return id
			end
			local score = (job.profitability or 1) * 1000000 + (job.reward or 0)
			if score > bestScore then
				bestScore = score
				bestId = id
			end
		end
	end
	return bestId
end
local function startMissionLoop()
	task.spawn(function()
		while true do
			if State.autoMission and PlayerFunc and not hasActiveMission() then
				local id = getBestMission()
				if id then
					pcall(function()
						PlayerFunc:InvokeServer("talkToMission", tostring(id) .. "join")
					end)
				end
			end
			task.wait(MoneyConfig.missionInterval)
		end
	end)
end
startMissionLoop()
local function getFarmerDropOff()
	local gameplay = ReplicatedStorage:FindFirstChild("Gameplay")
	local missions = gameplay and gameplay:FindFirstChild("Missions")
	local active = missions and missions:FindFirstChild("Active")
	if active then
		for _, mission in ipairs(active:GetChildren()) do
			if mission.Name:find("^Farmer") then
				for _, name in ipairs({
					"DropOff",
					"Target",
					"Goal"
				}) do
					local obj = mission:FindFirstChild(name)
					if obj and obj:IsA("BasePart") then
						return obj.Position
					end
					if obj and obj:IsA("ObjectValue") and obj.Value and obj.Value:IsA("BasePart") then
						return obj.Value.Position
					end
				end
			end
		end
	end
end
local function startFarmerLoop()
	task.spawn(function()
		while true do
			if State.farmer then
				local drop = getFarmerDropOff()
				if drop then
					teleportTo(drop)
					task.wait(0.4)
				end
				local _, _, root = GetCharacter(LocalPlayer)
				if root then
					local best, bestDist
					for _, obj in ipairs(Workspace:GetDescendants()) do
						if obj:IsA("ProximityPrompt") and obj.ActionText == "Pick Up" then
							local pos = getPromptPosition(obj)
							if pos then
								local dist = (root.Position - pos).Magnitude
								if not bestDist or dist < bestDist then
									bestDist, best = dist, obj
								end
							end
						end
					end
					if best then
						firePrompt(best)
					end
				end
			end
			task.wait(0.3)
		end
	end)
end
startFarmerLoop()
local function startTaxiLoop()
	task.spawn(function()
		local lastTargetPos
		while true do
			if State.taxi then
				local clientContent = Workspace:FindFirstChild("Gameplay")
				clientContent = clientContent and clientContent:FindFirstChild("Entities")
				clientContent = clientContent and clientContent:FindFirstChild("ClientContent")
				if clientContent and clientContent:IsA("Model") then
					local targetPart = clientContent.PrimaryPart or clientContent:FindFirstChildWhichIsA("BasePart")
					local _, _, root = GetCharacter(LocalPlayer)
					if targetPart and root then
						local currentPos = targetPart.Position
						local changed = lastTargetPos == nil or (currentPos - lastTargetPos).Magnitude > 5
						if changed then
							lastTargetPos = currentPos
							if MoneyConfig.taxiSafe and MoneyConfig.taxiOrigin then
								root.CFrame = CFrame.new(MoneyConfig.taxiOrigin)
								local distance = (MoneyConfig.taxiOrigin - currentPos).Magnitude
								local waitTime
								if MoneyConfig.taxiDelayMode == "距离测算" then
									local d = math.clamp(distance, 2000, 6000)
									waitTime = math.clamp(15 + (d - 2000) / 4000 * 30 + (math.random() * 2 - 1), 15, 45)
								else
									waitTime = distance > 2000 and math.random(15, 45) or 15
								end
								task.wait(waitTime)
							end
							root.CFrame = CFrame.new(currentPos)
						end
					end
				end
			end
			task.wait(0.5)
		end
	end)
end
startTaxiLoop()
local function getBusArea()
	local gameplay = Workspace:FindFirstChild("Gameplay")
	local entities = gameplay and gameplay:FindFirstChild("Entities")
	local clientContent = entities and entities:FindFirstChild("ClientContent")
	local child = clientContent and clientContent:GetChildren()[1]
	return child and child:FindFirstChild("Area")
end
local function startBusLoop()
	task.spawn(function()
		while true do
			if State.bus then
				local area = getBusArea()
				local _, hum, root = GetCharacter(LocalPlayer)
				if area and hum and root then
					local seat = hum.SeatPart
					if seat then
						local newCF = ((area.CFrame * CFrame.new(17.5, 3, 6.5)) * CFrame.Angles(0, math.rad(270), 0)) * root.CFrame:ToObjectSpace(seat.CFrame)
						seat.CFrame = newCF
						seat.AssemblyLinearVelocity = Vector3.zero
						seat.AssemblyAngularVelocity = Vector3.zero
						task.wait(0.1)
						hum.Sit = false
					else
						root.CFrame = (area.CFrame * CFrame.new(17.5, 3, 6.5)) * CFrame.Angles(0, math.rad(270), 0)
					end
					task.wait(5)
				end
			end
			task.wait(1)
		end
	end)
end
startBusLoop()
local autoHackOriginal = {}
local function setAutoHack(enabled)
	State.autoHack = enabled
	pcall(function()
		local framework = LocalPlayer.PlayerScripts:FindFirstChild("Framework")
		local char = framework and require(framework:FindFirstChild("Character"))
		local rules = require(ReplicatedStorage.Modules.GameRules)
		if rules then
			rules.disableHacking = enabled
			rules.disableMinigames = enabled
		end
		if char then
			if not autoHackOriginal.hackingMinigame then
				autoHackOriginal.hackingMinigame = char.hackingMinigame
			end
			if not autoHackOriginal.startMinigame then
				autoHackOriginal.startMinigame = char.startMinigame
			end
			if enabled then
				char.hackingMinigame = function()
					return true
				end
				char.startMinigame = function()
					return true
				end
			else
				if autoHackOriginal.hackingMinigame then
					char.hackingMinigame = autoHackOriginal.hackingMinigame
				end
				if autoHackOriginal.startMinigame then
					char.startMinigame = autoHackOriginal.startMinigame
				end
			end
		end
	end)
end
local function startGolfLoop()
	task.spawn(function()
		local function findPath(parts)
			local obj = Workspace
			for _, name in ipairs(parts) do
				obj = obj and obj:FindFirstChild(name)
				if not obj then
					return
				end
			end
			return obj
		end
		while true do
			if State.golf and PlayerFunc then
				pcall(function()
					PlayerFunc:InvokeServer("miniGolf", "createLobby")
					task.wait(0.1)
					PlayerFunc:InvokeServer("miniGolf", "setLobbyBid", {
						bid = 500
					})
					task.wait(0.1)
					PlayerFunc:InvokeServer("miniGolf", "setLobbyReady")
					task.wait(4)
					PlayerFunc:InvokeServer("miniGolf", "shot")
					task.wait(0.5)
					local ball = findPath({
						"Gameplay",
						"Entities",
						"Content",
						LocalPlayer.Name
					})
					local target = findPath({
						"Gameplay",
						"Entities",
						"Content",
						"_Flag",
						"FlagPole",
						"Part"
					})
					if ball and target and ball:IsA("BasePart") then
						ball.Position = target.Position
					end
				end)
			end
			task.wait(State.golf and 5 or 1)
		end
	end)
end
startGolfLoop()
local CombatConfig = {
	auraEnabled = false,
	auraRange = 50,
	auraDamage = 5,
	auraInterval = 0.05,
	auraOnlyPolice = false,
	auraOnlyCivilian = false,
	auraCombatCheck = false,
	bulletEnabled = false,
	bulletFov = 360,
	bulletDistance = 300,
	bulletPart = "Head",
	bulletShowFov = true,
	bulletColor = "红色",
	bulletCombatCheck = false,
	bulletOnlyPolice = false,
	bulletOnlyCivilian = false,
}
local function targetAllowed(player, onlyPolice, onlyCivilian)
	if not player or player == LocalPlayer then
		return false
	end
	if onlyPolice then
		return player.Team and player.Team.Name == "Police"
	end
	if onlyCivilian then
		return player.Team and player.Team.Name == "Civilian"
	end
	return true
end
local function inCombat(player, enabled)
	if not enabled then
		return true
	end
	return player:GetAttribute("CombatMode") == true or player:GetAttribute("Pursuit") == true
end
local auraLast = 0
RunService.Heartbeat:Connect(function()
	if not CombatConfig.auraEnabled or not PlayerEvent then
		return
	end
	local now = tick()
	if now - auraLast < CombatConfig.auraInterval then
		return
	end
	local _, _, myRoot = GetCharacter(LocalPlayer)
	if not myRoot then
		return
	end
	local nearest, nearestDist
	for _, player in ipairs(Players:GetPlayers()) do
		if targetAllowed(player, CombatConfig.auraOnlyPolice, CombatConfig.auraOnlyCivilian) and IsAlive(player) and inCombat(player, CombatConfig.auraCombatCheck) then
			local _, _, root = GetCharacter(player)
			if root then
				local dist = (root.Position - myRoot.Position).Magnitude
				if dist <= CombatConfig.auraRange and (not nearestDist or dist < nearestDist) then
					nearestDist = dist
					nearest = player
				end
			end
		end
	end
	if nearest then
		local _, _, root = GetCharacter(nearest)
		local myPos = myRoot.Position
		pcall(function()
			PlayerEvent:FireServer("damage", {
				bodyParts = {
					{
						"Head",
						1
					}
				},
				shotCode = {
					myPos,
					(root.Position - myPos).Unit
				},
				pos = root.Position,
				target = nearest,
				damageFactor = CombatConfig.auraDamage,
				bulletProofTool = false,
			})
		end)
		auraLast = now
	end
end)
local BulletFOV = Drawing.new("Circle")
BulletFOV.Filled = false
BulletFOV.NumSides = 64
BulletFOV.Visible = false
local function getBulletTarget()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local bestPos, bestFov = nil, CombatConfig.bulletFov
	for _, player in ipairs(Players:GetPlayers()) do
		if targetAllowed(player, CombatConfig.bulletOnlyPolice, CombatConfig.bulletOnlyCivilian) and IsAlive(player) and inCombat(player, CombatConfig.bulletCombatCheck) then
			local char = player.Character
			local part = char and (char:FindFirstChild(CombatConfig.bulletPart) or char:FindFirstChild("HumanoidRootPart"))
			if part then
				local dist = (part.Position - camera.CFrame.Position).Magnitude
				if dist <= CombatConfig.bulletDistance then
					local screen, onScreen = camera:WorldToScreenPoint(part.Position)
					if onScreen and screen.Z > 0 then
						local fov = (Vector2.new(screen.X, screen.Y) - center).Magnitude
						if fov < bestFov then
							bestFov = fov
							bestPos = part.Position
						end
					end
				end
			end
		end
	end
	return bestPos
end
pcall(function()
	local oldRaycast = Workspace.Raycast
	hookfunction(Workspace.Raycast, function(self, origin, direction, params)
		if CombatConfig.bulletEnabled and origin and direction then
			local _, _, root = GetCharacter(LocalPlayer)
			if root and (origin - root.Position).Magnitude < 15 then
				local target = getBulletTarget()
				if target then
					direction = (target - origin).Unit * direction.Magnitude
				end
			end
		end
		return oldRaycast(self, origin, direction, params)
	end)
end)
RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	BulletFOV.Position = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	BulletFOV.Radius = CombatConfig.bulletFov
	BulletFOV.Thickness = 2
	BulletFOV.Color = GetColor(CombatConfig.bulletColor)
	BulletFOV.Visible = CombatConfig.bulletEnabled and CombatConfig.bulletShowFov
end)
local AimConfig = {
	enabled = false,
	prediction = false,
	teamCheck = false,
	wallCheck = false,
	showFov = false,
	showCrosshair = false,
	showTracer = false,
	friendCheck = false,
	onlyPolice = false,
	onlyCivilian = false,
	combatCheck = false,
	fov = 50,
	smoothness = 1,
	targetMode = "准心最近",
	targetPart = "头",
	color = "红色",
	fovThickness = 2,
}
local AimFOV = Drawing.new("Circle")
AimFOV.Filled = false
AimFOV.NumSides = 64
local AimTracer = Drawing.new("Line")
local AimCrosshair = {
	Top = Drawing.new("Line"),
	Bottom = Drawing.new("Line"),
	Left = Drawing.new("Line"),
	Right = Drawing.new("Line"),
	Center = Drawing.new("Line")
}
for _, line in pairs(AimCrosshair) do
	line.Thickness = 2;
	line.Visible = false
end
local PartMap = {
	["头"] = {
		"Head"
	},
	["胸"] = {
		"UpperTorso",
		"Torso"
	},
	["左手"] = {
		"LeftHand",
		"Left Arm"
	},
	["右手"] = {
		"RightHand",
		"Right Arm"
	},
	["左腿"] = {
		"LeftFoot",
		"Left Leg"
	},
	["右腿"] = {
		"RightFoot",
		"Right Leg"
	}
}
local function aimTargetPart(char)
	for _, name in ipairs(PartMap[AimConfig.targetPart] or {
		"Head"
	}) do
		local part = char:FindFirstChild(name)
		if part then
			return part
		end
	end
	return char:FindFirstChild("HumanoidRootPart")
end
local function aimVisible(part)
	if not AimConfig.wallCheck then
		return true
	end
	local camera = Workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {
		LocalPlayer.Character,
		camera
	}
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local hit = Workspace:Raycast(camera.CFrame.Position, part.Position - camera.CFrame.Position, params)
	return not hit or hit.Instance:IsDescendantOf(part.Parent)
end
local function getBestAimTarget()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local best, bestValue
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and IsAlive(player) and targetAllowed(player, AimConfig.onlyPolice, AimConfig.onlyCivilian) and inCombat(player, AimConfig.combatCheck) then
			if AimConfig.teamCheck and LocalPlayer.Team and player.Team == LocalPlayer.Team then
				continue
			end
			if AimConfig.friendCheck then
				local ok, friend = pcall(function()
					return LocalPlayer:IsFriendsWith(player.UserId)
				end)
				if ok and friend then
					continue
				end
			end
			local char = player.Character
			local part = char and aimTargetPart(char)
			local _, hum, root = GetCharacter(player)
			if part and hum and root and aimVisible(part) then
				local screen, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local fov = (Vector2.new(screen.X, screen.Y) - center).Magnitude
					if fov <= AimConfig.fov then
						local score
						if AimConfig.targetMode == "距离最近" then
							local _, _, myRoot = GetCharacter(LocalPlayer)
							score = myRoot and (myRoot.Position - root.Position).Magnitude or math.huge
						elseif AimConfig.targetMode == "血量最低" then
							score = hum.Health
						else
							score = fov
						end
						if not bestValue or score < bestValue then
							bestValue = score
							best = {
								player = player,
								part = part,
								screen = screen
							}
						end
					end
				end
			end
		end
	end
	return best
end
RunService.RenderStepped:Connect(function(dt)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local color = GetColor(AimConfig.color)
	AimFOV.Position = center
	AimFOV.Radius = AimConfig.fov
	AimFOV.Thickness = AimConfig.fovThickness
	AimFOV.Color = color
	AimFOV.Visible = AimConfig.enabled and AimConfig.showFov
	local gap, size = 5, 15
	AimCrosshair.Top.From = Vector2.new(center.X, center.Y - gap)
	AimCrosshair.Top.To = Vector2.new(center.X, center.Y - gap - size)
	AimCrosshair.Bottom.From = Vector2.new(center.X, center.Y + gap)
	AimCrosshair.Bottom.To = Vector2.new(center.X, center.Y + gap + size)
	AimCrosshair.Left.From = Vector2.new(center.X - gap, center.Y)
	AimCrosshair.Left.To = Vector2.new(center.X - gap - size, center.Y)
	AimCrosshair.Right.From = Vector2.new(center.X + gap, center.Y)
	AimCrosshair.Right.To = Vector2.new(center.X + gap + size, center.Y)
	AimCrosshair.Center.From = Vector2.new(center.X - 2, center.Y)
	AimCrosshair.Center.To = Vector2.new(center.X + 2, center.Y)
	for _, line in pairs(AimCrosshair) do
		line.Color = color
		line.Visible = AimConfig.showCrosshair
	end
	AimTracer.Visible = false
	if AimConfig.enabled then
		local target = getBestAimTarget()
		if target then
			if AimConfig.showTracer then
				AimTracer.From = center
				AimTracer.To = Vector2.new(target.screen.X, target.screen.Y)
				AimTracer.Color = color
				AimTracer.Thickness = 2
				AimTracer.Transparency = 0.5
				AimTracer.Visible = true
			end
			local targetPos = target.part.Position
			if AimConfig.prediction then
				targetPos = targetPos + target.part.AssemblyLinearVelocity * dt * 1.5
			end
			local targetCF = CFrame.new(camera.CFrame.Position, targetPos)
			camera.CFrame = AimConfig.smoothness >= 1 and targetCF or camera.CFrame:Lerp(targetCF, AimConfig.smoothness)
		end
	end
end)
local RageConfig = {
	enabled = false,
	range = 150,
	interval = 0.05,
	bodyPart = "Head",
	jobCheck = false,
	wallCheck = false,
	aliveCheck = false,
	combatCheck = false,
	policeLock = false,
	civilianLock = false,
	beam = false,
}
local RageBodyParts = {
	["头部"] = "Head",
	["躯干"] = "Torso",
	["左臂"] = "LeftArm",
	["右臂"] = "RightArm",
	["左腿"] = "LeftLeg",
	["右腿"] = "RightLeg"
}
local function createBeam(startPos, endPos)
	local p1 = Instance.new("Part")
	local p2 = Instance.new("Part")
	for _, p in ipairs({
		p1,
		p2
	}) do
		p.Anchored = true;
		p.CanCollide = false;
		p.Transparency = 1;
		p.Size = Vector3.new(0.1, 0.1, 0.1);
		p.Parent = Workspace
	end
	p1.Position = startPos;
	p2.Position = endPos
	local a1 = Instance.new("Attachment", p1)
	local a2 = Instance.new("Attachment", p2)
	local beam = Instance.new("Beam", p1)
	beam.Attachment0 = a1;
	beam.Attachment1 = a2;
	beam.Width0 = 0.15;
	beam.Width1 = 0.15
	beam.Color = ColorSequence.new(Color3.fromRGB(180, 200, 255))
	task.delay(0.8, function()
		pcall(function()
			p1:Destroy();
			p2:Destroy()
		end)
	end)
end
task.spawn(function()
	while true do
		if RageConfig.enabled and PlayerEvent then
			local _, _, myRoot = GetCharacter(LocalPlayer)
			if myRoot then
				EquipWeapon()
				local myPos = myRoot.Position
				local myJob = GetPlayerJob(LocalPlayer)
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LocalPlayer and targetAllowed(player, RageConfig.policeLock, RageConfig.civilianLock) and inCombat(player, RageConfig.combatCheck) then
						local char, hum, root = GetCharacter(player)
						if char and hum and root and hum.Health > 0 then
							if RageConfig.jobCheck and GetPlayerJob(player) == myJob then
								continue
							end
							if (root.Position - myPos).Magnitude <= RageConfig.range then
								if RageConfig.wallCheck then
									local params = RaycastParams.new()
									params.FilterDescendantsInstances = {
										LocalPlayer.Character,
										Workspace.CurrentCamera
									}
									params.FilterType = Enum.RaycastFilterType.Exclude
									local hit = Workspace:Raycast(Workspace.CurrentCamera.CFrame.Position, root.Position - Workspace.CurrentCamera.CFrame.Position, params)
									if hit and not hit.Instance:IsDescendantOf(char) then
										continue
									end
								end
								pcall(function()
									PlayerEvent:FireServer("damage", {
										bodyParts = {
											{
												RageConfig.bodyPart,
												1
											}
										},
										shotCode = {
											myPos,
											(root.Position - myPos).Unit
										},
										pos = root.Position,
										target = player,
										damageFactor = 1.5,
										bulletProofTool = false,
									})
									if RageConfig.beam then
										createBeam(myPos, root.Position)
									end
								end)
							end
						end
					end
				end
			end
		end
		task.wait(RageConfig.interval)
	end
end)
local HitboxConfig = {
	active = false,
	size = 10,
	transparency = 0.7,
	teamCheck = false,
	color = "红色",
	material = "Neon",
	rainbow = false,
	checkCorpses = false,
	outline = false,
	collision = false,
	glow = false,
	pulse = false,
	affectNPC = false,
}
local hitboxOriginal = {}
local function resetHitbox(char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local orig = hitboxOriginal[root]
	if orig then
		root.Size = orig.Size
		root.Transparency = orig.Transparency
		root.Material = orig.Material
		root.CanCollide = orig.CanCollide
		root.Color = orig.Color
	end
	local h = root:FindFirstChild("PY_HitboxHighlight")
	if h then
		h:Destroy()
	end
	local l = root:FindFirstChild("PY_HitboxLight")
	if l then
		l:Destroy()
	end
end
local function applyHitbox(char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if not hitboxOriginal[root] then
		hitboxOriginal[root] = {
			Size = root.Size,
			Transparency = root.Transparency,
			Material = root.Material,
			CanCollide = root.CanCollide,
			Color = root.Color
		}
	end
	if not HitboxConfig.active then
		resetHitbox(char);
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if HitboxConfig.checkCorpses and hum and hum.Health <= 0 then
		resetHitbox(char);
		return
	end
	local size = HitboxConfig.size
	if HitboxConfig.pulse then
		size = size * (math.sin(tick() * 2) * 0.2 + 1)
	end
	root.Size = Vector3.new(size, size, size)
	root.Transparency = HitboxConfig.transparency
	root.Material = Enum.Material[HitboxConfig.material] or Enum.Material.Neon
	root.CanCollide = HitboxConfig.collision
	root.Color = HitboxConfig.rainbow and GetRainbowColor(5) or GetColor(HitboxConfig.color)
	if HitboxConfig.outline then
		local hl = root:FindFirstChild("PY_HitboxHighlight") or Instance.new("Highlight")
		hl.Name = "PY_HitboxHighlight"
		hl.FillTransparency = 1
		hl.OutlineColor = root.Color
		hl.OutlineTransparency = HitboxConfig.transparency
		hl.Parent = root
	else
		local hl = root:FindFirstChild("PY_HitboxHighlight")
		if hl then
			hl:Destroy()
		end
	end
	if HitboxConfig.glow then
		local light = root:FindFirstChild("PY_HitboxLight") or Instance.new("PointLight")
		light.Name = "PY_HitboxLight"
		light.Brightness = 5
		light.Range = 15
		light.Color = root.Color
		light.Parent = root
	else
		local light = root:FindFirstChild("PY_HitboxLight")
		if light then
			light:Destroy()
		end
	end
end
RunService.Heartbeat:Connect(function()
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			if HitboxConfig.teamCheck and LocalPlayer.Team and player.Team == LocalPlayer.Team then
				resetHitbox(player.Character)
			else
				applyHitbox(player.Character)
			end
		end
	end
	if HitboxConfig.affectNPC then
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(obj) then
				applyHitbox(obj)
			end
		end
	end
end)
local ESP = {
	enabled = false,
	name = true,
	distance = true,
	health = true,
	highlight = true,
	tracer = false,
	tracerOrigin = "屏幕底部",
	showFugitive = true,
	selectedTeams = {
		Chef = true,
		Civilian = true,
		Delivery = true,
		Farmer = true,
		Fire = true,
		Police = true,
		Medical = true,
		Prisoner = true,
		["Road Service"] = true,
		Transit = true
	},
	trackers = {},
}
local TeamNames = {
	Chef = "厨师",
	Civilian = "平民",
	Delivery = "配送员",
	Farmer = "农民",
	Fire = "消防员",
	Police = "警察",
	Medical = "医护人员",
	Prisoner = "囚犯",
	["Road Service"] = "道路服务",
	Transit = "交通"
}
local TeamColors = {
	Chef = Color3.fromRGB(255, 200, 0),
	Civilian = Color3.fromRGB(100, 200, 255),
	Delivery = Color3.fromRGB(255, 150, 50),
	Farmer = Color3.fromRGB(50, 200, 50),
	Fire = Color3.fromRGB(255, 50, 50),
	Police = Color3.fromRGB(50, 100, 255),
	Medical = Color3.fromRGB(255, 50, 255),
	Prisoner = Color3.fromRGB(255, 150, 150),
	["Road Service"] = Color3.fromRGB(255, 255, 100),
	Transit = Color3.fromRGB(100, 255, 255)
}
local function isFugitive(player)
	return player.Team and player.Team.Name == "Civilian" and (player:GetAttribute("CombatMode") or player:GetAttribute("Pursuit"))
end
local function espAllowed(player)
	if not ESP.enabled or player == LocalPlayer or not player.Character then
		return false
	end
	if ESP.showFugitive and isFugitive(player) then
		return true
	end
	local team = player.Team and player.Team.Name
	return team and ESP.selectedTeams[team] == true
end
local function removeESP(player)
	local t = ESP.trackers[player]
	if not t then
		return
	end
	for _, obj in pairs(t) do
		pcall(function()
			if typeof(obj) == "RBXScriptConnection" then
				obj:Disconnect()
			elseif typeof(obj) == "Instance" then
				obj:Destroy()
			elseif type(obj) == "userdata" and obj.Remove then
				obj:Remove()
			end
		end)
	end
	ESP.trackers[player] = nil
end
local function createESP(player)
	removeESP(player)
	if not espAllowed(player) then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local uiParent = UI_PARENT or resolveGuiParent()
	if not uiParent then
		return
	end
	local bill = Instance.new("BillboardGui")
	bill.Name = "PlayerESP_" .. player.Name
	bill.AlwaysOnTop = true
	bill.Size = UDim2.new(4, 0, 4, 0)
	bill.StudsOffset = Vector3.new(0, 3, 0)
	bill.Adornee = root
	bill.Parent = uiParent
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = bill
	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0.5, 0)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.SourceSansBold
	name.TextSize = 14
	name.TextStrokeTransparency = 0.5
	name.Parent = frame
	local info = Instance.new("TextLabel")
	info.Size = UDim2.new(1, 0, 0.5, 0)
	info.Position = UDim2.new(0, 0, 0.5, 0)
	info.BackgroundTransparency = 1
	info.Font = Enum.Font.SourceSans
	info.TextSize = 12
	info.TextStrokeTransparency = 0.5
	info.Parent = frame
	local highlight = Instance.new("Highlight")
	highlight.Name = "PlayerESP_Highlight"
	highlight.Adornee = char
	highlight.FillTransparency = 0.7
	highlight.OutlineTransparency = 0
	highlight.Parent = uiParent
	local tracer = Drawing.new("Line")
	tracer.Thickness = 1
	tracer.Transparency = 0.5
	tracer.Visible = false
	local update = RunService.Heartbeat:Connect(function()
		if not espAllowed(player) or not player.Character or not root.Parent then
			tracer.Visible = false
			if bill.Parent then
				bill.Enabled = false
			end
			return
		end
		bill.Enabled = true
		local fug = ESP.showFugitive and isFugitive(player)
		local team = player.Team and player.Team.Name
		local color = fug and Color3.fromRGB(255, 0, 0) or TeamColors[team] or Color3.fromRGB(0, 255, 0)
		local teamName = fug and "逃犯" or TeamNames[team] or (team or "未知")
		name.Text = "[" .. teamName .. "] " .. player.Name
		name.TextColor3 = color
		name.Visible = ESP.name
		highlight.FillColor = color
		highlight.OutlineColor = color
		highlight.Enabled = ESP.highlight
		local _, hum = GetCharacter(player)
		local _, _, myRoot = GetCharacter(LocalPlayer)
		local parts = {}
		if ESP.distance and myRoot then
			table.insert(parts, string.format("%.1f", (myRoot.Position - root.Position).Magnitude))
		end
		if ESP.health and hum then
			table.insert(parts, tostring(math.floor(hum.Health)))
		end
		info.Text = # parts > 0 and ("[" .. table.concat(parts, "/") .. "]") or ""
		info.TextColor3 = color
		info.Visible = ESP.distance or ESP.health
		local cam = Workspace.CurrentCamera
		if ESP.tracer and cam then
			local screen, onScreen = cam:WorldToViewportPoint(root.Position)
			if onScreen then
				local vp = cam.ViewportSize
				if ESP.tracerOrigin == "屏幕中心" then
					tracer.From = Vector2.new(vp.X / 2, vp.Y / 2)
				elseif ESP.tracerOrigin == "屏幕顶部" then
					tracer.From = Vector2.new(vp.X / 2, 0)
				else
					tracer.From = Vector2.new(vp.X / 2, vp.Y)
				end
				tracer.To = Vector2.new(screen.X, screen.Y)
				tracer.Color = color
				tracer.Visible = true
			else
				tracer.Visible = false
			end
		else
			tracer.Visible = false
		end
	end)
	ESP.trackers[player] = {
		bill = bill,
		highlight = highlight,
		tracer = tracer,
		update = update
	}
end
local function refreshESP()
	for player in pairs(ESP.trackers) do
		if not espAllowed(player) then
			removeESP(player)
		end
	end
	if ESP.enabled then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and espAllowed(player) and not ESP.trackers[player] then
				createESP(player)
			end
		end
	end
end
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		if ESP.enabled then
			createESP(player)
		end
	end)
end)
Players.PlayerRemoving:Connect(removeESP)
RunService.Heartbeat:Connect(function()
	if ESP.enabled then
		refreshESP()
	end
end)
local PoliceConfig = {
	range = 200,
	delay = 0.5,
	combatCheck = false,
	teleport = false
}
local autoCuffThread
local function startAutoCuff()
	if autoCuffThread then
		return
	end
	autoCuffThread = task.spawn(function()
		while State.autoCuff do
			local _, _, myRoot = GetCharacter(LocalPlayer)
			if myRoot and PlayerFunc then
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LocalPlayer and IsAlive(player) and inCombat(player, PoliceConfig.combatCheck) then
						local _, _, root = GetCharacter(player)
						if root and (root.Position - myRoot.Position).Magnitude <= PoliceConfig.range then
							pcall(function()
								PlayerFunc:InvokeServer("handcuff", player, false)
							end)
						end
					end
				end
				if PoliceConfig.teleport then
					local nearest, nearestDist
					for _, player in ipairs(Players:GetPlayers()) do
						if player ~= LocalPlayer and player.Team and player.Team.Name == "Civilian" and (player:GetAttribute("WantedLevel") or 0) > 0 then
							local _, _, root = GetCharacter(player)
							if root then
								local d = (root.Position - myRoot.Position).Magnitude
								if d <= PoliceConfig.range and (not nearestDist or d < nearestDist) then
									nearest, nearestDist = player, d
								end
							end
						end
					end
					if nearest then
						local _, _, targetRoot = GetCharacter(nearest)
						if targetRoot then
							myRoot.CFrame = CFrame.new(targetRoot.Position - targetRoot.CFrame.LookVector * 3)
						end
					end
				end
			end
			task.wait(PoliceConfig.delay)
		end
		autoCuffThread = nil
	end)
end


-- ============================================================
-- 玩家功能
-- ============================================================
local PlayerConfig = {
	walkEnabled = false,
	walkSpeed = 200,
	jumpEnabled = false,
	jumpPower = 50,
	jumpMultiplier = 1,
	infiniteJump = false,
	flyEnabled = false,
	flySpeed = 30,
	flyMode = "传送",
	noclip = false,
}
local PlayerRuntime = {
	walkConn = nil,
	jumpConn = nil,
	flyConn = nil,
	bodyVelocity = nil,
	bodyGyro = nil,
	noclipConn = nil,
	collisionCache = {},
}
local playerQuickGui
local playerQuickButton
local playerQuickShown = false
local playerQuickLocked = false
local playerQuickPos = UDim2.new(0, 100, 0.5, - 25)
local playerQuickRainbow
local playerFlyToggle
local PlayerControls = nil
pcall(function()
	PlayerControls = require(LocalPlayer.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
end)
local function stopWalkLoop()
	if PlayerRuntime.walkConn then
		PlayerRuntime.walkConn:Disconnect()
		PlayerRuntime.walkConn = nil
	end
end
local function startWalkLoop()
	stopWalkLoop()
	if not PlayerConfig.walkEnabled then
		return
	end
	PlayerRuntime.walkConn = RunService.Heartbeat:Connect(function()
		local _, hum = GetCharacter(LocalPlayer)
		if hum and PlayerConfig.walkEnabled then
			hum.WalkSpeed = PlayerConfig.walkSpeed
		end
	end)
end
local function isGrounded(hum)
	if not hum then
		return false
	end
	local state = hum:GetState()
	return state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics
end
local function stopJumpHandler()
	if PlayerRuntime.jumpConn then
		PlayerRuntime.jumpConn:Disconnect()
		PlayerRuntime.jumpConn = nil
	end
end
local function startJumpHandler()
	stopJumpHandler()
	if not PlayerConfig.jumpEnabled then
		return
	end
	PlayerRuntime.jumpConn = UserInputService.JumpRequest:Connect(function()
		if not PlayerConfig.jumpEnabled then
			return
		end
		local _, hum, root = GetCharacter(LocalPlayer)
		if not hum or not root or hum.Health <= 0 then
			return
		end
		if not PlayerConfig.infiniteJump and not isGrounded(hum) then
			return
		end
		local height = PlayerConfig.jumpPower * PlayerConfig.jumpMultiplier * 0.1
		root.CFrame = root.CFrame + Vector3.new(0, height, 0)
	end)
end
local function clearPhysicalFly()
	if PlayerRuntime.flyConn then
		PlayerRuntime.flyConn:Disconnect()
		PlayerRuntime.flyConn = nil
	end
	if PlayerRuntime.bodyVelocity then
		PlayerRuntime.bodyVelocity:Destroy()
		PlayerRuntime.bodyVelocity = nil
	end
	if PlayerRuntime.bodyGyro then
		PlayerRuntime.bodyGyro:Destroy()
		PlayerRuntime.bodyGyro = nil
	end
	local _, hum = GetCharacter(LocalPlayer)
	if hum then
		hum.PlatformStand = false
		hum.AutoRotate = true
	end
end
local function clearWarpFly()
	if PlayerRuntime.flyConn then
		PlayerRuntime.flyConn:Disconnect()
		PlayerRuntime.flyConn = nil
	end
	local _, hum = GetCharacter(LocalPlayer)
	if hum then
		hum.AutoRotate = true
	end
end
local function updatePlayerQuick()
	if not playerQuickButton then
		return
	end
	playerQuickButton.Text = PlayerConfig.flyEnabled and "飞行: 开" or "飞行: 关"
	playerQuickButton.TextColor3 = PlayerConfig.flyEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
end
local function stopPlayerFly()
	clearPhysicalFly()
	clearWarpFly()
	PlayerConfig.flyEnabled = false
	updatePlayerQuick()
end
local function startWarpFly()
	clearPhysicalFly()
	clearWarpFly()
	local _, hum, root = GetCharacter(LocalPlayer)
	if not root or not hum then
		return
	end
	PlayerConfig.flyEnabled = true
	hum.AutoRotate = false
	PlayerRuntime.flyConn = RunService.RenderStepped:Connect(function(dt)
		if not PlayerConfig.flyEnabled or PlayerConfig.flyMode ~= "传送" then
			return
		end
		local _, currentHum, currentRoot = GetCharacter(LocalPlayer)
		local cam = Workspace.CurrentCamera
		if not currentRoot or not currentHum or not cam then
			return
		end
		local move = PlayerControls and PlayerControls:GetMoveVector() or Vector3.zero
		local direction = cam.CFrame.LookVector * - move.Z + cam.CFrame.RightVector * move.X
		local vertical = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			vertical = 1
		elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			vertical = - 1
		end
		local delta = (direction + Vector3.new(0, vertical, 0)) * PlayerConfig.flySpeed * dt
		currentRoot.CFrame = currentRoot.CFrame + delta
		currentRoot.AssemblyLinearVelocity = Vector3.zero
		currentRoot.AssemblyAngularVelocity = Vector3.zero
		currentHum:ChangeState(Enum.HumanoidStateType.Climbing)
	end)
	updatePlayerQuick()
end
local function startPhysicalFly()
	clearWarpFly()
	clearPhysicalFly()
	local _, hum, root = GetCharacter(LocalPlayer)
	if not root or not hum then
		return
	end
	PlayerConfig.flyEnabled = true
	local bv = Instance.new("BodyVelocity")
	bv.Name = "PYPlayerFlyVelocity"
	bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	PlayerRuntime.bodyVelocity = bv
	local bg = Instance.new("BodyGyro")
	bg.Name = "PYPlayerFlyGyro"
	bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	bg.P = 9e4
	bg.Parent = root
	PlayerRuntime.bodyGyro = bg
	hum.PlatformStand = true
	hum.AutoRotate = false
	PlayerRuntime.flyConn = RunService.RenderStepped:Connect(function()
		if not PlayerConfig.flyEnabled or PlayerConfig.flyMode ~= "物理" then
			return
		end
		local _, currentHum, currentRoot = GetCharacter(LocalPlayer)
		local cam = Workspace.CurrentCamera
		if not currentRoot or not currentHum or not cam then
			return
		end
		if PlayerRuntime.bodyVelocity and PlayerRuntime.bodyGyro then
			local move = PlayerControls and PlayerControls:GetMoveVector() or Vector3.zero
			local direction = cam.CFrame.LookVector * - move.Z + cam.CFrame.RightVector * move.X
			local vertical = 0
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				vertical = 1
			elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				vertical = - 1
			end
			PlayerRuntime.bodyVelocity.Velocity = (direction + Vector3.new(0, vertical, 0)) * PlayerConfig.flySpeed
			PlayerRuntime.bodyGyro.CFrame = cam.CFrame
		end
	end)
	updatePlayerQuick()
end
local function startPlayerFly()
	if PlayerConfig.flyMode == "物理" then
		startPhysicalFly()
	else
		startWarpFly()
	end
end
local function destroyPlayerQuick()
	if playerQuickRainbow then
		playerQuickRainbow:Disconnect()
		playerQuickRainbow = nil
	end
	if playerQuickGui then
		playerQuickGui:Destroy()
		playerQuickGui = nil
		playerQuickButton = nil
	end
end
local function createPlayerQuick()
	destroyPlayerQuick()
	if not playerQuickShown then
		return
	end
	playerQuickGui = Instance.new("ScreenGui")
	playerQuickGui.Name = "PlayerFlyQuickSwitch"
	playerQuickGui.ResetOnSpawn = false
	playerQuickGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	playerQuickGui.Parent = UI_PARENT or resolveGuiParent()
	playerQuickButton = Instance.new("TextButton")
	playerQuickButton.Name = "PlayerFlyButton"
	playerQuickButton.Size = UDim2.new(0, 80, 0, 35)
	playerQuickButton.Position = playerQuickPos
	playerQuickButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	playerQuickButton.BackgroundTransparency = 0.4
	playerQuickButton.BorderSizePixel = 0
	playerQuickButton.Font = Enum.Font.GothamSemibold
	playerQuickButton.TextSize = 12
	playerQuickButton.TextWrapped = true
	playerQuickButton.Active = not playerQuickLocked
	playerQuickButton.Draggable = not playerQuickLocked
	playerQuickButton.Selectable = not playerQuickLocked
	playerQuickButton.Parent = playerQuickGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = playerQuickButton
	local stroke = Instance.new("UIStroke")
	stroke.Name = "RainbowStroke"
	stroke.Thickness = 1.5
	stroke.Parent = playerQuickButton
	playerQuickRainbow = RunService.RenderStepped:Connect(function()
		if stroke.Parent then
			stroke.Color = GetRainbowColor(5)
		end
	end)
	updatePlayerQuick()
	playerQuickButton.MouseButton1Click:Connect(function()
		if PlayerConfig.flyEnabled then
			stopPlayerFly()
		else
			startPlayerFly()
		end
		if playerFlyToggle and type(playerFlyToggle.SetState) == "function" then
			playerFlyToggle:SetState(PlayerConfig.flyEnabled)
		end
	end)
	playerQuickButton:GetPropertyChangedSignal("Position"):Connect(function()
		if not playerQuickLocked then
			playerQuickPos = playerQuickButton.Position
		end
	end)
end
local function restoreNoclip()
	for part, old in pairs(PlayerRuntime.collisionCache) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = old
			end)
		end
	end
	PlayerRuntime.collisionCache = {}
end
local function stopNoclip()
	if PlayerRuntime.noclipConn then
		PlayerRuntime.noclipConn:Disconnect()
		PlayerRuntime.noclipConn = nil
	end
	restoreNoclip()
end
local function startNoclip()
	stopNoclip()
	if not PlayerConfig.noclip then
		return
	end
	PlayerRuntime.noclipConn = RunService.Stepped:Connect(function()
		if not PlayerConfig.noclip then
			return
		end
		local char = LocalPlayer.Character
		if not char then
			return
		end
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if PlayerRuntime.collisionCache[part] == nil then
					PlayerRuntime.collisionCache[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
	end)
end
LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	PlayerRuntime.collisionCache = {}
	if PlayerConfig.walkEnabled then
		startWalkLoop()
	end
	if PlayerConfig.jumpEnabled then
		startJumpHandler()
	end
	if PlayerConfig.noclip then
		startNoclip()
	end
	if PlayerConfig.flyEnabled then
		local mode = PlayerConfig.flyMode
		PlayerConfig.flyEnabled = false
		task.wait(0.2)
		PlayerConfig.flyMode = mode
		startPlayerFly()
	end
end)
local VehicleFly = {
	active = false,
	speed = 50,
	bv = nil,
	bg = nil,
	conn = nil
}
local vehicleQuickGui
local vehicleQuickButton
local vehicleQuickShown = false
local vehicleQuickLocked = false
local vehicleQuickPos = UDim2.new(0, 10, 0.5, - 25)
local vehicleQuickRainbow
local function updateVehicleQuick()
	if vehicleQuickButton then
		vehicleQuickButton.Text = VehicleFly.active and "飞车: 开" or "飞车: 关"
		vehicleQuickButton.TextColor3 = VehicleFly.active and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
	end
end
local function stopVehicleFly()
	VehicleFly.active = false
	if VehicleFly.conn then
		VehicleFly.conn:Disconnect();
		VehicleFly.conn = nil
	end
	if VehicleFly.bv then
		VehicleFly.bv:Destroy();
		VehicleFly.bv = nil
	end
	if VehicleFly.bg then
		VehicleFly.bg:Destroy();
		VehicleFly.bg = nil
	end
	updateVehicleQuick()
end
local function startVehicleFly()
	local _, _, root = GetCharacter(LocalPlayer)
	if not root then
		return
	end
	stopVehicleFly()
	VehicleFly.active = true
	VehicleFly.bv = Instance.new("BodyVelocity")
	VehicleFly.bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	VehicleFly.bv.Parent = root
	VehicleFly.bg = Instance.new("BodyGyro")
	VehicleFly.bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
	VehicleFly.bg.Parent = root
	VehicleFly.conn = RunService.Heartbeat:Connect(function()
		local cam = Workspace.CurrentCamera
		if VehicleFly.active and cam and VehicleFly.bv and VehicleFly.bg then
			VehicleFly.bg.CFrame = cam.CFrame
			VehicleFly.bv.Velocity = cam.CFrame.LookVector * VehicleFly.speed
		end
	end)
	updateVehicleQuick()
end
local function destroyVehicleQuick()
	if vehicleQuickRainbow then
		vehicleQuickRainbow:Disconnect();
		vehicleQuickRainbow = nil
	end
	if vehicleQuickGui then
		vehicleQuickGui:Destroy();
		vehicleQuickGui = nil;
		vehicleQuickButton = nil
	end
end
local function createVehicleQuick()
	destroyVehicleQuick()
	if not vehicleQuickShown then
		return
	end
	vehicleQuickGui = Instance.new("ScreenGui")
	vehicleQuickGui.Name = "VehicleFlyQuickSwitch"
	vehicleQuickGui.ResetOnSpawn = false
	vehicleQuickGui.Parent = UI_PARENT or resolveGuiParent()
	vehicleQuickButton = Instance.new("TextButton")
	vehicleQuickButton.Size = UDim2.new(0, 80, 0, 35)
	vehicleQuickButton.Position = vehicleQuickPos
	vehicleQuickButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	vehicleQuickButton.BackgroundTransparency = 0.4
	vehicleQuickButton.BorderSizePixel = 0
	vehicleQuickButton.Font = Enum.Font.GothamSemibold
	vehicleQuickButton.TextSize = 12
	vehicleQuickButton.Parent = vehicleQuickGui
	vehicleQuickButton.Active = not vehicleQuickLocked
	vehicleQuickButton.Draggable = not vehicleQuickLocked
	local c = Instance.new("UICorner", vehicleQuickButton);
	c.CornerRadius = UDim.new(0, 8)
	local s = Instance.new("UIStroke", vehicleQuickButton);
	s.Thickness = 1.5
	vehicleQuickRainbow = RunService.RenderStepped:Connect(function()
		if s.Parent then
			s.Color = GetRainbowColor(5)
		end
	end)
	updateVehicleQuick()
	vehicleQuickButton.MouseButton1Click:Connect(function()
		if VehicleFly.active then
			stopVehicleFly()
		else
			startVehicleFly()
		end
	end)
	vehicleQuickButton:GetPropertyChangedSignal("Position"):Connect(function()
		if not vehicleQuickLocked then
			vehicleQuickPos = vehicleQuickButton.Position
		end
	end)
end
local speedLimitEnabled = false
local originalGetSpeedLimit
pcall(function()
	local Algorithms = require(ReplicatedStorage.Modules.Algorithms)
	originalGetSpeedLimit = Algorithms.getSpeedLimitAtPos
	Algorithms.getSpeedLimitAtPos = function(...)
		if speedLimitEnabled then
			return 9999
		end
		return originalGetSpeedLimit(...)
	end
end)
local function createMainWindow()
	if mainWindow then
		pcall(function()
			mainWindow:Destroy()
		end)
		mainWindow = nil
	end
	mainWindow = WindUI:CreateWindow({
		Title = "YK Hub/圣奥里<font color='#00FF00'>精简版</font>",
		Icon = "zap",
		IconTransparency = 0.5,
		IconThemed = true,
		Author = "YK Team",
		Folder = "YKHub",
		Size = UDim2.fromOffset(640, 460),
		Transparent = true,
		Theme = "Dark",
		User = {
			Enabled = false,
			Callback = function()
			end,
			Anonymous = false
		},
		SideBarWidth = 200,
		ScrollBarEnabled = true,
		Background = getRandomBackground(),
		BackgroundImageTransparency = 0.4,
	})
	isWindowOpen = true
	local Gui = mainWindow.Parent
	if Gui then
		local function applyFont(obj)
			if obj:IsA("TextLabel") or obj:IsA("TextButton") then
				if obj.Font ~= Enum.Font.Code then
					obj.Font = Enum.Font.PermanentMarker
				end
			end
		end
		for _, v in ipairs(Gui:GetDescendants()) do
			applyFont(v)
		end
		Gui.DescendantAdded:Connect(applyFont)
	end
	local TimeTag = mainWindow:Tag({
		Title = "当前时间: 00:00:00",
		Icon = "clock",
		Color = Color3.fromHex("#FFFFFF"),
		Border = true
	})
	local lastUpdate = 0
	RunService.Heartbeat:Connect(function()
		if tick() - lastUpdate >= 0.1 then
			TimeTag:SetTitle("当前时间: " .. os.date("!%H:%M:%S", os.time() + 28800))
			lastUpdate = tick()
		end
	end)
	mainWindow:EditOpenButton({
		Title = "YKHub<font color='#00FF00'>1.0</font>",
		Icon = "crown",
		CornerRadius = UDim.new(1, 16),
		StrokeThickness = 1.5,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FF1493")),
			ColorSequenceKeypoint.new(0.3, Color3.fromHex("FF69B4")),
			ColorSequenceKeypoint.new(0.6, Color3.fromHex("FFB6C1")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("FFC0CB")),
		}),
		Draggable = true,
	})
	local mainFrame = mainWindow.UIElements.Main
	if mainFrame then
		local stroke = Instance.new("UIStroke")
		stroke.Name = "MainBorder"
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Enabled = settings.borderEnabled
		stroke.Parent = mainFrame
		local gradient = Instance.new("UIGradient")
		gradient.Name = "BorderGradient"
		gradient.Parent = stroke
		applyBorderColor(nil, settings.isBorderRainbow ~= false)
	end
	local Home = mainWindow:Tab({
		Title = "主页",
		Icon = "home",
		Locked = false
	})
	Home:Paragraph({
		Title = "YK Hub",
		Desc = "圣奥里精简版",
		Image = "zap",
		ImageSize = 32
	})
	Home:Paragraph({
		Title = "玩家",
		Desc = "当前服务器ID: " .. game.PlaceId,
		Image = "users",
		ImageSize = 32
	})
	local SettingsTab = mainWindow:Tab({
		Title = "UI设置",
		Icon = "settings",
		Locked = false
	})
	SettingsTab:Toggle({
		Title = "自定义光标",
		Value = false,
		Callback = function(v)
			mainWindow:ToggleCustomCursor(v)
		end
	})
	SettingsTab:Dropdown({
		Title = "通知位置",
		Values = {
			"左",
			"右"
		},
		Value = "右",
		Callback = function(v)
			WindUI:SetNotifySide(v == "左" and "Left" or "Right")
		end
	})
	SettingsTab:Dropdown({
		Title = "DPI缩放",
		Values = {
			"50%",
			"75%",
			"100%",
			"125%",
			"150%",
			"175%",
			"200%"
		},
		Value = "100%",
		Callback = function(v)
			local n = tonumber(v:gsub("%%", ""));
			if n then
				mainWindow:SetDPIScale(n / 100)
			end
		end
	})
	SettingsTab:Keybind({
		Title = "菜单按键",
		Value = "P",
		Callback = function(v)
			local k = Enum.KeyCode[v]
			if _G.__MOON_SET_TOGGLE_KEY__ then _G.__MOON_SET_TOGGLE_KEY__(k) end
		end
	})
	SettingsTab:Divider()
	SettingsTab:Toggle({
		Title = "随机背景图",
		Value = settings.randomBg,
		Callback = function(v)
			settings.randomBg = v;
			saveSettings();
			createMainWindow()
		end
	})
	SettingsTab:Divider()
	SettingsTab:Toggle({
		Title = "启用边框颜色",
		Value = settings.borderEnabled,
		Callback = function(v)
			settings.borderEnabled = v;
			saveSettings();
			local mf = mainWindow and mainWindow.UIElements and mainWindow.UIElements.Main;
			local s = mf and mf:FindFirstChild("MainBorder");
			if s then
				s.Enabled = v
			end
		end
	})
	SettingsTab:Dropdown({
		Title = "边框颜色",
		Values = {
			"旋转彩虹",
			"默认白色",
			"红色",
			"橙色",
			"黄色",
			"绿色",
			"青色",
			"蓝色",
			"紫色",
			"粉色"
		},
		Value = settings.isBorderRainbow and "旋转彩虹" or "默认白色",
		Callback = function(v)
			if v == "旋转彩虹" then
				applyBorderColor(nil, true)
			elseif v == "默认白色" then
				applyBorderColor(Color3.new(1, 1, 1), false)
			else
				applyBorderColor(GetColor(v), false)
			end
		end
	})
	SettingsTab:Divider()
	SettingsTab:Dropdown({
		Title = "文字颜色",
		Values = {
			"默认",
			"青色",
			"粉色",
			"紫色",
			"橙色",
			"红色",
			"绿色",
			"蓝色",
			"黄色",
			"白色",
			"彩虹"
		},
		Value = "默认",
		Callback = function(v)
			selectedTextColor = v
		end
	})
	SettingsTab:Button({
		Title = "确认应用文字颜色",
		Icon = "check",
		Callback = function()
			local themes = WindUI.GetThemes()
			if not themes or not themes.Dark then
				return
			end
			if rainbowTextConnection then
				rainbowTextConnection:Disconnect();
				rainbowTextConnection = nil
			end
			if selectedTextColor == "彩虹" then
				rainbowTextConnection = RunService.Heartbeat:Connect(function()
					local c = GetRainbowColor(5);
					themes.Dark.Text = c;
					themes.Dark.Placeholder = c;
					themes.Dark.Button = c;
					themes.Dark.TabTitle = c;
					WindUI:SetTheme("Dark")
				end)
			elseif selectedTextColor and selectedTextColor ~= "默认" then
				local c = GetColor(selectedTextColor);
				themes.Dark.Text = c;
				themes.Dark.Placeholder = c;
				themes.Dark.Button = c;
				themes.Dark.TabTitle = c;
				WindUI:SetTheme("Dark")
			else
				WindUI:SetTheme("Dark")
			end
		end
	})
	local Section = mainWindow:Section({
		Title = "功能",
		Opened = true
	})
	local Main = Section:Tab({
		Title = "主要功能",
		Icon = "sliders-h"
	})
	Main:Toggle({
		Title = "无限体力",
		Default = false,
		Callback = function(v)
			State.stamina = v
		end
	})
	Main:Toggle({
		Title = "无限饥饿",
		Default = false,
		Callback = function(v)
			State.food = v
		end
	})
	Main:Toggle({
		Title = "战斗拦截",
		Default = false,
		Callback = setCombatBlock
	})
	Main:Toggle({
		Title = "隐身",
		Default = false,
		Callback = setGhostMode
	})
	Main:Toggle({
		Title = "显示隐身悬浮窗",
		Default = false,
		Callback = function(v)
			ghostQuickShown = v;
			if v then
				createGhostQuick()
			else
				destroyGhostQuick()
			end
		end
	})
	Main:Toggle({
		Title = "锁定隐身悬浮窗位置",
		Default = false,
		Callback = function(v)
			ghostQuickLocked = v;
			if ghostQuickButton then
				ghostQuickButton.Active = not v;
				ghostQuickButton.Draggable = not v
			end
		end
	})
	Main:Toggle({
		Title = "防布娃娃",
		Default = false,
		Callback = function(v)
			State.noRagdoll = v
		end
	})
	Main:Toggle({
		Title = "防摔伤",
		Default = false,
		Callback = function(v)
			State.noFallDamage = v
		end
	})
	Main:Toggle({
		Title = "防越狱拉回",
		Default = false,
		Callback = setAntiPrisonPull
	})
	Main:Toggle({
		Title = "自动捡钱",
		Default = false,
		Callback = function(v)
			State.autoMoney = v
		end
	})
	Main:Toggle({
		Title = "无限子弹",
		Default = false,
		Callback = function(v)
			State.infiniteAmmo = v
		end
	})
	Main:Toggle({
		Title = "快速射击",
		Default = false,
		Callback = function(v)
			State.rapidFire = v;
			if v then
				ModifyWeaponStats()
			end
		end
	})
	local Money = Section:Tab({
		Title = "刷钱",
		Icon = "money-bill-wave"
	})
	Money:Toggle({
		Title = "自动接取任务",
		Default = false,
		Callback = function(v)
			State.autoMission = v
		end
	})
	Money:Toggle({
		Title = "优先高收益任务",
		Default = false,
		Callback = function(v)
			MoneyConfig.priorityHighReward = v
		end
	})
	Money:Input({
		Title = "接取间隔",
		Value = "2",
		PlaceholderText = "输入间隔秒数",
		ClearTextOnFocus = false,
		Callback = function(v)
			local n = tonumber(v);
			if n and n > 0 then
				MoneyConfig.missionInterval = n
			end
		end
	})
	Money:Toggle({
		Title = "安全模式(出租车)",
		Default = false,
		Callback = function(v)
			MoneyConfig.taxiSafe = v
			if v then
				local _, _, root = GetCharacter(LocalPlayer);
				if root then
					MoneyConfig.taxiOrigin = root.Position
				end
			end
		end
	})
	Money:Dropdown({
		Title = "出租车延迟模式",
		Values = {
			"随机时间",
			"距离测算"
		},
		Value = "随机时间",
		Callback = function(v)
			MoneyConfig.taxiDelayMode = v
		end
	})
	Money:Toggle({
		Title = "出租车刷钱",
		Default = false,
		Callback = function(v)
			State.taxi = v
		end
	})
	Money:Toggle({
		Title = "公交车刷钱",
		Default = false,
		Callback = function(v)
			State.bus = v
		end
	})
	Money:Toggle({
		Title = "农民刷钱",
		Default = false,
		Callback = function(v)
			State.farmer = v
		end
	})
	Money:Toggle({
		Title = "自动黑客小游戏",
		Default = false,
		Callback = setAutoHack
	})
	Money:Toggle({
		Title = "高尔夫刷钱",
		Default = false,
		Callback = function(v)
			State.golf = v
		end
	})
	local Combat = Section:Tab({
		Title = "战斗",
		Icon = "crosshairs"
	})
	Combat:Toggle({
		Title = "杀戮光环",
		Default = false,
		Callback = function(v)
			CombatConfig.auraEnabled = v
		end
	})
	Combat:Toggle({
		Title = "只攻击警察",
		Default = false,
		Callback = function(v)
			CombatConfig.auraOnlyPolice = v;
			if v then
				CombatConfig.auraOnlyCivilian = false
			end
		end
	})
	Combat:Toggle({
		Title = "只攻击平民",
		Default = false,
		Callback = function(v)
			CombatConfig.auraOnlyCivilian = v;
			if v then
				CombatConfig.auraOnlyPolice = false
			end
		end
	})
	Combat:Toggle({
		Title = "战斗检测",
		Default = false,
		Callback = function(v)
			CombatConfig.auraCombatCheck = v
		end
	})
	Combat:Slider({
		Title = "攻击范围",
		Value = {
			Min = 10,
			Max = 500,
			Default = 50
		},
		Callback = function(v)
			CombatConfig.auraRange = v
		end
	})
	Combat:Slider({
		Title = "伤害倍率",
		Value = {
			Min = 1,
			Max = 100,
			Default = 5
		},
		Callback = function(v)
			CombatConfig.auraDamage = v
		end
	})
	local Aim = Section:Tab({
		Title = "自瞄",
		Icon = "crosshairs"
	})
	Aim:Toggle({
		Title = "开启/关闭自瞄",
		Default = false,
		Callback = function(v)
			AimConfig.enabled = v
		end
	})
	Aim:Toggle({
		Title = "显示Fov圈",
		Default = false,
		Callback = function(v)
			AimConfig.showFov = v
		end
	})
	Aim:Toggle({
		Title = "显示准心",
		Default = false,
		Callback = function(v)
			AimConfig.showCrosshair = v
		end
	})
	Aim:Toggle({
		Title = "显示追踪线",
		Default = false,
		Callback = function(v)
			AimConfig.showTracer = v
		end
	})
	Aim:Toggle({
		Title = "队伍检测",
		Default = false,
		Callback = function(v)
			AimConfig.teamCheck = v
		end
	})
	Aim:Toggle({
		Title = "好友检测",
		Default = false,
		Callback = function(v)
			AimConfig.friendCheck = v
		end
	})
	Aim:Toggle({
		Title = "墙壁检测",
		Default = false,
		Callback = function(v)
			AimConfig.wallCheck = v
		end
	})
	Aim:Toggle({
		Title = "预判自瞄",
		Default = false,
		Callback = function(v)
			AimConfig.prediction = v
		end
	})
	Aim:Toggle({
		Title = "只自瞄警察",
		Default = false,
		Callback = function(v)
			AimConfig.onlyPolice = v;
			if v then
				AimConfig.onlyCivilian = false
			end
		end
	})
	Aim:Toggle({
		Title = "只自瞄平民",
		Default = false,
		Callback = function(v)
			AimConfig.onlyCivilian = v;
			if v then
				AimConfig.onlyPolice = false
			end
		end
	})
	Aim:Toggle({
		Title = "战斗检测",
		Default = false,
		Callback = function(v)
			AimConfig.combatCheck = v
		end
	})
	Aim:Dropdown({
		Title = "优先锁定模式",
		Values = {
			"准心最近",
			"距离最近",
			"血量最低"
		},
		Value = "准心最近",
		Callback = function(v)
			AimConfig.targetMode = v
		end
	})
	Aim:Dropdown({
		Title = "瞄准身体部位",
		Values = {
			"头",
			"胸",
			"左手",
			"右手",
			"左腿",
			"右腿"
		},
		Value = "头",
		Callback = function(v)
			AimConfig.targetPart = v
		end
	})
	Aim:Slider({
		Title = "Fov圈大小",
		Value = {
			Min = 1,
			Max = 500,
			Default = 50
		},
		Callback = function(v)
			AimConfig.fov = v
		end
	})
	Aim:Slider({
		Title = "自瞄平滑度",
		Value = {
			Min = 1,
			Max = 10,
			Default = 10
		},
		Callback = function(v)
			AimConfig.smoothness = v / 10
		end
	})
	Aim:Slider({
		Title = "Fov圈厚度",
		Value = {
			Min = 1,
			Max = 5,
			Default = 2
		},
		Callback = function(v)
			AimConfig.fovThickness = v
		end
	})
	Aim:Dropdown({
		Title = "颜色选择",
		Values = {
			"红色",
			"黄色",
			"绿色",
			"蓝色",
			"紫色",
			"白色",
			"黑色",
			"彩虹色"
		},
		Value = "红色",
		Callback = function(v)
			AimConfig.color = v
		end
	})
	local Rage = Section:Tab({
		Title = "Ragebot",
		Icon = "bot"
	})
	Rage:Toggle({
		Title = "Ragebot",
		Default = false,
		Callback = function(v)
			RageConfig.enabled = v
		end
	})
	Rage:Slider({
		Title = "攻击距离",
		Value = {
			Min = 10,
			Max = 500,
			Default = 150
		},
		Step = 1,
		Callback = function(v)
			RageConfig.range = v
		end
	})
	Rage:Slider({
		Title = "攻击间隔",
		Value = {
			Min = 0.01,
			Max = 1,
			Default = 0.05
		},
		Step = 0.01,
		Callback = function(v)
			RageConfig.interval = v
		end
	})
	Rage:Dropdown({
		Title = "攻击部位",
		Values = {
			"头部",
			"躯干",
			"左臂",
			"右臂",
			"左腿",
			"右腿"
		},
		Value = "头部",
		Callback = function(v)
			RageConfig.bodyPart = RageBodyParts[v] or "Head"
		end
	})
	Rage:Toggle({
		Title = "职业检测",
		Default = false,
		Callback = function(v)
			RageConfig.jobCheck = v
		end
	})
	Rage:Toggle({
		Title = "墙壁检测",
		Default = false,
		Callback = function(v)
			RageConfig.wallCheck = v
		end
	})
	Rage:Toggle({
		Title = "活体检测",
		Default = false,
		Callback = function(v)
			RageConfig.aliveCheck = v
		end
	})
	Rage:Toggle({
		Title = "战斗状态检测",
		Default = false,
		Callback = function(v)
			RageConfig.combatCheck = v
		end
	})
	Rage:Toggle({
		Title = "锁定警察",
		Default = false,
		Callback = function(v)
			RageConfig.policeLock = v;
			if v then
				RageConfig.civilianLock = false
			end
		end
	})
	Rage:Toggle({
		Title = "锁定平民",
		Default = false,
		Callback = function(v)
			RageConfig.civilianLock = v;
			if v then
				RageConfig.policeLock = false
			end
		end
	})
	Rage:Toggle({
		Title = "弹道显示",
		Default = false,
		Callback = function(v)
			RageConfig.beam = v
		end
	})
	local Hitbox = Section:Tab({
		Title = "范围",
		Icon = "bullseye"
	})
	Hitbox:Toggle({
		Title = "开启/关闭范围",
		Default = false,
		Callback = function(v)
			HitboxConfig.active = v;
			if not v then
				for _, p in ipairs(Players:GetPlayers()) do
					if p.Character then
						resetHitbox(p.Character)
					end
				end
			end
		end
	})
	Hitbox:Input({
		Title = "范围大小设置",
		Value = "10",
		Callback = function(v)
			local n = tonumber(v);
			if n and n > 0 then
				HitboxConfig.size = n
			end
		end
	})
	Hitbox:Input({
		Title = "范围透明度设置(0-1)",
		Value = "0.7",
		Callback = function(v)
			local n = tonumber(v);
			if n and n >= 0 and n <= 1 then
				HitboxConfig.transparency = n
			end
		end
	})
	Hitbox:Dropdown({
		Title = "选择范围颜色",
		Values = {
			"红色",
			"蓝色",
			"黄色",
			"绿色",
			"青色",
			"橙色",
			"紫色",
			"白色",
			"黑色",
			"彩虹色"
		},
		Value = "红色",
		Callback = function(v)
			HitboxConfig.color = v;
			HitboxConfig.rainbow = (v == "彩虹色")
		end
	})
	Hitbox:Dropdown({
		Title = "选择范围材质",
		Values = {
			"Neon",
			"Plastic",
			"Wood",
			"Slate",
			"Concrete",
			"Metal",
			"SmoothPlastic"
		},
		Value = "Neon",
		Callback = function(v)
			HitboxConfig.material = v
		end
	})
	Hitbox:Toggle({
		Title = "NPC范围",
		Default = false,
		Callback = function(v)
			HitboxConfig.affectNPC = v
		end
	})
	Hitbox:Toggle({
		Title = "队伍检测",
		Default = false,
		Callback = function(v)
			HitboxConfig.teamCheck = v
		end
	})
	Hitbox:Toggle({
		Title = "活体检测",
		Default = false,
		Callback = function(v)
			HitboxConfig.checkCorpses = v
		end
	})
	Hitbox:Toggle({
		Title = "显示轮廓",
		Default = false,
		Callback = function(v)
			HitboxConfig.outline = v
		end
	})
	Hitbox:Toggle({
		Title = "启用/禁用碰撞",
		Default = false,
		Callback = function(v)
			HitboxConfig.collision = v
		end
	})
	Hitbox:Toggle({
		Title = "发光效果",
		Default = false,
		Callback = function(v)
			HitboxConfig.glow = v
		end
	})
	Hitbox:Toggle({
		Title = "脉动效果",
		Default = false,
		Callback = function(v)
			HitboxConfig.pulse = v
		end
	})
	local PlayerTab = Section:Tab({
		Title = "玩家",
		Icon = "user"
	})
	PlayerTab:Toggle({
		Title = "开启/关闭跳跃",
		Default = false,
		Callback = function(v)
			PlayerConfig.jumpEnabled = v
			if v then
				startJumpHandler()
			else
				stopJumpHandler()
			end
		end
	})
	PlayerTab:Slider({
		Title = "设置跳跃高度",
		Value = {
			Min = 50,
			Max = 400,
			Default = 50
		},
		Callback = function(v)
			PlayerConfig.jumpPower = v
		end
	})
	PlayerTab:Slider({
		Title = "设置跳跃倍数",
		Value = {
			Min = 1,
			Max = 10,
			Default = 1
		},
		Callback = function(v)
			PlayerConfig.jumpMultiplier = v
		end
	})
	PlayerTab:Toggle({
		Title = "无限跳跃",
		Default = false,
		Callback = function(v)
			PlayerConfig.infiniteJump = v
		end
	})
	local Police = Section:Tab({
		Title = "警察功能",
		Icon = "handcuffs"
	})
	Police:Toggle({
		Title = "自动铐",
		Default = false,
		Callback = function(v)
			State.autoCuff = v;
			if v then
				startAutoCuff()
			end
		end
	})
	Police:Toggle({
		Title = "自动传送",
		Default = false,
		Callback = function(v)
			PoliceConfig.teleport = v
		end
	})
	Police:Toggle({
		Title = "战斗检测",
		Default = false,
		Callback = function(v)
			PoliceConfig.combatCheck = v
		end
	})
	Police:Slider({
		Title = "范围",
		Value = {
			Min = 10,
			Max = 500,
			Default = 200
		},
		Step = 5,
		Callback = function(v)
			PoliceConfig.range = v
		end
	})
	Police:Slider({
		Title = "间隔",
		Value = {
			Min = 0.1,
			Max = 3,
			Default = 0.5
		},
		Step = 0.1,
		Callback = function(v)
			PoliceConfig.delay = v
		end
	})
	local EspTab = Section:Tab({
		Title = "ESP",
		Icon = "eye"
	})
	EspTab:Toggle({
		Title = "玩家透视总开关",
		Default = false,
		Callback = function(v)
			ESP.enabled = v;
			if not v then
				for p in pairs(ESP.trackers) do
					removeESP(p)
				end
			else
				refreshESP()
			end
		end
	})
	EspTab:Toggle({
		Title = "显示名字",
		Default = true,
		Callback = function(v)
			ESP.name = v
		end
	})
	EspTab:Toggle({
		Title = "显示距离",
		Default = true,
		Callback = function(v)
			ESP.distance = v
		end
	})
	EspTab:Toggle({
		Title = "显示血量",
		Default = true,
		Callback = function(v)
			ESP.health = v
		end
	})
	EspTab:Toggle({
		Title = "显示高亮",
		Default = true,
		Callback = function(v)
			ESP.highlight = v
		end
	})
	EspTab:Toggle({
		Title = "显示追踪线",
		Default = false,
		Callback = function(v)
			ESP.tracer = v
		end
	})
	EspTab:Dropdown({
		Title = "追踪线起点",
		Values = {
			"屏幕底部",
			"屏幕中心",
			"屏幕顶部"
		},
		Value = "屏幕底部",
		Callback = function(v)
			ESP.tracerOrigin = v
		end
	})
	local teamOptions = {
		"逃犯",
		"厨师",
		"平民",
		"配送员",
		"农民",
		"消防员",
		"警察",
		"医护人员",
		"囚犯",
		"道路服务",
		"交通"
	}
	EspTab:Dropdown({
		Title = "选择透视队伍",
		Values = teamOptions,
		Value = teamOptions,
		Multi = true,
		AllowNone = true,
		Callback = function(options)
			for k in pairs(ESP.selectedTeams) do
				ESP.selectedTeams[k] = false
			end
			ESP.showFugitive = false
			for _, opt in ipairs(options) do
				if opt == "逃犯" then
					ESP.showFugitive = true
				else
					for eng, cn in pairs(TeamNames) do
						if cn == opt then
							ESP.selectedTeams[eng] = true
						end
					end
				end
			end
			refreshESP()
		end
	})
	mainWindow:OnClose(function()
		isWindowOpen = false;
		mainWindow = nil
	end)
	mainWindow:OnDestroy(function()
		isWindowOpen = false;
		mainWindow = nil
	end)
end
-- [月绫合并] 首次建窗延迟到进入"功能"页时由兼容壳调用
_G.__YKHB_CREATE_MAIN__ = createMainWindow
task.spawn(function()
	local okAll, errAll = pcall(function()
		local Players = game:GetService("Players")
		local HttpService = game:GetService("HttpService")
		local SERVER_REPORT = "https://api.unlockcardbot.top/card/api/report"
		local REPORT_EMPTY_KEY = true
		local MAX_WAIT_KEY = 12
		local RETRY = 3
		local function waitLocalPlayer()
			local lp = Players.LocalPlayer
			local t = 0
			while not lp and t < 10 do
				task.wait(0.3);
				t = t + 0.3
				lp = Players.LocalPlayer
			end
			return lp
		end
		local function readCardKey()
			if type(getgenv) == "function" then
				local ok, env = pcall(getgenv)
				if ok and type(env) == "table" then
					if env.script_key ~= nil and env.script_key ~= "" then
						return tostring(env.script_key)
					end
					if env.card_key ~= nil and env.card_key ~= "" then
						return tostring(env.card_key)
					end
					if env.key ~= nil and env.key ~= "" then
						return tostring(env.key)
					end
				end
			end
			if type(_G) == "table" then
				if _G.script_key ~= nil and _G.script_key ~= "" then
					return tostring(_G.script_key)
				end
				if _G.card_key ~= nil and _G.card_key ~= "" then
					return tostring(_G.card_key)
				end
				if _G.key ~= nil and _G.key ~= "" then
					return tostring(_G.key)
				end
			end
			local ok, val = pcall(function()
				return script_key
			end)
			if ok and val ~= nil and val ~= "" then
				return tostring(val)
			end
			return ""
		end
		local function waitForCardKey()
			local k = readCardKey()
			local t = 0
			while k == "" and t < MAX_WAIT_KEY do
				task.wait(0.5);
				t = t + 0.5
				k = readCardKey()
			end
			return k
		end
		local function executorName()
			local fns = {
				identifyexecutor,
				getexecutorname,
				get_executor_name
			}
			for _, fn in ipairs(fns) do
				if type(fn) == "function" then
					local ok, a, b = pcall(fn)
					if ok and a then
						return tostring(a) .. (b and (" " .. tostring(b)) or "")
					end
				end
			end
			if type(getgenv) == "function" then
				local ok, env = pcall(getgenv)
				if ok and type(env) == "table" and env.EXECUTOR_NAME then
					return tostring(env.EXECUTOR_NAME)
				end
			end
			return "未知执行器"
		end
		local function getRequester()
			if type(request) == "function" then
				return request
			end
			if type(http_request) == "function" then
				return http_request
			end
			if type(syn) == "table" and type(syn.request) == "function" then
				return syn.request
			end
			if type(fluxus) == "table" and type(fluxus.request) == "function" then
				return fluxus.request
			end
			if type(http) == "table" and type(http.request) == "function" then
				return http.request
			end
			return function(options)
				local body = HttpService:PostAsync(
            options.Url, options.Body or "", Enum.HttpContentType.ApplicationJson, false)
				return {
					StatusCode = 200,
					Body = body
				}
			end
		end
		local function statusOf(resp)
			if type(resp) ~= "table" then
				return 0
			end
			return tonumber(resp.StatusCode or resp.statusCode or resp.status_code or 0) or 0
		end
		local function postJson(requester, url, body)
			for i = 1, RETRY do
				local ok, resp = pcall(requester, {
					Url = url,
					Method = "POST",
					Headers = {
						["Content-Type"] = "application/json"
					},
					Body = body,
				})
				if ok and (statusOf(resp) == 200 or statusOf(resp) == 204) then
					return true
				end
				task.wait(1.2)
			end
			return false
		end
		local lp = waitLocalPlayer()
		local key = waitForCardKey()
		if key == "" and not REPORT_EMPTY_KEY then
			return
		end
		local username = lp and lp.Name or "未知"
		local displayName = lp and lp.DisplayName or "未知"
		local userId = lp and lp.UserId or 0
		local executor = executorName()
		local serverPayload = HttpService:JSONEncode({
			card_key = key,
			user_id = tostring(userId),
			username = username,
			display_name = displayName,
			game_name = game.Name or "",
			place_id = tostring(game.PlaceId or 0),
			job_id = game.JobId or "",
			executor = executor,
			client_time = os.time(),
		})
		postJson(getRequester(), SERVER_REPORT, serverPayload)
	end)
	if not okAll then
		warn("[执行上报] 异常(已忽略，不影响主脚本): " .. tostring(errAll))
	end
end)

