-- khanhlyHUB · Raw 1
-- Gọi () để mở sảnh v5.0. Gọi ({NewElements=false}) để mở Classic.
-- Gọi ("library") nếu client tự tạo Window. Luôn trả về API khanhlyHUB.
-- Không tải mã mạng hoặc khởi động chatbot.
local mode = ...
local function makeLibrary()
local Library = {Version="5.0"}
-- Dùng từ LocalScript khác trên cùng máy khách, không khởi tạo thêm cửa sổ.
local methods = {
	ChatCatalog=true,ChatSelect=true,GetValue=true,SetValue=true,SetCharacterImage=true,SetZoom=true,ResetZoom=true,
	SetTransitionColors=true,EditOpenButton=true,SetColors=true,SetTheme=true,
	Notify=true,ClearNotifications=true,Open=true,Minimize=true,Toggle=true,
	ToggleFullscreen=true,SelectTab=true,ResetOpenPosition=true,Destroy=true,
	SetToggleKey=true,OpenSearch=true,CloseSearch=true,SetLanguage=true,SetBackgroundImage=true,
	SetBackgroundVideo=true,SaveConfig=true,LoadConfig=true,GetAllConfigs=true,
}
function Library:Attach(timeout)
	local player=game:GetService("Players").LocalPlayer
	if not player then return nil,"Cần chạy trên máy khách" end
	local deadline=os.clock()+math.clamp(tonumber(timeout) or 0,0,30)
	local function find(parent,name)
		if not parent then return nil end
		local found=parent:FindFirstChild(name)
		if found then return found end
		local remaining=deadline-os.clock()
		if remaining>0 then return parent:WaitForChild(name,remaining) end
		return nil
	end
	local holder=find(player,"PlayerGui")
	local gui=find(holder,"khanhlyHUB")
	local api=find(gui,"API")
	local events=find(gui,"Changed")
	if not api or not api:IsA("BindableFunction") or not events or not events:IsA("BindableEvent")
		or not gui:GetAttribute("Ready") then return nil,"khanhlyHUB chưa sẵn sàng" end
	local handle={}
	function handle:IsAlive()
		return gui.Parent==holder and api.Parent==gui and events.Parent==gui and gui:GetAttribute("Ready")==true
	end
	function handle:OnChanged(callback)
		if not self:IsAlive() or type(callback)~="function" then return nil,"Không thể kết nối Changed" end
		return events.Event:Connect(callback)
	end
	for name in pairs(methods) do
		if name~="Destroy" then
			handle[name]=function(self,...)
				if not self:IsAlive() then return false,"GUI đã đóng hoặc được nạp lại" end
				local ok,result,reason=pcall(function(...) return api:Invoke(name,...) end,...)
				if not ok then return false,tostring(result) end
				return result,reason
			end
		end
	end
	return handle
end

-- Tài nguyên dùng chung. Không tự tải ảnh, plugin hay mã từ bên ngoài.
local themes, icons, sessions = {}, {}, {}
local function colorOf(v)
	if typeof(v)=="Color3" then return v end
	if type(v)=="string" and v:match("^#?%x%x%x%x%x%x$") then return Color3.fromHex((v:gsub("#",""))) end
end
function Library:Gradient(stops,props)
	local points={}
	for k,v in pairs(stops) do
		local t=tonumber(k)
		if t then
			local data=typeof(v)=="table" and v or {Color=v}
			local c=colorOf(data.Color)
			assert(c,"Gradient cần màu HEX hoặc Color3")
			points[math.clamp(t/100,0,1)]={c,math.clamp(tonumber(data.Transparency) or 0,0,1)}
		end
	end
	local times,colors,alpha={},{},{}
	for t in pairs(points) do table.insert(times,t) end
	table.sort(times)
	assert(#times>0,"Gradient thiếu điểm màu")
	if not points[0] then points[0]=points[times[1]] table.insert(times,1,0) end
	if not points[1] then points[1]=points[times[#times]] table.insert(times,1) end
	assert(#times<=20,"Gradient tối đa 20 điểm")
	for _,t in ipairs(times) do
		table.insert(colors,ColorSequenceKeypoint.new(t,points[t][1]))
		table.insert(alpha,NumberSequenceKeypoint.new(t,points[t][2]))
	end
	return {Color=ColorSequence.new(colors),Transparency=NumberSequence.new(alpha),
		Rotation=tonumber(props and (props.Rotation or props.Angle)) or 0,First=points[0][1]}
end
function Library:AddTheme(c)
	if type(c)~="table" or not c.Name then return false end
	local bg,accent=c.Background or c.MainColor,c.Accent
	local function tone(v)
		return colorOf(v) or (type(v)=="table" and colorOf(v.First))
	end
	local a,b=tone(bg),tone(accent)
	if not a or not b then return false,"Thiếu Background hoặc Accent" end
	local name=tostring(c.Name)
	themes[name]={name,a:ToHex():upper(),b:ToHex():upper(),Background=bg,Accent=accent,Button=c.Button}
	if self.Window and self.Window._theme then self.Window._theme(themes[name]) end
	return true
end
function Library:SetTheme(name) return self.Window and self.Window:SetTheme(name) or false end
function Library:RegisterIcon(name,id)
	if type(name)~="string" or not id then return false end
	icons[name]=tostring(id)
	return true
end
function Library:Localization(c)
	self.Locale=c
	self.Language=c.Language or c.DefaultLanguage or "en"
	if self.Window then self.Window:SetLanguage(self.Language) end
	return c
end
function Library:Translate(s)
	local l=self.Locale
	if type(s)~="string" or not l or l.Enabled==false then return s end
	local prefix=l.Prefix or "loc:"
	if s:sub(1,#prefix)~=prefix then return s end
	local key=s:sub(#prefix+1)
	local langs=l.Translations or {}
	return tostring((langs[self.Language] or {})[key] or (langs[l.DefaultLanguage or "en"] or {})[key] or key)
end
function Library:SetLanguage(lang)
	if self.Window then return self.Window:SetLanguage(lang) end
	self.Language=lang
	return true
end
function Library:Popup(c) return self.Window and self.Window:Popup(c) end
function Library:Dialog(c) return self.Window and self.Window:Dialog(c) end

-- Một miền dữ liệu theo Folder và UserId. Bộ lưu tự chọn nhận bảng, không nhận mã thực thi.
local function storageFor(c,player)
	local folder=tostring(c.Folder or "default")
	local scope=tostring(player.UserId).."_"..folder
	if type(c.Storage)=="table" then return c.Storage end
	if c.Storage~="Memory" and c.Folder and type(readfile)=="function" and type(writefile)=="function"
		and type(isfile)=="function" and type(makefolder)=="function" and type(isfolder)=="function" then
		local http=game:GetService("HttpService")
		local path="khanhlyHUB/"..scope:gsub("[^%w%-]",function(ch) return string.format("_%02X",string.byte(ch)) end)..".json"
		return {Mode="File",Read=function()
			if isfile(path) then return http:JSONDecode(readfile(path)) end
			return {}
		end,Write=function(_,obj)
			if not isfolder("khanhlyHUB") then makefolder("khanhlyHUB") end
			writefile(path,http:JSONEncode(obj))
			return true
		end}
	end
	return {Mode="Memory",Read=function() return sessions[scope] or {} end,
		Write=function(_,obj) sessions[scope]=obj return true end}
end
local function cloneData(v,depth)
	if type(v)~="table" then return v end
	assert((depth or 0)<12,"Dữ liệu quá nhiều cấp")
	local copy={}
	for k,item in pairs(v) do copy[k]=cloneData(item,(depth or 0)+1) end
	return copy
end
local function configManager(w,store,ui,settings,alive)
	local manager={Mode=store.Mode or "Custom",Configs={}}
	local busy=false
	local function read()
		local ok,data=pcall(store.Read,store)
		if not ok or type(data)~="table" then return nil,"Không đọc được cấu hình" end
		local result=table.clone(data)
		result.Profiles=type(data.Profiles)=="table" and table.clone(data.Profiles) or {}
		return result
	end
	local function change(fn)
		if busy or not alive() then return false,"Bộ lưu đang bận hoặc đã đóng" end
		busy=true
		local ok,result,err=pcall(function()
			local root,msg=read()
			if not root then return false,msg end
			fn(root)
			return store:Write(root)
		end)
		busy=false
		if not ok then return false,"Không ghi được cấu hình" end
		return result~=false,err
	end
	function manager:AllConfigs()
		local root,err=read()
		local names={}
		if root then for name in pairs(root.Profiles) do table.insert(names,name) end table.sort(names) end
		return names,err
	end
	manager.GetAllConfigs=manager.AllConfigs
	function manager:DeleteConfig(name)
		local ok,err=change(function(data) data.Profiles[name]=nil end)
		if ok then self.Configs[name]=nil end
		return ok,err
	end
	function manager:CreateConfig(name)
		if type(name)~="string" or #name>100 or not name:match("%S") then return nil,"Tên cấu hình không hợp lệ" end
		if self.Configs[name] then return self.Configs[name] end
		local profile={Name=name,Elements={},CustomData={}}
		function profile:Register(id,control)
			if type(id)~="string" or not control or not control.Flag then return false end
			self.Elements[id]=control
			return true
		end
		function profile:Set(id,v) self.CustomData[id]=cloneData(v) end
		function profile:Get(id) return cloneData(self.CustomData[id]) end
		local function each(fn)
			if next(profile.Elements) then
				for id,h in pairs(profile.Elements) do
					if not h.Row.Dead then fn(id,h.Row) end
				end
			else
				for id,e in pairs(ui.entries) do if not e.row.Bind then fn(id,e.row) end end
			end
		end
		function profile:Save()
			local data={Values={},Custom=cloneData(self.CustomData),Preferences={}}
			each(function(id,r)
				if settings[r[1]]~=nil and r.Persist and not r.Menu then
					data.Values[id]={Kind=r[5],Value=cloneData(settings[r[1]]),Transparency=r.Alpha}
				end
			end)
			for _,k in ipairs(ui.prefKeys) do data.Preferences[k]=settings[k] end
			if ui.stripeOverrides then data.Stripes={settings.StripeA,settings.StripeB,ui.stripeOverrides[1],ui.stripeOverrides[2]} end
			return change(function(root) root.Profiles[name]=data end)
		end
		function profile:Load()
			if not alive() or ui.gated then return false,"Cửa sổ chưa sẵn sàng" end
			local root,err=read()
			local data=root and root.Profiles[name]
			if type(data)~="table" or type(data.Values)~="table" then return false,err or "Không có cấu hình" end
			if not alive() then return false,"Đã đóng cửa sổ" end
			local failures={}
			local function apply(key,fn,...)
				local ok,did=pcall(fn,...)
				if not ok or not did then table.insert(failures,key) end
			end
			local p=type(data.Preferences)=="table" and data.Preferences or {}
			if p.MainColor and p.Accent then
				if not (p.Theme and w:SetTheme(p.Theme)) then apply("Theme",w.SetColors,w,p.MainColor,p.Accent) end
				if type(data.Stripes)=="table" then apply("Stripes",w.SetTransitionColors,w,data.Stripes)
				elseif p.StripeA and p.StripeB then apply("Stripes",w.SetTransitionColors,w,p.StripeA,p.StripeB) end
			end
			for i=6,#ui.prefKeys do
				local key=ui.prefKeys[i]
				if p[key]~=nil and settings[key]~=p[key] then apply(key,w.SetValue,w,key,p[key]) end
			end
			self.CustomData=type(data.Custom)=="table" and cloneData(data.Custom) or {}
			each(function(id,r)
				local saved=data.Values[id]
				if type(saved)=="table" and r.Persist and saved.Kind==r[5] then
					apply(id,w.SetValue,w,r[1],saved.Value,saved.Transparency)
				end
			end)
			if #failures>0 then return false,"Không áp dụng được "..table.concat(failures,", ") end
			return true
		end
		function profile:Delete() return manager:DeleteConfig(name) end
		manager.Configs[name]=profile
		return profile
	end
	manager.Config=manager.CreateConfig
	function manager:GetConfig(name) return self.Configs[name] end
	for method,operation in pairs({SaveConfig="Save",LoadConfig="Load"}) do
		manager[method]=function(self,name)
			local profile,err=self:CreateConfig(name)
			if not profile then return false,err end
			return profile[operation](profile)
		end
	end
	for _,method in ipairs({"SaveConfig","LoadConfig","DeleteConfig","GetAllConfigs"}) do
		w[method]=function(_,...) return manager[method](manager,...) end
	end
	function ui.savedKey(id,value)
		if value~=nil then
			return change(function(data) data.Key=id and {Id=id,Value=value} or nil end)
		end
		local root=read()
		if root and type(root.Key)=="table" and root.Key.Id==id then return root.Key.Value end
	end
	return manager
end

function Library:CreateWindow(config)
	config = config or {}
	if config.Localization then
		self.Locale=config.Localization
		self.Language=self.Locale.Language or self.Locale.DefaultLanguage or "en"
	end
	config=table.clone(config)
	local khanhlyHUB = {NewElements=config.NewElements==true}
	khanhlyHUB.Mode=khanhlyHUB.NewElements and "v5.0" or "Classic"
	local ui = {rows={}, entries={}, presets={
		{"Hồng","12111B","FF92B8"}, {"Tím","171329","BF97FF"}, {"Lam","0C1727","77BEFF"},
		{"Ngọc","091D1C","60E5BF"}, {"Cam","201613","FFAF7D"},
	}}
	if type(config.Presets)=="table" then
		local custom={}
		for _,p in ipairs(config.Presets) do
			if type(p)=="table" and type(p[1])=="string" and type(p[2])=="string" and type(p[3])=="string"
				and p[2]:match("^%x%x%x%x%x%x$") and p[3]:match("^%x%x%x%x%x%x$") then
				table.insert(custom,{p[1],p[2]:upper(),p[3]:upper()})
			end
		end
		if #custom>0 then ui.presets=custom end
	end
	ui.tr=function(s) return Library:Translate(s) end
	function khanhlyHUB._theme(preset)
		for i,p in ipairs(ui.presets) do
			if p[1]==preset[1] then ui.presets[i]=preset return end
		end
		table.insert(ui.presets,preset)
	end
	for _,p in pairs(themes) do khanhlyHUB._theme(p) end
	ui.prefKeys={"Theme","MainColor","Accent","StripeA","StripeB","Motion","Notifications","NoticePosition","Sprite","Marquee","Art","Telemetry","Sensitivity","Zoom"}
	ui.top={}
	local CFG = {
		Sheets = config.Sheets or {},
		Cell = config.Cell or Vector2.new(132,150),
		Columns = config.Columns or 7, PerSheet = config.PerSheet or 42,
		Frames = config.Frames or 135, Fps = config.Fps or 15, Seat = config.Seat or .84,
		SliderHold = math.clamp(tonumber(config.SliderHold) or .20,.10,1),
		Sensitivity = 1.05, Momentum = 0.20, WheelStep = 1,
		MaxScale = 1.28, Hotkey = Enum.KeyCode.RightShift,
		-- Điền ID dạng số hoặc "rbxassetid://...". Để trống để dùng biểu tượng dựng sẵn.
		Images = table.clone(config.Images or {}),
		Social = config.Social or {},
		Resize = config.Resizable ~= false,
		User = type(config.User)=="table" and table.clone(config.User) or {},
		Side = math.clamp(tonumber(config.SideBarWidth or config.SidebarWidth) or 166,136,240),
		Name = tostring(config.Title or "khanhlyHUB"),
		Author = tostring(config.Author or "khanhlyHUB"),
		Size = config.Size or UDim2.fromOffset(680,420),
	}
	-- Nhận diện cặp kích thước mặc định của client Elements 5.0 cũ.
	-- AdaptiveSize=false giữ nguyên cả khi người dùng tự chọn đúng cặp đó.
	do
		local size=CFG.Size
		local oldPreset=size.X.Scale==0 and size.Y.Scale==0
			and size.X.Offset==698 and size.Y.Offset==468 and CFG.Side==150
		CFG.Adaptive=config.AdaptiveSize==true or (config.AdaptiveSize==nil and (not config.Size or oldPreset))
		if oldPreset and CFG.Adaptive then CFG.Side=166 end
	end
	CFG.Fps=math.clamp(tonumber(CFG.Fps) or 15,1,60)
	CFG.Frames=math.max(1,math.floor(tonumber(CFG.Frames) or 135))
	CFG.PerSheet=math.max(1,math.floor(tonumber(CFG.PerSheet) or 42))
	CFG.Columns=math.max(1,math.floor(tonumber(CFG.Columns) or 7))
	CFG.Images.Logo = config.Icon or CFG.Images.Logo
	CFG.Images.Background = config.Background or CFG.Images.Background
	if config.Hotkey or config.ToggleKey then
		local key=config.ToggleKey or config.Hotkey
		local ok,code=pcall(function() return type(key)=="string" and Enum.KeyCode[key] or key end)
		if ok and typeof(code)=="EnumItem" and code~=Enum.KeyCode.Unknown then CFG.Hotkey=code end
	end
	CFG.Brand,CFG.Game=CFG.Name:match("^(.-)%s+[xX]%s+(.+)$")
	CFG.Brand=tostring(config.Brand or CFG.Brand or CFG.Name)
	CFG.Game=tostring(config.SubTitle or CFG.Game or CFG.Name)
	local function normalizeAsset(key)
		local id = tostring(key or ""):gsub("^rbx:(%d+)$","rbxassetid://%1")
		return id:match("^%d+$") and "rbxassetid://"..id or id
	end

	local Players = game:GetService("Players")
	local UIS = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local ContentProvider = game:GetService("ContentProvider")
	local TextService = game:GetService("TextService")
	local Stats = game:GetService("Stats")
	if not Players.LocalPlayer and not RunService:IsClient() then
		warn("khanhlyHUB cần chạy trên máy khách.")
		return
	end
	while not Players.LocalPlayer do
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	end
	local player = Players.LocalPlayer
	local holder = player:WaitForChild("PlayerGui")
	do
		-- Xóa cả ScreenGui trống còn lại sau lần khởi động lỗi.
		for _,old in ipairs(holder:GetChildren()) do
			if (old.Name == "khanhlyHUB" or old.Name == "NightZ") and old:IsA("ScreenGui") then old:Destroy() end
		end
	end

	local rgb, v2, at, rel = Color3.fromRGB, Vector2.new, UDim2.fromOffset, UDim2.fromScale
	local min, max, abs, clamp, round = math.min, math.max, math.abs, math.clamp, math.round
	local mid, fill = v2(.5,.5), rel(1,1)
	local reg, bold, heavy = Enum.Font.BuilderSans, Enum.Font.BuilderSansBold, Enum.Font.BuilderSansExtraBold
	local white, ink, pink = rgb(247,245,252), rgb(15,16,23), rgb(250,146,182)
	local violet, muted, dim = rgb(191,151,255), rgb(176,171,192), rgb(125,121,145)
	local panel, border = rgb(35,31,49), rgb(92,79,118)
	local function make(kind,parent,props)
		local o = Instance.new(kind)
		for k,value in pairs(props) do o[k] = value end
		o.Parent = parent
		return o
	end
	local function box(o,x,y,w,h)
		o.Position, o.Size = at(x,y), at(w,h)
		return o
	end
	local function roundBox(o,r)
		return make("UICorner",o,{CornerRadius = r == true and UDim.new(.5,0) or UDim.new(0,r)})
	end
	local function frame(parent,name,z,color,r)
		local f = make("Frame",parent,{Name = name, Size = fill, ZIndex = z or 1, BorderSizePixel = 0,
			BackgroundColor3 = color or white, BackgroundTransparency = color and 0 or 1})
		if r then roundBox(f,r) end
		return f
	end
	local function stroke(o,color,alpha,thick)
		return make("UIStroke",o,{Color = color, Thickness = thick or 1, Transparency = alpha or 0,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
	end
	local function grad(o,a,b,angle,fade)
		local props = {Color = ColorSequence.new(a,b), Rotation = angle or 0}
		if fade then
			local points = {}
			for _,p in ipairs(fade) do table.insert(points,NumberSequenceKeypoint.new(p[1],p[2])) end
			props.Transparency = NumberSequence.new(points)
		end
		return make("UIGradient",o,props)
	end
	local function label(p,s,size,font,c,z)
		return make("TextLabel",p,{Name = "Label",Text = ui.tr(s), TextColor3 = c or white, TextSize = size,
			Font = font or reg, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Size = fill, BackgroundTransparency = 1, ZIndex = z or 2, AutoLocalize = false})
	end
	local function measure(s,size,font)
		local ok,rect=pcall(function() return TextService:GetTextSize(s,size,font,v2(10000,200)) end)
		if ok and rect.X>0 then return math.ceil(rect.X) end
		return math.ceil((utf8.len(s) or #s)*size*.54)
	end
	local function image(p,name,url,z)
		return make("ImageLabel",p,{Name = name, Image = url, BackgroundTransparency = 1,
			Size = fill, ScaleType = Enum.ScaleType.Fit, ZIndex = z or 1})
	end
	local function asset(key)
		if type(key)=="number" or (type(key)=="string" and (key:match("^rbxthumb://") or key:match("^rbx:%d+$"))) then return normalizeAsset(key) end
		if type(key)=="string" and (key:match("^rbxassetid://") or key:match("^%d+$")) then return normalizeAsset(key) end
		return normalizeAsset(CFG.Images[key] or icons[key])
	end
	function ui.paint(o,value)
		local old=o:FindFirstChild("UIGradient")
		if old then old:Destroy() end
		local c=colorOf(value)
		if c then o.BackgroundColor3=c return end
		if typeof(value)=="ColorSequence" then value={Color=value} end
		if type(value)=="table" and typeof(value.Color)=="ColorSequence" then
			o.BackgroundColor3=rgb(255,255,255)
			make("UIGradient",o,{Color=value.Color,Transparency=value.Transparency,Rotation=value.Rotation or 0})
		end
	end
	local function button(p,name,z)
		return make("ImageButton",p,{Name = name, Size = fill, BackgroundTransparency = 1,
			AutoButtonColor = false, Image = "", ZIndex = z or 5, BorderSizePixel = 0})
	end
	local function scrolling(p,name)
		return make("ScrollingFrame",p,{Name = name, Size = fill, BackgroundTransparency = 1,
			ScrollBarThickness = config.ScrollBarEnabled == false and 0 or 3, ScrollBarImageColor3 = violet, ScrollBarImageTransparency = .45,
			BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = at(0,0),
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ClipsDescendants = true, ZIndex = 4})
	end
	local settings = {Theme="Hồng", StripeA="FF92B8", StripeB="12111B", MainColor="12111B", Accent="FF92B8", Notifications=true, NoticePosition="Trên phải", Motion = true, Sprite = true, Marquee = true, Art = true,
		Telemetry = CFG.User.Enabled ~= false, Sensitivity = CFG.Sensitivity, Zoom = 1}
	local function tween(o,time,props,style)
		if not settings.Motion then
			for k,v in pairs(props) do o[k] = v end
			return
		end
		local t = TweenService:Create(o,TweenInfo.new(time,style or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props)
		t:Play()
	end
	local function press(b,fn,base)
		local over = false
		local function paint(a)
			if base then tween(b,.14,{BackgroundTransparency = a}) end
		end
		b.MouseEnter:Connect(function() over = true paint(.77) end)
		b.MouseLeave:Connect(function() over = false paint(base) end)
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				paint(.60)
			end
		end)
		b.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				paint(over and UIS.MouseEnabled and .77 or base)
			end
		end)
		b.Activated:Connect(fn)
	end

	-- Biểu tượng 24 × 24 dự phòng khi ảnh tùy chỉnh chưa tải xong.
	local function line(p,x,y,u,v,t,c,z)
		local dx,dy = u-x,v-y
		local f = frame(p,"Line",z,c,true)
		f.AnchorPoint, f.Rotation = mid, math.deg(math.atan2(dy,dx))
		return box(f,(x+u)/2,(y+v)/2,math.sqrt(dx*dx+dy*dy)+t*.65,t)
	end
	local icon
	do
		local glyphs = {
			menu = {{3,5,21,5},{3,12,21,12},{3,19,21,19}},
			search = {{15,15,21,21}}, minus = {{5,12,19,12}}, close = {{6,6,18,18},{18,6,6,18}},
			grow = {{4,10,4,4,10,4},{14,20,20,20,20,14},{4,16,4,20,8,20},{16,4,20,4,20,8}},
			shrink = {{4,10,10,10,10,4},{14,20,14,14,20,14},{4,14,10,14,10,20},{14,4,14,10,20,10}},
			back = {{11,5,4,12,11,19},{4,12,21,12}}, next = {{9,5,16,12,9,19}},
			Farm = {{3,3,8,4,18,14,14,18,4,8,3,3},{12,20,20,12},{16,16,21,21},{19,22,22,19}},
			Fruit = {{12,8,7,6,4,7,2,11,4,17,8,21,12,20,16,21,20,17,22,11,20,7,17,6,12,8},{12,8,11,4,9,2},{13,5,16,3}},
			Items = {{12,2,20,5,20,13,18,17,12,22,6,17,4,13,4,5,12,2}},
			Melee = {{12,1,12,7},{12,17,12,23},{1,12,7,12},{17,12,23,12}},
			Boss = {{3,6,8,11,12,4,16,11,21,6,19,17,5,17,3,6},{6,21,18,21}},
			Sea = {{2,7,6,5,11,7,16,5,22,7},{2,12,6,10,11,12,16,10,22,12},{2,17,6,15,11,17,16,15,22,17}},
			Race = {{10,2,16,7,20,13,19,17,16,21,10,22,5,19,4,14,6,10,8,14,11,15,13,11,10,6,10,2}},
			Event = {{3,9,21,9},{7,2,7,6},{17,2,17,6}}, Travel = {{8,16,10,10,16,8,14,14,8,16}},
			Stats = {{5,19,5,13},{12,19,12,4},{19,19,19,9}},
			Settings = {{2,6,8,6},{14,6,22,6},{2,17,13,17},{19,17,22,17}},
			check = {{4,12,10,18,20,6}}, YouTube = {{10,9,15,12,10,15,10,9}},
			TikTok = {{14,16,14,3,17,7,21,8}}, Discord = {{3,17,5,6,10,5},{21,17,19,6,14,5},{3,17,8,20,9,18},{21,17,16,20,15,18},{7,16,12,17,17,16},{7,8,12,7,17,8}},
			star = {{12,2,15,9,22,10,17,15,18,22,12,18,6,22,7,15,2,10,9,9,12,2}},
			snow = {{2,12,22,12},{7,3,17,21},{7,21,17,3},{4,8,7,12,4,16},{20,8,17,12,20,16},{7,7,10,8,12,4},{12,20,14,16,17,17}},
			magnet = {{3,3,3,13,5,18,9,21,15,21,19,18,21,13,21,3,15,3,15,13,12,16,9,13,9,3,3,3},{3,8,9,8},{15,8,21,8}},
			fish = {{2,12,7,7,13,7,18,12,13,17,7,17,2,12},{18,12,22,7,22,17,18,12},{10,8,9,12,10,16}},
			oni = {{2,3,8,8,16,8,22,3,19,12,17,19,12,22,7,19,5,12,2,3},{8,12,10,13},{16,12,14,13},{10,18,14,18}},
		}

		local rings = {
			search = {{10,10,7}}, Melee = {{12,12,8}}, Raid = {{12,12,10},{12,12,6},{12,12,1.7,true}},
			Travel = {{12,12,10}}, Settings = {{11,6,3},{16,17,3}}, TikTok = {{9,16,5}},
			Discord = {{9,12,1.6,true},{15,12,1.6,true}}, fish = {{6,12,1,true}},
		}
		glyphs.info,rings.info={{11,11,12,11,12,17,14,17}},{{12,12,10},{12,7,1,true}}
		glyphs["check-circle"],rings["check-circle"]={{7,12,11,16,17,9}},{{12,12,10}}
		glyphs["door-open"]={{3,21,21,21},{6,21,6,4,14,2,14,21},{14,5,19,5,19,21},{11,12,11,13}}
		glyphs.ghost = {{4,21,4,10,6,5,9,3,15,3,18,5,20,10,20,21,16,18,12,21,8,18,4,21},{9,10,9,12},{15,10,15,12}}
		glyphs.gem = {{2,9,7,3,17,3,22,9,12,21,2,9,22,9},{7,9,12,21,17,9,12,3,7,9}}
		glyphs.cog, rings.cog = glyphs.Settings,rings.Settings
		glyphs["badge-dollar-sign"] = {{15,8,10,8,8,10,10,12,14,12,16,14,14,16,9,16},{12,6,12,8},{12,16,12,18}}
		rings["badge-dollar-sign"] = {{12,12,10}}
		icon = function(p,key,x,y,size,color,z)
			key = tostring(key)
			if not glyphs[key] and not rings[key] and key~="Event" and key~="YouTube" and asset(key)=="" then key="gem" end
			local node = frame(p,key,z or 2)
			node.AnchorPoint = mid
			box(node,x,y,24,24)
			local scale = make("UIScale",node,{Scale = size/24})
			local vector = frame(node,"Vector")
			local parts = {}
			for _,path in ipairs(glyphs[key] or (asset(key)~="" and glyphs.gem) or {}) do
				for n=1,#path-2,2 do
					table.insert(parts,line(vector,path[n],path[n+1],path[n+2],path[n+3],2.1,color,1))
				end
			end
			for _,r in ipairs(rings[key] or {}) do
				local f = box(frame(vector,"Ring",1,r[4] and color or nil,true),r[1]-r[3],r[2]-r[3],r[3]*2,r[3]*2)
				table.insert(parts,r[4] and f or stroke(f,color,0,2))
			end
			if key == "Event" or key == "YouTube" then
				local a = key == "Event"
				local f = box(frame(vector,"Outline",1,nil,a and 3 or 4),a and 3 or 2,a and 5 or 5,a and 18 or 20,a and 16 or 14)
				table.insert(parts,stroke(f,color,0,2))
			end
			if asset(key) ~= "" then
				local img = image(node,"Texture",asset(key),2)
				local function ready() vector.Visible = not img.IsLoaded end
				img:GetPropertyChangedSignal("IsLoaded"):Connect(ready)
				ready()
			end
			local function tint(c,a)
				for _,part in ipairs(parts) do
					if part:IsA("UIStroke") then
						part.Color, part.Transparency = c,a
					else
						part.BackgroundColor3, part.BackgroundTransparency = c,a
					end
				end
			end
			return node,tint,scale
		end
	end
	local gui = make("ScreenGui",holder,{Name = "khanhlyHUB",ResetOnSpawn = false, DisplayOrder = 28,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets})
	gui:SetAttribute("Mode",khanhlyHUB.Mode)
	local changed = make("BindableEvent",gui,{Name = "Changed"})
	local alive, connections = true,{}
	local function listen(signal,fn) table.insert(connections,signal:Connect(fn)) end
	local function cleanup()
		if not alive then return end
		alive = false
		if ui.cleanup then ui.cleanup() end
		if Library.Window==khanhlyHUB then Library.Window=nil end
		if gui.Parent then gui:SetAttribute("Ready",false) end
		for _,c in ipairs(connections) do c:Disconnect() end
		table.clear(connections)
	end
	-- ScreenGui luôn có mặt, kể cả khi mã được chạy mà không có biến script.
	listen(gui.Destroying,cleanup)
	listen(gui:GetPropertyChangedSignal("Parent"),function()
		if not gui.Parent then cleanup() end
	end)
	if typeof(script) == "Instance" and script:IsA("LocalScript") then
		listen(script.Destroying,function()
			if not alive then return end
			cleanup()
			gui:Destroy()
		end)
	end
	local stage = frame(gui,"SafeArea")
	local window = frame(stage,"Window",2)
	window.Visible = false
	window.AnchorPoint, window.Position = mid,rel(.5,.5)
	local uiScale = make("UIScale",window,{Scale = 1})
	local mask = frame(window,"Glass",2,ink)
	mask.BackgroundTransparency,mask.Active,mask.ClipsDescendants=.015,true,true
	stroke(mask,rgb(171,163,196),.8)
	ui.corners={}
	function ui.roundLayer(layer)
		table.insert(ui.corners,roundBox(layer,27))
	end
	ui.roundLayer(mask)
	local home = frame(mask,"Home",1,white)
	ui.roundLayer(home)
	ui.homeGrad = grad(home,rgb(21,22,30),rgb(14,15,22),15)
	local backdrop = image(home,"Wallpaper",asset("Background"),1)
	ui.roundLayer(backdrop)
	backdrop.ScaleType = Enum.ScaleType.Crop
	backdrop.ImageTransparency = clamp(tonumber(config.BackgroundImageTransparency) or .73,0,1)
	ui.dusk=frame(home,"Dusk",2,white)
	ui.roundLayer(ui.dusk)
	ui.duskGrad = grad(ui.dusk,rgb(71,38,57),ink,-32,{{0,.62},{.4,.78},{.74,1},{1,1}})
	local ticker = frame(home,"Marquee",3)
	local word = label(ticker,"",50,heavy,white)
	word.TextTransparency,word.TextTruncate = 1,Enum.TextTruncate.None
	local outline = make("UIStroke",word,{ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Color = rgb(131,127,151), Transparency = .81, Thickness = 1.35})
	local art = frame(home,"Character",4)
	-- Portrait chỉ dùng ảnh do client cung cấp. Không dùng hình đại diện của người chơi ở Home.
	local sheets = {}
	local spriteTime, lastFrame, currentSheet = 0,-1,0
	do
		local portraitImage
		local function characterURL(value)
			if value==nil or value==false then return "" end
			if type(value)~="string" and type(value)~="number" then return nil end
			local raw=tostring(value):match("^%s*(.-)%s*$")
			if raw=="" or raw=="0" then return "" end
			local id=raw:match("^(%d+)$") or raw:match("^rbxassetid://(%d+)$")
				or raw:match("^rbx://(%d+)$") or raw:match("^rbx:(%d+)$")
			if not id or #id>20 or not id:find("[1-9]") then return nil end
			return "rbxassetid://"..id
		end
		local function prepareSheets()
			if #sheets>0 or type(CFG.Sheets)~="table" then return end
			for i,id in ipairs(CFG.Sheets) do
				local url=characterURL(id)
				if not url or url=="" then break end
				local img=image(art,"Sheet"..i,url,2)
				img.ImageRectSize,img.Visible=CFG.Cell,false
				sheets[i]=img
			end
			if #sheets==0 then return end
			CFG.Frames=math.min(CFG.Frames,#sheets*CFG.PerSheet)
			task.spawn(function()
				local ok=pcall(function() ContentProvider:PreloadAsync(sheets) end)
				if not alive then return end
				for _,img in ipairs(sheets) do
					if not ok or not img.IsLoaded then warn("khanhlyHUB • Kiểm tra quyền dùng ảnh "..img.Image) end
				end
			end)
		end
		function khanhlyHUB:SetCharacterImage(value)
			if not alive then return false,"GUI đã đóng" end
			local url=characterURL(value)
			if not url then return false,"ID ảnh không hợp lệ" end
			if ui.characterURL==url then return true end
			if portraitImage then portraitImage:Destroy() portraitImage=nil end
			if currentSheet>0 then sheets[currentSheet].Visible=false end
			currentSheet,lastFrame,spriteTime=0,-1,0
			ui.characterURL=url
			if url~="" then
				portraitImage=image(art,"Portrait",url,2)
				portraitImage.ScaleType=Enum.ScaleType.Fit
			else
				prepareSheets()
			end
			local initial=settings.CharacterImage==nil
			settings.CharacterImage=url
			gui:SetAttribute("CharacterImage",url)
			if not initial then changed:Fire("Settings","CharacterImage",url) end
			return true
		end
		local valid=khanhlyHUB:SetCharacterImage(config.CharacterImage or CFG.Images.Character or "")
		if not valid then khanhlyHUB:SetCharacterImage("") end
	end
	local function drawSprite()
		local n=math.floor(spriteTime*CFG.Fps)%CFG.Frames
		if n==lastFrame then return end
		local index=math.floor(n/CFG.PerSheet)+1
		local sheet=sheets[index]
		if not sheet or not sheet.IsLoaded then return end
		local rect=n%CFG.PerSheet
		sheet.ImageRectOffset=v2(rect%CFG.Columns*CFG.Cell.X, math.floor(rect/CFG.Columns)*CFG.Cell.Y)
		if currentSheet~=index then
			if currentSheet>0 then sheets[currentSheet].Visible=false end
			sheet.Visible,currentSheet=true,index
		end
		lastFrame=n
	end

	local shade = frame(home,"Fade",5,ink)
	ui.roundLayer(shade)
	grad(shade,white,white,90,{{0,1},{.3,.93},{.72,.34},{1,0}})
	local caption = frame(home,"Caption",6)
	local charTitle = label(caption,config.CharacterName or "",11,bold)
	local charSub = label(caption,config.CharacterDesc or "",10,reg,muted)
	local gameTitle = label(caption,CFG.Game,26,heavy)
	local gameSub = label(caption,CFG.Author,11,reg,muted)
	local socials = {}
	-- Thông báo có vòng đời riêng. Danh sách hoạt động cả khi cửa sổ đã thu gọn.
	do
		local stack = frame(stage,"Notifications",10)
		local cards = {}
		local function remove(item,instant)
			local index = table.find(cards,item)
			if not index then return end
			table.remove(cards,index)
			local node = item.node
			if instant or not settings.Motion then
				node:Destroy()
			else
				local x = item.right and stage.AbsoluteSize.X+6 or -node.Size.X.Offset-6
				tween(node,.18,{Position=at(x,node.Position.Y.Offset)})
				task.delay(.18,function() if alive and node.Parent then node:Destroy() end end)
			end
		end
		function khanhlyHUB:ClearNotifications()
			while #cards>0 do remove(cards[#cards],true) end
		end
		function ui.reflowNotices()
			local area = stage.AbsoluteSize
			local w = min(300,max(160,area.X-24))
			local right = not settings.NoticePosition:find("trái",1,true)
			local top = settings.NoticePosition:find("Trên",1,true)~=nil
			local limit = area.Y<460 and 1 or (area.X<550 and 2 or 3)
			while #cards>limit do remove(cards[1],true) end
			for i,item in ipairs(cards) do
				local x = right and area.X-w-12 or 12
				local y = top and 12+(i-1)*86 or area.Y-90-(i-1)*86
				item.node.Size = at(w,78)
				if item.right==nil then item.node.Position = at(right and area.X+5 or -w-5,y) end
				item.right = right
				tween(item.node,.24,{Position=at(x,y)})
			end
		end
		function ui.tickNotices(dt)
			for i=#cards,1,-1 do
				local item = cards[i]
				item.time -= dt
				if item.time<=0 then
					remove(item)
					ui.reflowNotices()
				else
					item.bar.Size = rel(item.time/item.duration,1)
				end
			end
		end
		function khanhlyHUB:Notify(config)
			if not alive or ui.gated or not settings.Notifications then return false end
			if type(config)~="table" then config = {Content=tostring(config)} end
			local duration = clamp(tonumber(config.Duration) or 2.8,.5,30)
			local accent = config.Type=="Error" and rgb(255,125,124) or violet
			local f = frame(stack,"Notice",1,panel,16)
			stroke(f,accent,.48)
			local badge = box(frame(f,"Badge",1,accent,true),12,17,32,32)
			icon(badge,config.Icon or (config.Type=="Error" and "close" or "check"),16,16,18,ink)
			local title = label(f,tostring(config.Title or "khanhlyHUB"),14,bold)
			title.Position,title.Size = at(54,7),UDim2.new(1,-92,0,21)
			local body = label(f,tostring(config.Content or config.Desc or ""),12,reg,muted)
			body.TextWrapped,body.TextYAlignment = true,Enum.TextYAlignment.Top
			body.Position,body.Size = at(54,29),UDim2.new(1,-75,0,32)
			local close = button(f,"Close")
			close.AnchorPoint,close.Position,close.Size = v2(1,0),rel(1,0),at(36,36)
			icon(close,"close",18,18,16,muted)
			local track = frame(f,"Timer",1,border,true)
			track.Position,track.Size = at(16,67),UDim2.new(1,-32,0,3)
			local item = {node=f,bar=frame(track,"Remaining",1,accent,true),time=duration,duration=duration}
			table.insert(cards,item)
			close.Activated:Connect(function() remove(item) ui.reflowNotices() end)
			ui.reflowNotices()
			return true,{Close=function() if alive then remove(item) ui.reflowNotices() end end}
		end
	end
	local function notify(msg)
		khanhlyHUB:Notify({Title="khanhlyHUB",Content=msg})
	end
	local function clearNotice() khanhlyHUB:ClearNotifications() end
	for i,def in ipairs(config.SocialButtons or {}) do
		local key = tostring(def.Title or def.Icon or i)
		local b = button(caption,key)
		roundBox(b,true)
		b.BackgroundColor3,b.BackgroundTransparency = rgb(5,6,13),.32
		stroke(b,white,.9)
		local node = icon(b,def.Icon or key,16,15,15,white)
		local txt = label(b,key,11,bold)
		socials[i] = {b,node,txt,def.Width or measure(key,11,bold)+35}
		press(b,function()
			local account = def.Account or CFG.Social[key] or ""
			changed:Fire("Social",key,account)
			if def.Callback then
				ui.callback(def,account,key)
			else
				notify(account ~= "" and (key.."  ·  "..account) or (key.."  ·  Chưa gắn tài khoản"))
			end
		end,.32)
	end
	local W,H,portrait,compact,scale = 680,420,false,false,1
	local layout, openTab, back, setSearch, hide, refreshPage, choose
	local pageIndex, searching, hidden, expanded = nil,false,false,false
	local input, pending, transition
	-- Chỉ tạo các tab do client đăng ký.
	local tabs,options = {},{}
	ui.ranges = {
		Zoom = {[6]=.5,[7]=2.5,[8]=.001},
		Sensitivity = {[6]=.6,[7]=1.65,[8]=.05},
	}
	ui.bindings = {}
	function ui.callback(r,...)
		if not r or type(r.Callback)~="function" then return end
		local args=table.pack(...)
		task.spawn(function()
			if not alive or r.Dead or ui.gated then return end
			local ok,err=pcall(r.Callback,table.unpack(args,1,args.n))
			if not ok then warn("khanhlyHUB • "..tostring(r[2] or r.Title).." • "..tostring(err)) end
		end)
	end
	local function update(key,val,category)
		settings[key] = val
		gui:SetAttribute(key,type(val)=="table" and table.concat(val,",") or val)
		if category then changed:Fire(category,key,type(val)=="table" and table.clone(val) or val) end
	end
	for key,val in pairs(settings) do update(key,val) end
	function ui.blocked(r)
		while r do
			if r.Dead or r.Locked then return true end
			r=r.Parent
		end
		return false
	end
	function ui.included(r)
		local p=r.Parent
		while p do
			if p.Dead or p.Locked then return false end
			p=p.Parent
		end
		return not r.Dead
	end
	function ui.pretty(r,v)
		local item=r and r.Meta and r.Meta[v]
		return ui.tr(tostring(item and (item.Title or item.Name) or v))
	end
	function ui.repaint(r)
		if not alive or r.Dead then return false end
		ui.searchDirty=true
		if ui.drawer and ui.drawer.key==r[1] then ui.closeDrawer(true) end
		if pageIndex==r.Tab.Index then refreshPage() end
		if searching and ui.filter then ui.filter() end
		return true
	end
	function ui.quantize(r,value)
		local lo,hi,step = r[6],r[7],r[8]
		return round(clamp(lo+round((value-lo)/step)*step,lo,hi)*1000)/1000
	end
	function ui.valueText(key,value)
		if key=="Zoom" then return round(value*100).."%" end
		if key=="Sensitivity" then return string.format("%.2f×",value) end
		local spec=ui.entries[key]
		local row=spec and spec.row
		if type(value)=="table" then
			local labels={}
			for i,v in ipairs(value) do labels[i]=ui.pretty(row,v) end
			return #labels>0 and table.concat(labels,"  ·  ") or "Chưa chọn"
		end
		if row and row.Meta and value~="" then return ui.pretty(row,value) end
		if value=="" then return "Chưa chọn" end
		return tostring(value)
	end
	-- Mỗi đơn vị trên cung tròn tương ứng với một tab.
	local wheel = frame(home,"Orbit",7)
	wheel.ClipsDescendants = true
	local track = frame(wheel,"Track",1,nil,true)
	local outer = frame(wheel,"Outer",1,nil,true)
	stroke(track,white,.91)
	stroke(outer,white,.958)
	local pin = frame(wheel,"Pointer",5,nil,true)
	ui.pinEdge = stroke(pin,pink,.49)
	box(frame(pin,"Point",2,pink,true),6,6,7,7)
	box(frame(pin,"Needle",1,pink),11,9,11,1).BackgroundTransparency = .28
	local ticks, pills = {},{}
	for i=-13,13 do
		local bar = frame(wheel,"Tick",2,white,true)
		bar.AnchorPoint = v2(0,.5)
		ticks[i] = bar
	end
	local wheelHit = button(wheel,"Swipe",3)
	local orbit = {x=1,v=0,target=1,dirty=true,selected=0,wordOffset=0,stride=0,hover=0,fade=0}
	local function stepSpring(s,dt,speed,damping)
		-- Chia bước tại FPS thấp để lò xo không bật quá đà.
		local n = math.max(1,math.ceil(dt*180))
		local h = dt/n
		for _=1,n do
			s.v += (speed*speed*(s.target-s.x)-2*damping*speed*s.v)*h
			s.x += s.v*h
		end
		if abs(s.x-s.target)<.0004 and abs(s.v)<.006 then s.x,s.v = s.target,0 end
	end
	local function updateWord(index)
		orbit.selected = index
		local text = string.upper(ui.tr(tabs[index][1])).."  ·  "
		local fs = portrait and 41 or 51
		local stride = measure(text.."A",fs,heavy)-measure("A",fs,heavy)
		if stride < 1 then stride = fs * #text * .5 end
		orbit.stride,orbit.wordOffset = stride,0
		word.TextSize, word.Text = fs,text:rep(math.ceil(W/stride)+3)
		box(word,0,0,W+stride*4,66)
		gui:SetAttribute("SelectedTab",tabs[index][1])
	end
	local function rotateTo(index)
		pending = nil
		orbit.target = clamp(round(index),1,max(1,#tabs))
		orbit.dirty = true
	end
	local function canSpin()
		return #tabs>0 and not (ui.modal or ui.gated or ui.drawer or pageIndex or searching or hidden or transition)
	end
	local function isPress(i)
		return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
	end
	local function begin(i,mode,target)
		if ui.modal or ui.gated or ui.flying or not isPress(i) or (transition and mode~="dock") or (ui.drawer and mode~="drag") or (hidden and mode~="dock") then return end
		if input then
			if input.obj==i and mode=="spin" and input.mode==mode and target then input.target = target end
			return
		end
		input = {obj=i, mode=mode, start=i.Position, prev=i.Position, t=os.clock(),
			target=target, origin=orbit.x, moved=false, speed=0}
		if mode=="drag" or mode=="dock" then ui.startMove(input) end
		if mode=="drag" or mode=="resize" then ui.wakeZoom() end
	end
	local function bindWheel(b,index)
		b.InputBegan:Connect(function(i)
			if canSpin() and isPress(i) then
				pending = nil
				begin(i,"spin",index and index.index)
			end
		end)
		b.InputChanged:Connect(function(i)
			if canSpin() and not input and i.UserInputType == Enum.UserInputType.MouseWheel then
				rotateTo(orbit.target-i.Position.Z*CFG.WheelStep)
			end
		end)
	end
	bindWheel(wheelHit,nil)
	function ui.addPill(tab)
		local index = tab.index
		local b = button(wheel,tab[1],4)
		b.Visible,b.AnchorPoint = false,v2(0,.5)
		local bg = frame(b,"Pill",1,white,true)
		bg.AnchorPoint,bg.Position = v2(0,.5),rel(0,.5)
		local edge = stroke(bg,white,.9)
		local circle = frame(bg,"Orb",1,pink,true)
		circle.AnchorPoint = mid
		local node,tint,resize = icon(circle,tab.Icon,0,0,18,ink)
		node.Position = rel(.5,.5)
		local title = label(bg,tab[1],12,bold)
		local sub = label(bg,tab[2],CFG.Adaptive and 12 or 11,reg,rgb(210,199,213))
		local num = label(bg,tostring(index),10,reg)
		local info = {b=b,bg=bg,edge=edge,circle=circle,tint=tint,resize=resize,
			title=title,sub=sub,num=num,full=measure(sub.Text,sub.TextSize,reg)+72,width=measure(title.Text,12,bold)}
		table.insert(pills,index,info)
		b.MouseEnter:Connect(function() orbit.hover,orbit.dirty = tab.index,true end)
		b.MouseLeave:Connect(function() if orbit.hover == tab.index then orbit.hover,orbit.dirty = 0,true end end)
		bindWheel(b,tab)
	end
	local function paintWheel()
		if #tabs==0 then
			wheel.Visible=false
			orbit.dirty=false
			return
		end
		wheel.Visible=true
		local o,r,cy,cx = orbit,orbit.radius,orbit.cy,orbit.cx
		local selected = clamp(round(o.x),1,#tabs)
		if selected ~= o.selected then updateWord(selected) end
		for i=-13,13 do
			local tick = ticks[i]
			local angle = (i-(o.x%3))*o.pitch/(3*r)
			local y = r*math.sin(angle)
			local major = i%3 == 0
			local x = r*(1-math.cos(angle))
			tick.Rotation = -math.deg(angle)
			tick.BackgroundTransparency = 1-(major and .34 or .16)*clamp(1-abs(y)/cy*.77,0,1)
			box(tick,cx+x,cy+y,major and 13 or 7,major and 2 or 1.4)
		end
		local hover = UIS.MouseEnabled and not input and o.hover or 0
		for i,p in ipairs(pills) do
			local d = i-o.x
			local dist = abs(d)
			p.b.Visible = dist < 3.06
			if not p.b.Visible then continue end
			local angle = d*o.pitch/r
			local y,x = cy+r*math.sin(angle),cx+r*(1-math.cos(angle))+23
			local focus = clamp(1-dist,0,1)
			focus = focus*focus*(3-2*focus)
			local light = focus*(1-.44*clamp(abs(o.v)/10,0,1))
			local hot = hover==i and .12 or 0
			local fade = clamp(1-.22*dist-.037*dist*dist+hot,0,1)
			fade *= clamp((min(y,2*cy-y)+20)/46,0,1)
			local s = clamp(1-.077*dist-.021*dist*dist,.66,1)
			local h = (CFG.Adaptive and 50 or compact and 46 or 48)*s
			local width = CFG.Adaptive and max(168,p.width*16/12+70,p.full) or max(141,p.full)
			local w = min(wheel.Size.X.Offset-x-10,width*s+(1-focus)*10+hot*25)
			w = max(w,80)
			local diameter,tx = h-11*s,round((CFG.Adaptive and 55 or 52)*s)
			box(p.b,x,y,w,max(h,min(53,o.pitch-2)))
			p.bg.Size = at(w,h)
			p.bg.BackgroundColor3 = panel:Lerp(pink,.12*light)
			p.bg.BackgroundTransparency = 1-clamp((.57+.37*light+hot)*fade,0,1)
			p.edge.Color,p.edge.Transparency = white:Lerp(pink,light),1-fade*(.058+.49*light+hot)
			box(p.circle,h/2,h/2,diameter,diameter)
			p.circle.BackgroundColor3 = border:Lerp(pink,light)
			p.circle.BackgroundTransparency = 1-fade*(.44+.56*light)
			p.resize.Scale = s*(CFG.Adaptive and 20 or 18)/24
			p.tint(white:Lerp(ink,light),1-fade*(.82+.18*light))
			local fs = round((CFG.Adaptive and 16 or (portrait or compact) and 14 or 12)*s)
			local top = h/2-10*s-6*focus
			p.title.TextSize, p.title.TextTransparency = fs,1-fade
			box(p.title,tx,top,w-tx-5,20*s)
			local nx = tx+p.width*fs/12+6*s
			p.num.Visible = nx+15 < w and i<10
			p.num.TextSize, p.num.TextTransparency = max(8,round(10*s)),1-fade*.49
			box(p.num,nx,top+1,18,20*s)
			p.sub.TextTransparency,p.sub.Visible = 1-.91*light,light>.02
			box(p.sub,tx,h/2+1+4*(1-focus),w-tx-5,15)
		end
		o.dirty = false
	end

	-- Thanh điều khiển dùng chung.
	local header = frame(mask,"Titlebar",21)
	local dragger = button(header,"Drag",1)
	function ui.photo(parent,name,url,x,y,size)
		local holder=frame(parent,name,2)
		holder.AnchorPoint=mid
		if size then
			box(holder,x,y,size,size)
		else
			holder.Position,holder.Size=rel(.5,.5),fill
		end
		local texture=image(holder,"Texture",url,2)
		texture.Size,texture.Position,texture.ScaleType=fill,at(0,0),Enum.ScaleType.Crop
		roundBox(texture,true)
		local letter=label(holder,"K",16,heavy,white,1)
		letter.TextXAlignment=Enum.TextXAlignment.Center
		local function loaded() letter.Visible=url=="" or not texture.IsLoaded end
		texture:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
		loaded()
		return holder
	end
	local logo = ui.photo(dragger,"Logo",asset("Logo"),31,27,30)
	local brand = label(dragger,CFG.Brand,13,bold)
	local tools = {}
	local function tool(key,fn)
		local b = button(header,key,4)
		b.BackgroundColor3,b.BackgroundTransparency = white,.925
		roundBox(b,true)
		local symbol
		if key=="back" then
			symbol=label(b,"←",21,bold,white)
			symbol.Name,symbol.AnchorPoint="back",mid
			symbol.TextXAlignment=Enum.TextXAlignment.Center
		else
			symbol = icon(b,key,0,0,17,white)
		end
		symbol.Position = rel(.5,.5)
		press(b,fn,.925)
		tools[key] = b
		return b,symbol
	end
	local function applyZoom(value)
		expanded = false
		gui:SetAttribute("Fullscreen",false)
		if settings.Zoom~=value then
			update("Zoom",value,"Settings")
			local entry=ui.entries.Zoom
			if entry then ui.callback(entry.row,value) end
		end
		if ui.rows.Zoom then ui.rows.Zoom() end
		ui.zoomTarget(true)
	end
	function khanhlyHUB:ToggleFullscreen()
		if not alive or not CFG.Resize or hidden or input or not orbit.radius then return false end
		expanded = not expanded
		gui:SetAttribute("Fullscreen",expanded)
		ui.zoomTarget(true)
		return expanded
	end
	function khanhlyHUB:SetZoom(value)
		return self:SetValue("Zoom",value)
	end
	function khanhlyHUB:ResetZoom()
		ui.center()
		return self:SetZoom(1)
	end
	local backBtn = tool("back",function() back() end)
	tool("search",function() setSearch(not searching) end)
	tool("minus",function() hide("mini") end)
	local zoomBtn,zoomIcon = tool("grow",function() khanhlyHUB:ToggleFullscreen() end)
	local shrinkIcon = icon(zoomBtn,"shrink",0,0,17,white)
	shrinkIcon.Position = rel(.5,.5)
	tool("close",function() hide("closed") end)
	dragger.InputBegan:Connect(function(i) begin(i,"drag",window) end)
	local dock = button(stage,"Open",12)
	do
		dock.Visible,dock.BackgroundColor3,dock.BackgroundTransparency = false,rgb(0,0,0),0
		dock.AnchorPoint=mid
		local corner=roundBox(dock,true)
		ui.dockCorner=corner
		ui.dockEdge=stroke(dock,pink,.03,1.5)
		local tile=frame(dock,"Tile",1,pink,true)
		ui.dockTile=tile
		local title=label(dock,"OPEN",14,heavy)
		local arrow,tintArrow=icon(dock,"next",106,25,13,white)
		local symbol,gradient
		-- Chuyển sang chính nút OPEN sau khi đã khớp hình. Chỉ làm mờ
		-- nội dung, giữ nền đen đặc và không phủ thêm một Frame lên nút.
		function ui.fadeDock(alpha,keepIcon)
			local tileAlpha=keepIcon and 0 or alpha
			ui.dockEdge.Transparency=.03+.97*tileAlpha
			title.TextTransparency=alpha
			tintArrow(white,alpha)
			local arrowImage=arrow:FindFirstChild("Texture")
			if arrowImage then arrowImage.ImageTransparency=alpha end
			tile.BackgroundTransparency=tileAlpha
			if symbol then
				local texture=symbol:FindFirstChild("Texture")
				local letter=symbol:FindFirstChild("Label")
				if texture then texture.ImageTransparency=tileAlpha end
				if letter then letter.TextTransparency=tileAlpha end
			end
		end
		local opt={Title="OPEN",Icon="Logo",Draggable=true,CornerRadius=UDim.new(.5,0)}
		local function finite(n) return type(n)=="number" and n==n and abs(n)<math.huge end
		local function validDim(dim)
			return (typeof(dim)=="UDim" or type(dim)=="table") and finite(dim.Scale) and finite(dim.Offset)
		end
		local function validSize(size)
			return (typeof(size)=="UDim2" or type(size)=="table") and validDim(size.X) and validDim(size.Y)
		end
		local function resizeDock()
			local a=stage.AbsoluteSize
			local maxW,maxH=max(1,a.X-12),max(1,a.Y-12)
			if a.X<=0 or a.Y<=0 then return end
			local w,h=opt.autoWidth,50
			if opt.Size then
				w=opt.Size.X.Scale*a.X+opt.Size.X.Offset
				h=opt.Size.Y.Scale*a.Y+opt.Size.Y.Offset
			end
			w,h=clamp(round(w),min(36,maxW),maxW),clamp(round(h),min(36,maxH),maxH)
			dock.Size=at(w,h)
			local side=min(w,h)
			local pad=min(10,round(side*.16))
			local diameter=max(1,side-2*pad)
			local textStart=diameter+pad*2
			local hasLabel=title.Text~="" and w-textStart>=48
			local hasArrow=hasLabel and w-textStart>=68
			box(tile,hasLabel and pad or (w-diameter)*.5,(h-diameter)*.5,diameter,diameter)
			title.Visible,arrow.Visible=hasLabel,hasArrow
			title.TextSize=clamp(round(h*.28),12,18)
			box(title,textStart,0,max(0,w-textStart-(hasArrow and 24 or pad)),h)
			arrow.Position=at(w-15,h*.5)
		end
		function khanhlyHUB:EditOpenButton(values)
			if not alive or type(values)~="table" then return false,"Cần bảng tùy chọn" end
			local size=values.Size
			if typeof(size)=="Vector2" then size=at(size.X,size.Y) end
			if size~=nil and size~=false and not validSize(size) then return false,"Size cần là UDim2 hoặc Vector2" end
			local radius=values.CornerRadius
			if radius==nil then radius=values.UICorner end
			if finite(radius) then radius=UDim.new(0,clamp(round(radius),0,4096)) end
			if radius~=nil and not validDim(radius) then return false,"CornerRadius cần là UDim hoặc số" end
			if size~=nil then opt.Size=size end
			if radius~=nil then
				opt.CornerRadius=UDim.new(clamp(radius.Scale,0,.5),clamp(round(radius.Offset),0,4096))
			end
			for _,key in ipairs({"Title","Icon","Color","Draggable","StrokeThickness"}) do
				if values[key]~=nil then opt[key]=values[key] end
			end
			ui.dockDrag=opt.Draggable~=false
			title.Text=tostring(opt.Title)
			opt.autoWidth=clamp(measure(title.Text,14,heavy)+86,120,260)
			local url=(opt.Icon=="Logo" or opt.Icon=="") and asset("Logo") or normalizeAsset(opt.Icon)
			if ui.dockURL~=url then
				if symbol then symbol:Destroy() end
				symbol=ui.photo(tile,url~="" and url or "Logo",url)
				ui.dockURL=url
			end
			corner.CornerRadius=opt.CornerRadius
			ui.dockEdge.Thickness=clamp(tonumber(opt.StrokeThickness) or 1.5,0,6)
			local accent=opt.Color
			if type(accent)=="table" and accent.First then accent=accent.Color end
			if typeof(accent)=="ColorSequence" then
				if not gradient then gradient=make("UIGradient",ui.dockEdge,{Rotation=20}) end
				gradient.Color=accent
				ui.dockColor=rgb(255,255,255)
			else
				if gradient then gradient:Destroy() gradient=nil end
				ui.dockColor=colorOf(opt.Color)
			end
			ui.dockEdge.Color=ui.dockColor or pink
			ui.placeDock()
			return true
		end
		local memory,remoteKey="khanhlyHUB_OpenXY","khanhlyHUB_SavedXY"
		if config.Folder then memory ..= "_"..tostring(config.Folder):gsub("[^%w_]","_"):sub(1,50) end
		local fallback=v2(.045,.32)
		local saved=player:GetAttribute(memory) or player:GetAttribute(remoteKey) or fallback
		if typeof(saved)~="Vector2" then saved=fallback end
		local function bounds()
			local a=stage.AbsoluteSize
			local left=min(a.X*.5,dock.Size.X.Offset*.5+6)
			local top=min(a.Y*.5,dock.Size.Y.Offset*.5+6)
			return left,top,max(0,a.X-2*left),max(0,a.Y-2*top)
		end
		function ui.placeDock()
			resizeDock()
			local left,top,x,y=bounds()
			dock.Position=at(round(left+x*clamp(saved.X,0,1)),round(top+y*clamp(saved.Y,0,1)))
		end
		function ui.saveDock(reset)
			local left,top,x,y=bounds()
			local p=dock.Position
			saved=reset and fallback or v2(x>0 and clamp((p.X.Offset-left)/x,0,1) or saved.X,
				y>0 and clamp((p.Y.Offset-top)/y,0,1) or saved.Y)
			player:SetAttribute(memory,saved)
			ui.placeDock()
			local event=game:GetService("ReplicatedStorage"):FindFirstChild("khanhlyHUB_SaveOpen")
			if event and event:IsA("RemoteEvent") then event:FireServer(saved.X,saved.Y) end
		end
		listen(player:GetAttributeChangedSignal(remoteKey),function()
			if player:GetAttribute(memory) or (input and input.mode=="dock") then return end
			local received=player:GetAttribute(remoteKey)
			if typeof(received)~="Vector2" then return end
			saved=received
			ui.placeDock()
		end)
		if not khanhlyHUB:EditOpenButton(config.OpenButton or {}) then khanhlyHUB:EditOpenButton({}) end
		dock.InputBegan:Connect(function(i) if hidden and not ui.flying then begin(i,"dock",dock) end end)
	end
	local page = frame(mask,"Detail",9,white)
	ui.roundLayer(page)
	page.Visible = false
	ui.detailGrad = grad(page,rgb(41,30,60),rgb(16,15,27),62)
	ui.pageImage = image(page,"Wallpaper",asset("Background"),1)
	ui.roundLayer(ui.pageImage)
	ui.pageImage.ScaleType,ui.pageImage.ImageTransparency = Enum.ScaleType.Crop,max(.70,backdrop.ImageTransparency)
	if config.Transparent then
		mask.BackgroundTransparency,home.BackgroundTransparency,page.BackgroundTransparency = .81,.20,.16
	end
	local pageTop = frame(page,"Heading",2)
	local pageBadge = frame(pageTop,"Badge",1,violet,true)
	local pageTitle = label(pageTop,"",24,heavy)
	local pageSub = label(pageTop,"",12,reg,muted)
	local pagePrev, pageNext
	local function stepPage(d)
		if pageIndex and not transition and not searching then
			local idx = (pageIndex-1+d)%#tabs+1
			openTab(idx)
		end
	end
	for _,d in ipairs({-1,1}) do
		local b = button(pageTop,d<0 and "Previous" or "Next")
		b.BackgroundColor3,b.BackgroundTransparency = white,.93
		roundBox(b,true)
		local sym = icon(b,"next",18,18,16,white)
		sym.Rotation = d<0 and 180 or 0
		press(b,function() stepPage(d) end,.93)
		if d<0 then pagePrev = b else pageNext = b end
	end
	local list = scrolling(page,"Options")
	local sidebar = frame(page,"Session",3,rgb(24,22,36),18)
	ui.sideEdge = stroke(sidebar,border,.64)
	local avatarURL=CFG.User.Anonymous and "" or "rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=420&h=420"
	local headshot = box(image(sidebar,"Avatar",avatarURL),13,13,35,35)
	roundBox(headshot,true)
	ui.display=box(label(sidebar,CFG.User.Anonymous and "Ẩn danh" or player.DisplayName,13,bold),56,12,CFG.Side-64,20)
	ui.username=box(label(sidebar,CFG.User.Anonymous and "••••" or "@"..player.Name,11,reg,muted),56,30,CFG.Side-64,15)
	local met = {}
	for i,k in ipairs({"Thời gian","FPS","Ping","RAM"}) do
		local y = 54+i*33-30
		box(frame(sidebar,"Rule",1,white),14,y,CFG.Side-28,1).BackgroundTransparency = .935
		box(label(sidebar,k,12,reg,muted),10,y+1,54,32)
		met[i] = box(label(sidebar,"—",12,bold),64,y+1,CFG.Side-74,32)
		met[i].TextXAlignment = Enum.TextXAlignment.Right
	end
	local miniStats = label(page,"",12,reg,muted)
	local badgeIcon
	local function pageHeading(i)
		local key = tabs[i][1]
		pageTitle.Text = ui.tr(tabs[i].Heading or key)
		pageSub.Text = ui.tr(tabs[i][2])
		if badgeIcon then badgeIcon:Destroy() end
		badgeIcon = icon(pageBadge,tabs[i].Icon,21,21,22,ink)
	end

	do
		local rows,scrollY = {},{}
		local function switch(parent,key,width,h)
			local rail = box(frame(parent,"Switch",3,white,true),width-62,h/2-13,48,26)
			local edge = stroke(rail,white,.8)
			local thumb = frame(rail,"Thumb",1,white,true)
			thumb.AnchorPoint = mid
			local tick = icon(thumb,"check",10,10,13,ink)
			local custom = image(thumb,"Icon","",4)
			roundBox(custom,true)
			local function load()
				tick.Visible = settings[key] and not (custom.Image ~= "" and custom.IsLoaded)
			end
			custom:GetPropertyChangedSignal("IsLoaded"):Connect(load)
			local function paint(animate)
				local on = settings[key]
				custom.Image = asset(on and "ToggleOn" or "ToggleOff")
				load()
				local tx = on and 35 or 13
				local color = on and violet or rgb(59,55,73)
				local dot = on and white or rgb(201,198,217)
				edge.Color = on and violet or muted
				if animate then
					thumb.Size = at(23,18)
					tween(rail,.22,{BackgroundColor3=color})
					tween(thumb,.27,{Position=at(tx,13),Size=at(20,20),BackgroundColor3=dot},Enum.EasingStyle.Back)
				else
					rail.BackgroundColor3,thumb.BackgroundColor3 = color,dot
					box(thumb,tx,13,20,20)
				end
			end
			paint(false)
			return paint
		end
		local function rowBase(name,x,y,w,h,tint)
			local b = box(button(list,name),x,y,w,h)
			b.BackgroundColor3,b.BackgroundTransparency = tint or panel,.04
			roundBox(b,khanhlyHUB.NewElements and 14 or 12)
			if not tint and ui.theme and ui.theme.Button then ui.paint(b,ui.theme.Button) end
			local edge = stroke(b,border,.67)
			b.MouseEnter:Connect(function() tween(edge,.16,{Transparency=.18,Color=violet}) end)
			b.MouseLeave:Connect(function() tween(edge,.2,{Transparency=.67,Color=border}) end)
			rows[name] = {y,edge,node=b}
			return b,edge
		end
		-- Chạm/nhấp đơn hoặc vuốt để cuộn không ghi giá trị. Chỉ khóa cuộn khi đã kéo ngang.
		function ui.holdSlider(hit,rail,thumb,r,preview,restore)
			hit.InputBegan:Connect(function(i)
				if not isPress(i) or input or hidden or transition or ui.drawer or searching then return end
				local start,started=i.Position,os.clock()
				local initialY=list.CanvasPosition.Y
				local holdPoint=start
				local touch=i.UserInputType==Enum.UserInputType.Touch
				local slop,threshold=touch and 8 or 4,touch and 6 or 3
				local action,armed,dragging,value={},false,false,nil
				local oldSize=thumb.Size
				local wasScrolling=list.ScrollingEnabled
				local function valid()
					return alive and hit.Parent and rail.Parent and not hidden and not transition and not ui.drawer
						and not searching and (dragging or abs(list.CanvasPosition.Y-initialY)<2)
				end
				function action.tick()
					if not valid() then return false end
					if not armed and os.clock()-started>=r.Hold then
						armed=true
						start=holdPoint
						thumb.Size=at(oldSize.X.Offset+4,oldSize.Y.Offset+4)
					end
					return true
				end
				function action.move(point)
					if not action.tick() then return false end
					local dx,dy=abs(point.X-start.X),abs(point.Y-start.Y)
					if not armed then
						holdPoint=point
						return dx<slop and dy<slop
					end
					if not dragging then
						if dy>=threshold and dy>=dx then return false end
						if dx<threshold or dx<dy*1.25 then return true end
						dragging=true
						list.ScrollingEnabled=false
					end
					value=preview(point.X)
					return true
				end
				function action.finish(cancel)
					if dragging then list.ScrollingEnabled=wasScrolling end
					if not alive or not hit.Parent then return end
					if armed then thumb.Size=oldSize end
					if dragging then
						if cancel then restore()
						elseif type(value)=="table" and value.Color then
							if not khanhlyHUB:SetValue(r[1],value.Color,value.Transparency) then restore() end
						elseif not khanhlyHUB:SetValue(r[1],value) then restore() end
					end
				end
				begin(i,"slider",action)
			end)
		end
		-- Phần trăm dựa trên kích thước tuyệt đối của thanh sau UIScale.
		local function slider(r,x,y,w)
			local key,title = r[1],r[2]
			local extra = r.Callback and r[3]~="" and 16 or 0
			local snug = CFG.Adaptive and compact and r.Parent and r.Parent.Box and extra==0 and not tabs[pageIndex].Grid
			local height = snug and 56 or 66+extra
			local textY = snug and 3 or 5
			local b = rowBase(key,x,y,w,height)
			box(label(b,title,14,bold),14,textY,w-98,23)
			if extra>0 then box(label(b,r[3],12,reg,muted),14,26,w-28,16) end
			local number = box(label(b,"",14,bold,violet),w-80,textY,65,23)
			number.TextXAlignment = Enum.TextXAlignment.Right
			local hit = box(button(b,"Slider"),0,height-40,w,40)
			local track = box(frame(hit,"Rail",1,white,true),17,snug and 20 or 16,w-34,5)
			track.BackgroundTransparency = .86
			local progress = frame(track,"Fill",1,violet,true)
			local dot = frame(track,"Handle",2,white,true)
			dot.Size,dot.AnchorPoint = at(15,15),mid
			stroke(dot,violet,0,2.5)
			local function preview(value)
				local ratio = (value-r[6])/(r[7]-r[6])
				number.Text = ui.valueText(key,value)
				progress.Size,dot.Position = rel(ratio,1),rel(ratio,.5)
			end
			ui.rows[key] = function() preview(settings[key]) end
			preview(settings[key])
			ui.holdSlider(hit,track,dot,r,function(x)
				local ratio=clamp((x-track.AbsolutePosition.X)/max(1,track.AbsoluteSize.X),0,1)
				local value=ui.quantize(r,r[6]+ratio*(r[7]-r[6]))
				preview(value)
				return value
			end,function() preview(settings[key]) end)
			return height+(snug and 3 or 8)
		end
		local function addOption(r,y,w,group,x)
			local key,title,description,mode = table.unpack(r)
			local h = portrait and 55 or (compact and 54 or (tabs[pageIndex].Grid and 60 or (CFG.Adaptive and 54 or 48)))
			local b = rowBase(key,x or 3,y,w,h)
			local pick,action = type(mode)=="table",r[5]=="button"
			local left=action and r.IconAlign=="Left"
			local tx=left and 47 or 15
			local cap=(pick or action) and w-54 or w-88
			local heading=box(label(b,title,15,bold),tx,h/2-(description=="" and not pick and 11 or 20),cap,21)
			local note=box(label(b,description,12,reg,(pick or action) and violet or muted),tx,h/2+1,cap,18)
			if action and r.Color then
				ui.paint(b,r.Color)
				note.TextColor3=white
			end
			if action and r.Justify=="Center" then
				heading.TextXAlignment,note.TextXAlignment=Enum.TextXAlignment.Center,Enum.TextXAlignment.Center
			end
			if pick then
				icon(b,"next",w-28,h/2,17,violet)
				ui.rows[key] = function()
					note.Text = ui.valueText(key,settings[key])
					if settings[key]=="" or (type(settings[key])=="table" and #settings[key]==0) then
						note.Text = description~="" and ui.tr(description) or (r.Menu and "Mở menu" or "Chưa chọn")
					end
				end
				ui.rows[key]()
				b.Activated:Connect(function() ui.openDrawer(r) end)
			elseif action then
				if r.Icon~=false then icon(b,r.Icon or "next",left and 24 or w-28,h/2,17,colorOf(r.IconColor) or violet) end
				b.Activated:Connect(function()
					if transition or ui.drawer or input then return end
					if r.Confirm then
						khanhlyHUB:Dialog({Title=r.ConfirmTitle or "Xác nhận",Content=ui.tr(r[2]),Buttons={
							{Title="Hủy"},{Title="Đồng ý",Variant="Primary",Callback=function() r.Handle:Press() end}
						}}):Show()
					else r.Handle:Press() end
				end)
			else
				if r.Checkbox then
					local mark=box(frame(b,"Checkbox",3,ink,8),w-43,h/2-13,26,26)
					stroke(mark,violet,.4)
					local tick=icon(mark,"check",13,13,18,ink)
					ui.rows[key]=function()
						tick.Visible=settings[key]
						tween(mark,.16,{BackgroundColor3=settings[key] and violet or ink})
					end
					ui.rows[key]()
				else ui.rows[key]=switch(b,key,w,h) end
				b.Activated:Connect(function()
					if input or transition or ui.drawer then return end
					local ok = khanhlyHUB:SetValue(key,not settings[key])
					if ok and not r.Custom then
						khanhlyHUB:Notify({Title=title,Content=settings[key] and "Đã bật" or "Đã tắt",Duration=1.8})
					end
				end)
			end
			return y+h+(portrait and 8 or 6)
		end

		-- Các hàng do tệp gọi API đăng ký. Callback luôn nhận dữ liệu riêng.
		local function textBox(parent,name,placeholder)
			local t = make("TextBox",parent,{Name=name,BackgroundColor3=ink,BackgroundTransparency=.16,
				BorderSizePixel=0,Text="",TextColor3=white,PlaceholderText=placeholder or "",
				PlaceholderColor3=muted,Font=reg,TextSize=14,ZIndex=4,ClearTextOnFocus=false,
				TextTruncate=Enum.TextTruncate.AtEnd,AutoLocalize=false})
			roundBox(t,9)
			return t
		end
		local function picker(r,y,w)
			local key = r[1]
			local height = r.Open and (r.Alpha~=nil and 236 or 193) or 56
			local b = rowBase(key,3,y,w,height)
			box(label(b,r[2],15,bold),14,5,w-159,24)
			box(label(b,r[3]~="" and r[3] or "Chạm để chỉnh RGB",12,reg,muted),14,27,w-159,19)
			local sample = box(frame(b,"Sample",2,white,9),w-132,12,32,32)
			stroke(sample,white,.63)
			local field = box(textBox(b,"Hex","#RRGGBB"),w-92,12,80,32)
			local toggle = box(button(b,"Expand",4),0,0,w-96,56)
			toggle.Activated:Connect(function()
				if input or transition or ui.drawer then return end
				r.Open = not r.Open
				refreshPage(key)
			end)
			local paints = {}
			local function paint(code,transparency)
				local c = ui.parseColor(code)
				sample.BackgroundColor3,field.Text = c,"#"..code
				sample.BackgroundTransparency=transparency or r.Alpha or 0
				for _,draw in ipairs(paints) do draw(code,sample.BackgroundTransparency) end
			end
			if r.Open then
				for j,ch in ipairs(r.Alpha~=nil and {"R","G","B","A"} or {"R","G","B"}) do
					local hit = box(button(b,ch,4),8,55+(j-1)*43,w-16,42)
					local tone = ({rgb(255,127,156),rgb(105,225,174),rgb(130,176,255),violet})[j]
					box(label(hit,ch,13,bold,tone),7,0,20,42)
					local rail = box(frame(hit,"Rail",1,white,true),31,19,w-105,5)
					rail.BackgroundTransparency = .85
					local progress = frame(rail,"Fill",1,tone,true)
					local thumb = frame(rail,"Handle",2,white,true)
					thumb.Size,thumb.AnchorPoint = at(14,14),mid
					local n = box(label(hit,"",13,bold),w-62,0,37,42)
					n.TextXAlignment = Enum.TextXAlignment.Right
					local k = 2*j-1
					paints[j] = function(code,a)
						local v = j==4 and a*255 or tonumber(code:sub(k,k+1),16)
						n.Text = j==4 and round(a*100).."%" or tostring(v)
						progress.Size,thumb.Position = rel(v/255,1),rel(v/255,.5)
					end
					ui.holdSlider(hit,rail,thumb,r,function(x)
						local v=round(255*clamp((x-rail.AbsolutePosition.X)/max(1,rail.AbsoluteSize.X),0,1))
						local code=settings[key]
						if j==4 then
							local a=round(v/255*100)*.01
							paint(code,a)
							return {Color=code,Transparency=a}
						end
						code=code:sub(1,k-1)..string.format("%02X",v)..code:sub(k+2)
						paint(code)
						return code
					end,function() paint(settings[key]) end)
				end
			end
			ui.rows[key] = function() paint(settings[key]) end
			ui.rows[key]()
			field.FocusLost:Connect(function()
				if not alive or not field.Parent then return end
				if not khanhlyHUB:SetValue(key,field.Text) then
					paint(settings[key])
					notify("Nhập mã màu dạng #RRGGBB")
				end
			end)
			return y+height+7
		end
		function ui.wrapHeight(s,width,size)
			s=ui.tr(s)
			if s=="" then return 0 end
			local lines=0
			for chunk in (s.."\n"):gmatch("(.-)\n") do
				lines+=max(1,math.ceil(measure(chunk,size,reg)/max(width-10,1)))
			end
			local ok,rect=pcall(function() return TextService:GetTextSize(s,size,reg,v2(max(1,width),100000)) end)
			return min(5000,max(lines*(size+4),ok and rect.Y+4 or 0))
		end
		function ui.richRow(r,y,w)
			local kind,key=r[5],r[1]
			if kind=="space" then return y+r.Height end
			if kind=="divider" then
				local b=box(frame(list,key,1,border),5,y+math.floor(r.Height/2),w-4,1)
				b.BackgroundTransparency=.42
				rows[key]={y,nil,node=b}
				return y+r.Height
			end
			if r.Locked then
				local b=rowBase(key,3,y,w,53)
				box(label(b,r[2],14,bold,muted),14,5,w-64,22)
				box(label(b,tostring(r.Reason or "Đã khóa"),12,reg,dim),14,26,w-48,19)
				icon(b,"close",w-24,26,15,dim)
				return y+60
			end
			if kind=="section" then
				local snug=CFG.Adaptive and compact and r.Box and r[3]==""
				local h=r[3]~="" and 56 or (snug and 36 or 39)
				local b,edge=rowBase(key,3,y,w,h)
				b.BackgroundTransparency,edge.Transparency=1,1
				if r.Icon then icon(b,r.Icon,20,h/2,19,violet)
				else box(frame(b,"Mark",1,violet,true),6,h/2-9,4,18) end
				local x=r.Icon and 38 or 18
				box(label(b,r[2],16,heavy),x,r[3]~="" and 5 or (h-25)/2,w-x-42,25)
				if r[3]~="" then box(label(b,r[3],12,reg,muted),x,29,w-x-42,18) end
				if r.Collapsible then
					local chevron=icon(b,"next",w-22,h/2,16,violet)
					rows[key].arrow=chevron
					chevron.Rotation=r.Expanded and 90 or 0
					b.Activated:Connect(function() r.Handle:ToggleExpanded() end)
				else b.Active,b.Selectable=false,false end
				return y+h+(snug and 1 or 5)
			end
			if kind=="code" then
				local text=r.Code
				local size=r.FontSize
				local contentH=ui.wrapHeight(text,w-48,size)
				local h=clamp(r.Height or contentH+17,54,310)
				local b=rowBase(key,3,y,w,h+57)
				box(label(b,r[2],15,bold),14,7,w-118,29)
				local view=box(scrolling(b,"CodeScroll"),12,43,w-24,h)
				local textHeight=max(h,contentH+25)
				view.CanvasSize=at(0,textHeight)
				local source=box(textBox(view,"Source",""),0,0,w-29,textHeight)
				source.Font,source.TextSize,source.Text=Enum.Font.Code,size,text
				source.MultiLine,source.TextWrapped,source.TextTruncate=true,true,Enum.TextTruncate.None
				source.TextXAlignment,source.TextYAlignment=Enum.TextXAlignment.Left,Enum.TextYAlignment.Top
				source.ClipsDescendants=true
				make("UIPadding",source,{PaddingLeft=UDim.new(0,10),PaddingTop=UDim.new(0,7),PaddingRight=UDim.new(0,10)})
				source:GetPropertyChangedSignal("Text"):Connect(function()
					if source.Text~=r.Code then source.Text=r.Code end
				end)
				if r.CanCopy then
					local copy=box(button(b,"Copy"),w-98,6,86,32)
					copy.BackgroundColor3,copy.BackgroundTransparency=violet,.84
					roundBox(copy,9)
					label(copy,"Sao chép",12,bold,violet).TextXAlignment=Enum.TextXAlignment.Center
					press(copy,function() r.Handle:Copy() end,.84)
				end
				return y+h+65
			end
			if kind=="paragraph" then
				local b=rowBase(key,3,y,w,60)
				if r.Color then ui.paint(b,r.Color) end
				local cy=12
				if r.Thumbnail and r.Thumbnail~="" then
					local h=clamp(r.ThumbnailHeight or math.floor(w*.34),56,245)
					local banner=box(image(b,"Thumbnail",asset(r.Thumbnail)),12,cy,w-24,h)
					banner.ScaleType=Enum.ScaleType.Crop
					roundBox(banner,10)
					cy+=h+11
				end
				local x=14
				local side=0
				if r.Image and r.Image~="" then
					side=clamp(r.ImageSize or 52,24,min(110,w*.32))
					local url=asset(r.Image)
					if url~="" then
						local art=box(image(b,"Image",url),14,cy,side,side)
						roundBox(art,11)
					else
						icon(b,r.Image,14+side/2,cy+side/2,side,violet)
					end
					x+=side+12
				end
				box(label(b,r[2],15,heavy),x,cy,w-x-14,21)
				local lines=ui.wrapHeight(r[3],w-x-14,13)
				local note=box(label(b,r[3],13,reg,muted),x,cy+24,w-x-14,lines)
				note.Visible=lines>0
				note.TextWrapped,note.TextYAlignment,note.TextTruncate=true,Enum.TextYAlignment.Top,Enum.TextTruncate.None
				cy+=max(side,24+lines)+11
				local cols=min(max(1,#r.Buttons),w>=430 and 3 or (w>=275 and 2 or 1))
				local bw=(w-24-7*(cols-1))/cols
				for i,def in ipairs(r.Buttons) do
					local bx=12+((i-1)%cols)*(bw+7)
					local by=cy+math.floor((i-1)/cols)*43
					local btn=box(button(b,"Action"..i),bx,by,bw,36)
					local primary=def.Variant=="Primary" or (i==1 and not def.Variant)
					btn.BackgroundColor3,btn.BackgroundTransparency=primary and violet or white,primary and .06 or .92
					if def.Color then ui.paint(btn,def.Color) end
					roundBox(btn,10)
					local fg=primary and ink or white
					if def.Icon then icon(btn,def.Icon,17,18,15,fg) end
					local inset=def.Icon and 27 or 6
					box(label(btn,tostring(def.Title or i),12,bold,fg),inset,0,bw-inset-6,36).TextXAlignment=Enum.TextXAlignment.Center
					btn.Activated:Connect(function()
						if not ui.blocked(r) and not def.Locked then ui.callback(def,r.Handle) end
					end)
				end
				if #r.Buttons>0 then cy+=math.ceil(#r.Buttons/cols)*43+4 end
				b.Size=at(w,cy)
				return y+cy+8
			end
		end
		local function renderRow(r,y,w,group)
			local key,kind = r[1],r[5]
			if r.Locked or kind=="section" or kind=="code" or kind=="paragraph" or kind=="space" or kind=="divider" then
				return ui.richRow(r,y,w)
			elseif kind=="slider" then
				return y+slider(r,3,y,w)
			elseif kind=="color" then
				return picker(r,y,w)
			elseif kind=="input" then
				local h = (r[3]~="" and 99 or 80)+(r.Multiline and r.Height-35 or 0)
				local b = rowBase(key,3,y,w,h)
				box(label(b,r[2],15,bold),14,5,w-28,23)
				if r[3]~="" then box(label(b,r[3],12,reg,muted),14,27,w-28,17) end
				local size=r.Multiline and r.Height or 35
				local field=box(textBox(b,"Input",ui.tr(r.Placeholder)),12,h-size-10,w-24,size)
				if r.Multiline then
					field.MultiLine,field.TextWrapped,field.TextTruncate=true,true,Enum.TextTruncate.None
					field.TextXAlignment,field.TextYAlignment=Enum.TextXAlignment.Left,Enum.TextYAlignment.Top
					make("UIPadding",field,{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9),PaddingTop=UDim.new(0,7)})
				end
				if not r.Multiline then
					make("UIPadding",field,{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
				end
				field.ClearTextOnFocus = r.ClearTextOnFocus
				ui.rows[key] = function() field.Text=settings[key] end
				ui.rows[key]()
				if r.OnChange then
					field:GetPropertyChangedSignal("Text"):Connect(function()
						if field.Text~=settings[key] and not ui.blocked(r) and khanhlyHUB:SetValue(key,field.Text) then
							if type(r.OnChange)=="function" then ui.callback({Callback=r.OnChange},field.Text) end
						end
					end)
				end
				field.FocusLost:Connect(function()
					if not alive or not field.Parent then return end
					if not khanhlyHUB:SetValue(key,field.Text) then
						ui.rows[key]()
						notify("Giá trị nhập không hợp lệ")
					end
				end)
				return y+h+7
			elseif kind=="key" then
				local b = rowBase(key,3,y,w,58)
				box(label(b,r[2],15,bold),15,7,w-137,22)
				box(label(b,r[3]~="" and r[3] or "Chạm để đổi phím",12,reg,muted),15,29,w-137,20)
				local badge = box(frame(b,"Binding",2,ink,10),w-113,12,99,34)
				local code = label(badge,"",13,bold,violet)
				code.TextXAlignment = Enum.TextXAlignment.Center
				ui.rows[key] = function() code.Text = ui.capture==r and "Nhấn phím…" or settings[key] end
				ui.rows[key]()
				b.Activated:Connect(function()
					if transition or input or ui.drawer then return end
					local last = ui.capture
					ui.stopCapture()
					if last~=r then ui.capture=r ui.rows[key]() end
				end)
				return y+65
			end
			return addOption(r,y,w,group)
		end

		local function colorField(parent,x,y,w,name,key)
			local code = settings[key]
			local bg = box(frame(parent,"Color",2,ink,10),x,y,w,40)
			local swatch = box(frame(bg,"Sample",1,ui.parseColor(code),true),10,11,18,18)
			stroke(swatch,white,.67)
			box(label(bg,name,12,bold,muted),35,0,w-109,40)
			local field = make("TextBox",bg,{Name=key.."Hex",
				BackgroundTransparency=1,Text="#"..code,TextSize=13,Font=bold,TextColor3=white,ZIndex=3,
				ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Right,AutoLocalize=false})
			box(field,w-85,0,75,40)
			field.FocusLost:Connect(function()
				if not field.Parent or not alive then return end
				local nextCode = field.Text:upper():match("^%s*#?(%x%x%x%x%x%x)%s*$")
				field.Text = "#"..code
				if not nextCode then
					khanhlyHUB:Notify({Type="Error",Title="Mã màu chưa hợp lệ",Content="Nhập 6 ký tự, ví dụ #FA96BC."})
				elseif nextCode~=code then
					khanhlyHUB:SetValue(key,nextCode)
				end
			end)
		end
		local function themePanel(r,y,w)
			local themeBox = rowBase(r[1],3,y,w,211)
			box(label(themeBox,r[2],15,bold),14,5,w-134,24)
			local badge = box(label(themeBox,settings.Theme,12,bold,violet),w-114,5,100,24)
			badge.TextXAlignment = Enum.TextXAlignment.Right
			local n=#ui.presets
			local cols=min(n,max(1,math.floor((w-22)/44)))
			local extra=48*math.floor((n-1)/cols)
			themeBox.Size=at(w,211+extra)
			local pw=(w-28-(cols-1)*6)/cols
			local compactTiles=portrait or pw<75
			for i,preset in ipairs(ui.presets) do
				local tile = box(button(themeBox,"Preset"..i),14+(pw+6)*((i-1)%cols),34+48*math.floor((i-1)/cols),pw,42)
				local sample = ui.parseColor(preset[3])
				local selected = preset[1]==settings.Theme
				roundBox(tile,11)
				tile.BackgroundColor3 = ui.parseColor(preset[2]):Lerp(sample,.14)
				stroke(tile,sample,selected and 0 or .75,selected and 1.7 or 1)
				local ball = box(frame(tile,"Color",1,sample,true),pw/2-(compactTiles and 9 or 29),12,18,18)
				if selected then icon(ball,"check",9,9,13,ink) end
				if not compactTiles then box(label(tile,preset[1],12,bold),pw/2-4,0,pw/2+3,42) end
				tile.Activated:Connect(function() khanhlyHUB:SetTheme(preset[1]) end)
			end
			local half = (w-36)/2
			colorField(themeBox,14,86+extra,half,"Nền","MainColor")
			colorField(themeBox,22+half,86+extra,half,"Nhấn","Accent")
			box(label(themeBox,"Màu chuyển tab",13,bold),14,130+extra,w-28,22)
			colorField(themeBox,14,157+extra,half,"1 · 3","StripeA")
			colorField(themeBox,22+half,157+extra,half,"2 · 4","StripeB")
			return y+220+extra
		end
		-- Bìa mặc định vẽ bằng GUI để dùng ngay cả khi chưa cung cấp ID ảnh.
		local function cover(p,def)
			local mark,a,b,style=def.Mark,def.Color,def.Secondary,def.Style
			local artLayer = frame(p,"Illustration")
			local function star(x,y,r)
				line(artLayer,x-r,y,x+r,y,1.3,white,2)
				line(artLayer,x,y-r*1.3,x,y+r*1.3,1.3,white,2)
			end
			local function dot(x,y,r,c,z,alpha)
				box(frame(artLayer,"Dot",z,c,true),x-r,y-r,2*r,2*r).BackgroundTransparency = alpha or 0
			end
			if style=="Beach" then
				grad(p,rgb(47,153,246),rgb(255,236,188),90)
				dot(56,26,16,white,1,.76)
				dot(56,26,11,rgb(255,240,174),2)
				box(frame(artLayer,"Sea",3,rgb(36,176,209)),0,43,83,18)
				box(frame(artLayer,"Beach",2,rgb(255,219,158),13),0,53,83,30)
				for i=1,4 do
					line(artLayer,46+i,42+i*4,64-i,42+i*4,1.4,white,4)
				end
				local palm = rgb(28,63,78)
				line(artLayer,17,67,21,43,4,palm,5)
				line(artLayer,21,43,20,29,3.5,palm,5)
				for _,leaf in ipairs({{10,24,5,27},{12,32,8,40},{26,22,35,19},{32,30,40,37},{29,36,30,43},{17,20,11,15}}) do
					line(artLayer,20,29,leaf[1],leaf[2],4.5,palm,5)
					line(artLayer,leaf[1],leaf[2],leaf[3],leaf[4],2.8,palm,5)
				end
			else
				grad(p,b:Lerp(ink,.35),a,63)
				dot(42,42,34,white,1,.91)
				dot(42,42,27,white,1,.84)
				star(13,22,3)
				star(67,12,2)
				star(65,68,3)
				if style=="Bubbles" then
					for _,v in ipairs({{14,59,3},{20,50,1.4},{63,22,2.8},{55,16,1.4}}) do
						dot(v[1],v[2],v[3],white,2,.36)
					end
				elseif style=="Snow" then
					for i=1,10 do dot(6+(i*19)%70,9+(i*29)%65,1.3,white,2,.26) end
				elseif style=="Crossed" then
					local sword = icon(artLayer,"Farm",42,42,52,rgb(216,186,255),3)
					sword.Rotation = 90
				end
				local depth = icon(artLayer,mark,42,45,53,b:Lerp(ink,.55),4)
				local glyph = icon(artLayer,mark,42,42,53,white,5)
				if def.Tilt then glyph.Rotation,depth.Rotation = -19,-19 end
			end
			local url=def.Image and normalizeAsset(def.Image) or asset(def[1])
			if url~="" then
				local img = image(p,"EventCover",url,6)
				img.ScaleType = Enum.ScaleType.Crop
				roundBox(img,14)
				local function loaded() artLayer.Visible = not img.IsLoaded end
				img:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
				loaded()
			end
		end
		local function eventCard(event,x,y,w,h)
			local key,name,description=event[1],event[2],event[3]
			local a,b=event.Color,event.Secondary
			local card,edge = rowBase(key,x,y,w,h,white)
			grad(card,rgb(28,25,41),ink:Lerp(b,.34),-18)
			local side = h-22
			local artBox = box(frame(card,"Art",2,white,14),w-side-11,11,side,side)
			if settings.Art then cover(artBox,event) end
			artBox.Visible = settings.Art
			local tw = w-(settings.Art and side+39 or 30)
			local nameLabel = box(label(card,name,17,heavy),15,21,tw,39)
			nameLabel.TextWrapped,nameLabel.TextTruncate = true,Enum.TextTruncate.None
			nameLabel.TextYAlignment = Enum.TextYAlignment.Center
			local desc = box(label(card,description,12,reg,muted),15,62,tw,h-67)
			desc.TextWrapped,desc.TextYAlignment = true,Enum.TextYAlignment.Top
			local pinIcon,tint = icon(card,"star",22,15,13,a)
			local status = box(label(card,"",10,bold,a),35,6,tw-13,18)
			local function paint()
				local on = settings[key]
				status.Text = on and "ĐANG THEO DÕI" or "SỰ KIỆN"
				tint(a,on and 0 or .32)
				edge.Thickness,edge.Color,edge.Transparency = on and 2 or 1,on and a or violet,on and .06 or .61
			end
			ui.rows[key] = paint
			card.MouseLeave:Connect(function() task.defer(function() if card.Parent then paint() end end) end)
			card.Activated:Connect(function()
				if input or transition or ui.drawer or hidden then return end
				if khanhlyHUB:SetValue(key,not settings[key]) and pinIcon.Parent then
					tween(pinIcon,.38,{Rotation = settings[key] and 72 or 0},Enum.EasingStyle.Back)
				end
			end)
			paint()
		end
		-- Giữ nguyên các control và kết nối khi xếp nhóm. Chỉ di chuyển hàng,
		-- thay chiều cao vùng cắt và xoay mũi tên trong lúc chuyển động.
		local lastPage,blocks,sections
		local function move(node,host,y)
			if node.Parent~=host then node.Parent=host end
			if node.Position.Y.Offset~=y then node.Position=at(node.Position.X.Offset,y) end
		end
		local function flow(items,host,y)
			for _,part in ipairs(items) do
				local start=y
				for _,row in ipairs(part.nodes) do
					move(row.node,host,start+row.offset)
					row[1]=start
				end
				y+=part.h
				if part.children then
					local t=part.t
					local f=t*t*(3-2*t)
					if part.arrow then part.arrow.Rotation=90*f end
					if t<1 then
						local clip=part.clip
						if not clip then
							clip=frame(host,"Fold_"..part.key,4)
							clip.ClipsDescendants=true
							clip.Interactable=false
							part.clip=clip
						end
						if clip.Parent~=host then clip.Parent=host end
						local lift=8*(1-f)
						local height=(flow(part.children,clip,-lift)+lift)*f
						clip.Visible=height>0
						box(clip,0,y,list.Size.X.Offset-5,height)
						y+=height
					else
						y=flow(part.children,host,y)
						if part.clip then part.clip.Visible=false end
					end
				end
				if part.bg then
					move(part.bg,host,start)
					part.bg.Size=at(part.bg.Size.X.Offset,y-start+2)
					y+=10
				end
			end
			return y
		end
		local function arrangeRows(top)
			local height=flow(blocks,list,4)+3
			list.CanvasSize=at(0,height)
			local target=clamp(top,0,max(0,height-list.Size.Y.Offset))
			if list.CanvasPosition.Y~=target then list.CanvasPosition=v2(0,target) end
		end
		function ui.tickSections(dt)
			local moving=false
			for r,p in pairs(sections) do
				local goal=r.Expanded and 1 or 0
				if p.t~=goal then
					local step=settings.Motion and dt/(r.Expanded and .32 or .27) or 1
					p.t+=clamp(goal-p.t,-step,step)
					if abs(goal-p.t)<.0001 then p.t=goal else moving=true end
				end
			end
			ui.sliding=moving
			arrangeRows(list.CanvasPosition.Y)
		end
		function ui.changeSection(r,on)
			local hadArrow=r.Collapsible
			r.Collapsible,r.Expanded=true,on
			if ui.drawer then ui.closeDrawer(true) end
			if pageIndex~=r.Tab.Index then return true end
			if not hadArrow or not sections[r] then return ui.repaint(r) end
			if input and input.mode=="slider" then ui.cancelPointer() end
			ui.stopCapture()
			if settings.Motion then ui.sliding=true else ui.tickSections(1) end
			return true
		end
		refreshPage = function(focus)
			blocks,sections,ui.sliding={},{},false
			if input and input.mode=="slider" then ui.cancelPointer() end
			if ui.capture then ui.stopCapture() end
			if lastPage then scrollY[lastPage] = list.CanvasPosition.Y end
			table.clear(ui.rows)
			lastPage = pageIndex
			list:ClearAllChildren()
			table.clear(rows)
			if not pageIndex then return end
			local group = tabs[pageIndex][1]
			local w,y = list.Size.X.Offset-12,4
			local tab,controls=tabs[pageIndex],{}
			if focus and ui.entries[focus] then
				local parent=ui.entries[focus].row.Parent
				while parent do parent.Expanded=true parent=parent.Parent end
			end
			for _,r in ipairs(options[group]) do
				if ui.included(r) then table.insert(controls,r) end
			end
			local i=1
			while i<=#controls do
				local first,start=i,y
				local row=controls[i]
				local kind=row[5]
				local part={nodes={}}
				local parent=sections[row.Parent]
				table.insert(parent and parent.children or blocks,part)
				if kind=="section" and row.Box then
					local bg=box(frame(list,"Box_"..row[1],1,violet,16),1,y,w+4,10)
					bg.BackgroundTransparency=.935
					stroke(bg,violet,.64)
					part.bg=bg
				end
				if row.Locked then
					y=ui.richRow(row,y,w)
					i+=1
				elseif kind=="theme" then
					y=themePanel(row,y,w)
					i+=1
				elseif kind=="event" then
					local cols=w>=510 and 2 or 1
					local width=math.floor((w-(cols-1)*12)/cols)
					for col=0,cols-1 do
						local item=controls[i]
						if not item or item.Locked or item.Parent~=row.Parent or item[5]~="event" then break end
						eventCard(item,3+col*(width+12),y,width,105)
						i+=1
					end
					y+=116
				elseif tab.Grid and (kind=="slider" or kind=="toggle" or kind=="dropdown" or kind=="button") then
					local cols=(portrait or w<495) and 1 or 2
					local cw=(w-(cols-1)*10)/cols
					local height=74
					for col=0,cols-1 do
						local item=controls[i]
						if not item or item.Locked or item.Parent~=row.Parent then break end
						local x=3+col*(cw+10)
						if item[5]=="slider" then
							slider(item,x,y,cw)
							if item.Callback and item[3]~="" then height=90 end
						elseif item[5]=="toggle" or item[5]=="dropdown" or item[5]=="button" then
							addOption(item,y,cw,group,x)
						else break end
						i+=1
					end
					y+=height
				else
					y=renderRow(row,y,w,group)
					i+=1
				end
				part.h=y-start
				for j=first,i-1 do
					local item=rows[controls[j][1]]
					if item then
						item.offset=item.node.Position.Y.Offset-start
						table.insert(part.nodes,item)
					end
				end
				if kind=="section" and not row.Locked then
					part.children,part.key={},row[1]
					part.t=row.Expanded and 1 or 0
					part.arrow=rows[row[1]].arrow
					sections[row]=part
				end
			end
			if #controls==0 then
				local hint=box(label(list,"Chưa có tùy chọn",14,reg,muted),3,10,w,44)
				hint.TextXAlignment=Enum.TextXAlignment.Center
			end
			arrangeRows(scrollY[pageIndex] or 0)
			if focus and rows[focus] then
				local target = rows[focus]
				list.CanvasPosition=v2(0,clamp(target[1]-5,0,max(0,list.CanvasSize.Y.Offset-list.Size.Y.Offset)))
				if target[2] then
					target[2].Color,target[2].Transparency = violet,.02
					tween(target[2],.85,{Transparency=.63})
				end
			end
		end
	end

	-- Tìm toàn bộ tab, từng lựa chọn và sự kiện, kể cả khi gõ không dấu.
	local searchLayer = frame(mask,"Search",18)
	searchLayer.Visible = false
	local dismiss = button(searchLayer,"Dismiss",1)
	ui.roundLayer(dismiss)
	dismiss.BackgroundColor3, dismiss.BackgroundTransparency = rgb(7,6,16),.34
	local resultsBox = frame(searchLayer,"Results",2,rgb(27,25,39),18)
	ui.resultsEdge = stroke(resultsBox,violet,.69)
	local results = scrolling(resultsBox,"Matches")
	local field = frame(header,"Field",10,rgb(41,36,57),true)
	field.Visible, field.ClipsDescendants = false,true
	field.AnchorPoint = v2(1,0)
	ui.fieldEdge = stroke(field,violet,.35)
	local query = make("TextBox",field,{Name="Query",Text="",BackgroundTransparency=1,
		TextXAlignment=Enum.TextXAlignment.Left, Font=reg, TextSize=14, TextColor3=white, ClearTextOnFocus=false,
		PlaceholderText="Tìm tab hoặc tùy chọn…", PlaceholderColor3=muted, ZIndex=2,AutoLocalize=false})
	local searchClose = button(field,"Clear")
	searchClose.AnchorPoint, searchClose.Position = v2(1,.5),rel(1,.5)
	local cross = icon(searchClose,"close",0,0,16,white)
	cross.Position = rel(.5,.5)
	local searchWidth,headerSize,fieldRight,filter
	do
		local groups = {a="àáạảãâầấậẩẫăằắặẳẵÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴ", e="èéẹẻẽêềếệểễÈÉẸẺẼÊỀẾỆỂỄ",
				i="ìíịỉĩÌÍỊỈĨ", o="òóọỏõôồốộổỗơờớợởỡÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠ",
				u="ùúụủũưừứựửữÙÚỤỦŨƯỪỨỰỬỮ", y="ỳýỵỷỹỲÝỴỶỸ", d="đĐ"}
		local plain = {}
		for base,variants in pairs(groups) do
			for c in variants:gmatch(utf8.charpattern) do plain[c] = base end
		end
		local function fold(s)
			return (string.lower(s):gsub(utf8.charpattern,plain))
		end
		ui.fold = fold
		local records,first,serial = {},nil,0
		local held,blur
		-- Chạm vào kết quả có thể làm mất tiêu điểm trước khi Roblox phát Activated.
		local function holdResult(i)
			if searching and isPress(i) then held=i end
		end
		local function closeBlur()
			if blur==serial and searching and not held then
				setSearch(false)
			end
		end
		local function lostKeyboard()
			if not searching then return end
			local version=serial
			blur=version
			task.delay(.075,function()
				if alive and serial==version then closeBlur() end
			end)
		end
		results.InputBegan:Connect(holdResult)
		listen(UIS.InputEnded,function(i)
			if i~=held then return end
			held=nil
			local version=serial
			if blur then task.delay(.05,function()
				if alive and serial==version then closeBlur() end
			end) end
		end)
		-- Một số bàn phím hệ thống ẩn mà TextBox vẫn còn tiêu điểm.
		local ok,keyboard=pcall(function() return UIS:GetPropertyChangedSignal("OnScreenKeyboardVisible") end)
		if ok then
			listen(keyboard,function()
				if not searching then return end
				if UIS.OnScreenKeyboardVisible then blur=nil else lostKeyboard() end
			end)
		end
		listen(UIS.WindowFocusReleased,function() if searching then setSearch(false) end end)
		local noMatch = label(results,"Không tìm thấy kết quả",14,reg,muted)
		function ui.reindex()
			for _,r in ipairs(records) do if r.item then r.item:Destroy() end end
			table.clear(records)
			for i,tab in ipairs(tabs) do
				table.insert(records,{i,nil,ui.tr(tab[1]),fold(ui.tr(tab[1]).." "..ui.tr(tab[2]))})
				for _,r in ipairs(options[tab[1]]) do
					if r[5]~="space" and r[5]~="divider" then
						table.insert(records,{i,r[1],ui.tr(r[2]),fold(ui.tr(r[2]).." "..ui.tr(r[3]).." "..ui.tr(tab[1]))})
					end
				end
			end
			ui.searchDirty=false
		end
		ui.searchDirty=true
		function ui.refreshSearchTheme()
			for _,r in ipairs(records) do
				if r.item then
					r.item.BackgroundColor3 = violet
					r.tint(violet,0)
				end
			end
		end
		local function go(r)
			if not alive or not searching then return end
			setSearch(false)
			openTab(r[1],r[2])
		end
		filter = function()
			if not searching then return end
			if ui.searchDirty then ui.reindex() end
			local term = fold(query.Text):match("^%s*(.-)%s*$")
			first = nil
			local count,w = 0, results.Size.X.Offset-8
			for _,r in ipairs(records) do
				if (term=="" and r[2]~=nil) or not r[4]:find(term,1,true) then
					if r.item then r.item.Visible = false end
					continue
				end
				first = first or r
				if not r.item then
					local item = button(results,"Match")
					r.item = item
					roundBox(item,11)
					item.BackgroundColor3 = violet
					local _,tint = icon(item,tabs[r[1]].Icon,21,21,17,violet)
					r.tint = tint
					r.title = label(item,r[3],14,bold)
					r.tag = label(item,r[2] and tabs[r[1]][1] or "Tab",11,reg,muted)
					r.tag.TextXAlignment = Enum.TextXAlignment.Right
					item.InputBegan:Connect(holdResult)
					press(item,function() go(r) end,.98)
				end
				r.item.Visible = true
				r.item.BackgroundTransparency = count==0 and .86 or .98
				box(r.item,1,count*45,w,42)
				box(r.title,40,0,w-116,42)
				box(r.tag,w-76,0,63,42)
				count += 1
			end
			noMatch.Visible = count==0
			box(noMatch,15,0,w-20,45)
			results.CanvasSize,results.CanvasPosition = at(0,max(1,count)*45),v2(0,0)
			local h = min(max(1,count)*45,portrait and 225 or 242,H-headerSize-52)
			resultsBox.Size = at(searchWidth,h+14)
			results.Size = at(searchWidth-14,h)
		end
		setSearch = function(on)
			if not alive or (on and (config.HideSearchBar or ui.modal or ui.gated)) then return end
			if on then ui.stopCapture() end
			if (on and (hidden or transition or ui.drawer or input)) or on==searching then return end
			serial += 1
			local version = serial
			held,blur=nil,nil
			searching,pending,input = on,nil,nil
			ui.grip.Visible=CFG.Resize and not expanded and not on
			if on then
				clearNotice()
				rotateTo(orbit.x)
				local reopening=field.Visible
				field.Visible,searchLayer.Visible,query.Visible = true,true,true
				ui.drawHeader()
				if not reopening then field.Size=at(headerSize,headerSize) end
				query.Text = ""
				filter()
				tween(field,.28,{Size=at(searchWidth,headerSize)})
				resultsBox.Position = at(fieldRight-searchWidth,headerSize+9)
				tween(resultsBox,.22,{Position=at(fieldRight-searchWidth,headerSize+20)})
				query:CaptureFocus()
			else
				query:ReleaseFocus()
				query.Visible,searchLayer.Visible = false,false
				tween(field,.18,{Size=at(headerSize,headerSize)})
				local function done()
					if alive and serial==version then field.Visible=false ui.drawHeader() end
				end
				if settings.Motion then task.delay(.18,done) else done() end
			end
		end
		ui.filter=filter
		query:GetPropertyChangedSignal("Text"):Connect(filter)
		query.FocusLost:Connect(function(enter)
			if not searching then return end
			if enter then
				if first and query.Text:find("%S") then go(first) else setSearch(false) end
			else
				lostKeyboard()
			end
		end)
		dismiss.Activated:Connect(function() setSearch(false) end)
		searchClose.Activated:Connect(function() setSearch(false) end)
	end

	-- Một bảng chọn trượt dùng cho danh sách tab, chọn một và chọn nhiều.
	do
		local layer = frame(mask,"SideMenu",32)
		layer.Visible = false
		local outside = button(layer,"Dismiss",1)
		ui.roundLayer(outside)
		outside.BackgroundColor3 = rgb(0,0,0)
		local body = frame(layer,"Drawer",2,panel,20)
		body.AnchorPoint,body.Active = v2(1,0),true
		local edge = stroke(body,violet,.66)
		local heading = label(body,"",18,heavy)
		local dismissBtn = button(body,"Close",4)
		icon(dismissBtn,"close",18,18,17,white)
		local searchBg = frame(body,"SearchBar",3,ink,11)
		icon(searchBg,"search",20,20,16,muted)
		local find = make("TextBox",searchBg,{Name="Filter",BackgroundTransparency=1,BorderSizePixel=0,
			PlaceholderText="Tìm lựa chọn…",PlaceholderColor3=muted,Text="",TextColor3=white,TextSize=14,
			Font=reg,ClearTextOnFocus=false,AutoLocalize=false,ZIndex=3})
		find.Position,find.Size = at(36,0),UDim2.new(1,-48,1,0)
		local choices = scrolling(body,"Choices")
		local footer = label(body,"",12,reg,muted)
		local clear=button(body,"ClearAll",5)
		local clearText=label(clear,"Bỏ hết",13,bold,violet)
		clearText.TextXAlignment=Enum.TextXAlignment.Center
		roundBox(clear,9)
		clear.BackgroundTransparency=.86
		clear.Activated:Connect(function()
			local state=ui.drawer
			if state and state.clearable then khanhlyHUB:SetValue(state.key,{}) end
		end)
		local version = 0
		function ui.closeDrawer(now)
			version += 1
			local token = version
			ui.drawer = nil
			find:ReleaseFocus()
			if now or not settings.Motion then
				layer.Visible = false
				choices:ClearAllChildren()
			else
				tween(body,.18,{Position=UDim2.new(1,body.Size.X.Offset+8,0,8)})
				tween(outside,.16,{BackgroundTransparency=1})
				task.delay(.18,function()
					if alive and version==token then
						layer.Visible = false
						choices:ClearAllChildren()
					end
				end)
			end
		end
		local function filterOptions()
			local state = ui.drawer
			if not state then return end
			local text = ui.fold(find.Text)
			local count,height=0,0
			for _,choice in ipairs(state.items) do
				local show=choice.text:find(text,1,true)~=nil and (text~="" or not choice.group or choice.group.Opened)
				choice.btn.Visible = show
				if show then
					choice.btn.Position=at(2,2+height)
					height+=choice.btn.Size.Y.Offset+5
					count+=1
				end
			end
			state.empty=count==0
			state.hintText()
			choices.CanvasPosition,choices.CanvasSize = v2(0,0),at(0,height+4)
		end
		function ui.openDrawer(r)
			if r and ui.blocked(r) then return end
			if r and r.Provider and not ui.drawer then
				if not r.Handle:Refresh() then notify("Không thể cập nhật danh sách") return end
				if not alive or r.Dead then return end
			end
			if ui.modal or ui.gated or input or transition or hidden or searching or ui.drawer then return end
			clearNotice()
			ui.stopCapture()
			version += 1
			find.Text = ""
			choices:ClearAllChildren()
			pending = nil
			local key = r and r[1]
			local multi = r and r[5]=="multi"
			local state = {key=key,items={},hint=multi and (r.AllowNone and "Chọn nhiều · có thể bỏ hết" or "Chọn nhiều mục · giữ ít nhất một") or "Chạm bên ngoài để đóng"}
			ui.drawer = state
			local width = min(W-18,portrait and 319 or 296)
			local height = H-16
			local values=r and r.Order or {}
			if not r then
				local visited={}
				for _,tab in ipairs(tabs) do
					for _,marker in ipairs(tab.Markers or {}) do table.insert(values,marker) end
					if not tab.Group then table.insert(values,tab)
					elseif not visited[tab.Group] then
						visited[tab.Group]=true
						table.insert(values,tab.Group)
						for _,child in ipairs(tabs) do
							if child.Group==tab.Group then table.insert(values,child) end
						end
					end
				end
			end
			local searchable=(#values>=4 or r and r.Search==true) and not (r and r.Search==false)
			local top = searchable and 104 or 58
			body.Size,body.Position = at(width,height),UDim2.new(1,width,0,8)
			body.BackgroundColor3,edge.Color = panel,violet
			box(heading,18,10,width-64,36)
			heading.Text = r and ui.tr(r[2]) or "Chuyển tab"
			box(dismissBtn,width-47,10,36,36)
			searchBg.Visible = searchable
			choices.ScrollBarImageColor3 = violet
			box(searchBg,14,54,width-28,40)
			box(choices,12,top,width-24,height-top-36)
			state.clearable=multi and r.AllowNone
			clear.Visible=state.clearable==true
			clear.BackgroundColor3,clearText.TextColor3=violet,violet
			box(clear,width-89,height-34,77,30)
			box(footer,17,height-33,width-(state.clearable and 112 or 34),26)
			function state.hintText()
				if state.empty then footer.Text="Không tìm thấy kết quả"
				elseif state.clearable then
					footer.Text="Đã chọn "..#settings[key].." / "..#r[4].." mục"
					clearText.TextTransparency=#settings[key]==0 and .47 or 0
				else footer.Text=state.hint end
			end
			for _,value in ipairs(values) do
				if type(value)=="table" and value.Space then
					local item=frame(choices,"Space")
					item.Size=at(width-34,value.Space)
					table.insert(state.items,{btn=item,text="",paint=function() end})
				elseif type(value)=="table" and (value.Separator or value.IsGroup) then
					local group=value.IsGroup and value
					local item=button(choices,group and "TabSection" or "Divider")
					item.Size=at(width-34,group and 38 or 25)
					if group then
						roundBox(item,10)
						item.BackgroundColor3,item.BackgroundTransparency=violet,.90
						box(label(item,group.Title,13,heavy,violet),13,0,width-91,38)
						local arrow=icon(item,"next",width-55,19,15,violet)
						local function paint() arrow.Rotation=group.Opened and 90 or 0 end
						paint()
						item.Activated:Connect(function()
							if ui.drawer~=state then return end
							group.Opened=not group.Opened
							paint()
							filterOptions()
						end)
					else
						local name=ui.tr(value.Title or "")
						if name~="" then box(label(item,name,12,bold,muted),12,0,width-62,25)
						else box(frame(item,"Line",1,border),9,12,width-54,1) end
					end
					table.insert(state.items,{btn=item,text="",header=true,paint=function() end})
				else
					local index=not r and value.index
					local meta=r and r.Meta[value] or value
					local text=r and ui.pretty(r,value) or ui.tr(value[1])
					local desc=r and ui.tr(tostring(meta.Desc or meta.Description or "")) or ""
					local item=button(choices,"Pick")
					local iw=width-34
					local ih=desc~="" and 54 or 41
					item.Size=at(iw,ih)
					roundBox(item,10)
					local ico=meta.Icon or meta.Image
					if ico then icon(item,ico,22,ih/2,19,violet) end
					local tx=ico and 42 or 15
					local title=box(label(item,text,14,bold),tx,desc~="" and 4 or 0,iw-tx-38,desc~="" and 24 or ih)
					if desc~="" then box(label(item,desc,12,reg,muted),tx,27,iw-tx-32,20) end
					local check=icon(item,"check",iw-21,ih/2,17,violet)
					local function paint()
						local selected=not r and index==pageIndex or (r and settings[key]==value)
						if multi then selected=table.find(settings[key],value)~=nil end
						check.Visible=selected==true
						item.BackgroundColor3=selected and violet or white
						item.BackgroundTransparency=selected and .8 or .96
						title.TextColor3=meta.Locked and dim or selected and violet or colorOf(meta.Color) or white
					end
					paint()
					table.insert(state.items,{btn=item,text=ui.fold(text.." "..desc.." "..(not r and meta.Group and ui.tr(meta.Group.Title) or "")),paint=paint,group=not r and meta.Group})
					item.MouseEnter:Connect(function() tween(item,.12,{BackgroundTransparency=.82}) end)
					item.MouseLeave:Connect(function()
						tween(item,.12,{BackgroundTransparency=check.Visible and .80 or .96})
					end)
					item.Activated:Connect(function()
						if ui.drawer~=state or meta.Locked or (r and ui.blocked(r)) then return end
						if not r then
							ui.closeDrawer(true)
							if index~=pageIndex then openTab(index) end
							return
						end
						if r.Menu then
							ui.closeDrawer()
							ui.callback(r,value,meta)
						elseif multi then
							local selected=table.clone(settings[key])
							local atIndex=table.find(selected,value)
							if atIndex and #selected==1 and not r.AllowNone then
								footer.Text="Cần giữ ít nhất một lựa chọn"
								return
							end
							if atIndex then table.remove(selected,atIndex) else table.insert(selected,value) end
							khanhlyHUB:SetValue(key,selected)
						else
							ui.closeDrawer()
							khanhlyHUB:SetValue(key,r.AllowNone and settings[key]==value and "" or value)
						end
						ui.callback(meta,value,meta)
					end)
				end
			end
			filterOptions()
			layer.Visible = true
			outside.BackgroundTransparency = 1
			tween(outside,.18,{BackgroundTransparency=.44})
			tween(body,.28,{Position=UDim2.new(1,-8,0,8)})
		end
		outside.Activated:Connect(function() ui.closeDrawer() end)
		dismissBtn.Activated:Connect(function() ui.closeDrawer() end)
		find:GetPropertyChangedSignal("Text"):Connect(filterOptions)
		ui.menu = tool("menu",function() ui.openDrawer(nil) end)
	end
	-- Một nguồn màu cho trang chính, các thẻ, ô tìm kiếm và công tắc.
	do
		local function hex(value)
			if typeof(value)=="Color3" then return value:ToHex():upper() end
			if type(value)=="string" then return value:upper():match("^#?(%x%x%x%x%x%x)$") end
		end
		ui.hex = hex
		function ui.parseColor(code)
			return rgb(tonumber(code:sub(1,2),16),tonumber(code:sub(3,4),16),tonumber(code:sub(5,6),16))
		end
		local function luminance(c) return c.R*.213+c.G*.715+c.B*.072 end
		function ui.applyColors()
			local base = ui.parseColor(settings.MainColor)
			local accent = ui.parseColor(settings.Accent)
			-- Giữ độ tương phản chữ trên nền sáng và nhấn màu tối.
			local light = luminance(base)
			if light>.23 then base = base:Lerp(rgb(0,0,0),1-.23/light) end
			light = luminance(accent)
			if light<.54 then accent = accent:Lerp(white,(.54-light)/(.96-light)) end
			pink,violet = accent,accent
			panel = base:Lerp(white,.076)
			border = base:Lerp(accent,.43)
			mask.BackgroundColor3,shade.BackgroundColor3 = base,base
			ui.homeGrad.Color = ColorSequence.new(base:Lerp(accent,.038),base)
			ui.duskGrad.Color = ColorSequence.new(base:Lerp(accent,.24),base)
			ui.detailGrad.Color = ColorSequence.new(base:Lerp(accent,.115),base)
			ui.pinEdge.Color,ui.dockTile.BackgroundColor3,ui.dockEdge.Color = accent,accent,ui.dockColor or accent
			pin:FindFirstChild("Point").BackgroundColor3 = accent
			pin:FindFirstChild("Needle").BackgroundColor3 = accent
			sidebar.BackgroundColor3 = base:Lerp(white,.035)
			ui.sideEdge.Color = border
			outline.Color = accent
			if ui.paintZoom then ui.paintZoom() end
			if ui.paintStripes then ui.paintStripes() end
			pageBadge.BackgroundColor3,list.ScrollBarImageColor3 = accent,accent
			resultsBox.BackgroundColor3,field.BackgroundColor3 = panel,base:Lerp(white,.12)
			results.ScrollBarImageColor3 = accent
			ui.resultsEdge.Color,ui.fieldEdge.Color = accent,accent
			ui.refreshSearchTheme()
			orbit.dirty = true
		end
		function khanhlyHUB:SetColors(background,accent)
			if not alive then return false end
			local a,b = hex(background),hex(accent)
			if not a or not b then return false,"Mã màu cần đủ 6 ký tự HEX" end
			local name = "Tùy chỉnh"
			for _,preset in ipairs(ui.presets) do
				if preset[2]==a and preset[3]==b then name = preset[1] break end
			end
			if input then ui.cancelPointer() end
			if ui.drawer then ui.closeDrawer(true) end
			local tint=pageBadge:FindFirstChild("UIGradient")
			if tint then tint:Destroy() end
			ui.theme=nil
			ui.homeGrad.Rotation,ui.detailGrad.Rotation=15,62
			local clear=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,0)})
			ui.homeGrad.Transparency,ui.detailGrad.Transparency=clear,clear
			update("MainColor",a)
			update("Accent",b)
			update("StripeA",b)
			update("StripeB",a)
			ui.stripeOverrides=nil
			update("Theme",name,"Settings")
			ui.applyColors()
			if pageIndex then refreshPage() end
			return true
		end
		-- Nhận hai màu xen kẽ hoặc bốn màu độc lập.
		function khanhlyHUB:SetTransitionColors(first,second)
			if not alive then return false end
			local overrides
			if type(first)=="table" and typeof(first)~="Color3" then
				if #first==4 then
					overrides={hex(first[3]),hex(first[4])}
					if not overrides[1] or not overrides[2] then return false,"Màu dải 3 hoặc 4 không hợp lệ" end
				elseif #first~=2 then return false,"Cần 2 hoặc 4 màu" end
				first,second=first[1],first[2]
			end
			local a,b = hex(first),hex(second)
			if not a or not b then return false,"Cần mã HEX hoặc Color3" end
			update("StripeA",a,"Settings")
			update("StripeB",b,"Settings")
			ui.stripeOverrides = overrides
			ui.paintStripes()
			if pageIndex and tabs[pageIndex].HasTheme then refreshPage() end
			return true
		end
		function khanhlyHUB:SetTheme(name)
			if name=="Dark" then name=ui.presets[1][1] end
			for _,preset in ipairs(ui.presets) do
				if name==preset[1] then
					local ok,err=self:SetColors(preset[2],preset[3])
					if ok then
						ui.theme=preset
						if type(preset.Accent)=="table" and preset.Accent.First then ui.paint(pageBadge,preset.Accent) end
						if type(preset.Background)=="table" and preset.Background.First then
							for _,g in ipairs({ui.homeGrad,ui.detailGrad}) do
								g.Color=preset.Background.Color
								g.Rotation=preset.Background.Rotation or 0
								g.Transparency=preset.Background.Transparency
							end
						end
						if settings.Theme~=name then update("Theme",name,"Settings") end
						if pageIndex then refreshPage() end
					end
					return ok,err
				end
			end
			return false,"Không tìm thấy bảng màu"
		end
	end

	-- Tọa độ thiết kế được co đều một lần. Vùng dọc xếp nhân vật trên vòng xoay.
	-- Một bộ điều khiển cho cả thu phóng và ẩn/hiện. Đổi đích giữa chừng không đặt lại tỉ lệ.
	local pos = v2(.5,.5)
	do
		local current,tx,ty = 1,0,0
		local px,py,pendingView=0,0,true
		local boost=0
		local baseline,fit = 1,1
		local function bounds(v,length,screen,oversize)
			local half=length*.5+4
			if half<=screen*.5 then return clamp(v,half,screen-half) end
			if not oversize then return screen*.5 end
			-- Khoảng di chuyển tăng liên tục khi cửa sổ lớn hơn màn hình.
			local margin=min(54,half*2-screen)
			return clamp(v,screen-half-margin,half+min(5,margin))
		end
		function ui.center() pos=mid end
		function ui.startMove(p)
			if p.mode=="dock" then
				p.cx,p.cy=dock.Position.X.Offset,dock.Position.Y.Offset
			else
				p.cx,p.cy=px,py
			end
		end
		function ui.flushGesture(p)
			if not p or not p.delta then return end
			local delta=p.delta
			p.delta=nil
			local a=stage.AbsoluteSize
			if a.X<1 or a.Y<1 then return end
			if p.mode=="dock" then
				local x=bounds(p.cx+delta.X,dock.Size.X.Offset+4,a.X,false)
				local y=bounds(p.cy+delta.Y,dock.Size.Y.Offset+4,a.Y,false)
				dock.Position=at(x,y)
				return
			end
			if p.mode=="resize" then
				local amount=(W*delta.X+H*delta.Y)/max(1,p.unit)
				p.zoom=clamp(p.initial+amount,.5,2.5)
				scale=baseline*p.zoom
				tx=bounds(p.cx,W*scale,a.X,true)
				ty=bounds(p.cy,H*scale,a.Y,true)
			elseif p.mode=="drag" then
				tx=bounds(p.cx+delta.X,W*scale,a.X,true)
				ty=bounds(p.cy+delta.Y,H*scale,a.Y,true)
			else return end
			if not expanded then pos=v2(tx/a.X,ty/a.Y) end
			pendingView=true
		end
		function ui.finishMove(p,cancel)
			if not p.moved then return end
			ui.flushGesture(p)
			if p.mode=="resize" then
				if cancel then
					local a=stage.AbsoluteSize
					pos=v2(p.cx/max(1,a.X),p.cy/max(1,a.Y))
					ui.zoomTarget(true)
				elseif p.zoom then
					-- Một lần ghi thuộc tính và phát Changed khi người dùng thả góc.
					applyZoom(round(p.zoom*10000)/10000)
				end
			end
		end
		local bar=make("CanvasGroup",stage,{Name="ZoomTools",BackgroundColor3=ink,
			GroupTransparency=1,Visible=false,BorderSizePixel=0,ZIndex=13})
		roundBox(bar,true)
		bar.AnchorPoint,bar.Position,bar.Size = v2(.5,1),UDim2.new(.5,0,1,-7),at(262,42)
		local edge=stroke(bar,pink,.23,1.3)
		local function control(name,x,w,text,fn)
			local b=box(button(bar,name,2),x,3,w,36)
			roundBox(b,true)
			b.BackgroundColor3,b.BackgroundTransparency=white,.94
			local l=label(b,text,15,bold,white)
			l.TextXAlignment=Enum.TextXAlignment.Center
			if fn then press(b,fn,.94) end
			return b,l
		end
		local function nudge(delta)
			local z=(expanded and scale/baseline or settings.Zoom)+delta
			if expanded and z>2.5 then
				boost+=delta
				ui.zoomTarget(true)
			else
				khanhlyHUB:SetZoom(clamp(z,.5,2.5))
			end
		end
		control("Minus",4,37,"−",function() nudge(-.1) end)
		local _,percent=control("Fit",44,57,"100%",function() khanhlyHUB:ResetZoom() end)
		control("Plus",104,37,"+",function() nudge(.1) end)
		local pan=control("Pan",144,36,"")
		icon(pan,"menu",18,18,16,white)
		pan.InputBegan:Connect(function(i) begin(i,"drag",window) end)
		local restore=control("Restore",183,36,"",function()
			if expanded then khanhlyHUB:ToggleFullscreen() else khanhlyHUB:ResetZoom() end
		end)
		icon(restore,"shrink",18,18,16,white)
		local mini=control("Hide",222,36,"",function() hide("mini") end)
		line(mini,10,23,26,23,2,white,2)
		line(mini,12,12,24,12,1.7,white,2)
		line(mini,12,12,12,18,1.7,white,2)
		line(mini,24,12,24,18,1.7,white,2)
		local grip=button(mask,"Resize",26)
		grip.Size,grip.AnchorPoint,grip.Position=at(35,35),v2(1,1),UDim2.new(1,-2,1,-2)
		ui.grip=grip
		grip.Visible=CFG.Resize
		local long=line(grip,11,28,28,11,2,pink,2)
		local short=line(grip,19,28,28,19,2,pink,2)
		grip.InputBegan:Connect(function(i)
			if not CFG.Resize or searching or ui.drawer then return end
			begin(i,"resize",grip)
			if input and input.obj==i and input.mode=="resize" then
				input.initial=current/baseline
				input.unit=baseline*(W*W+H*H)/2
				input.cx,input.cy=px,py
			end
		end)
		function ui.paintZoom()
			edge.Color,percent.TextColor3,long.BackgroundColor3,short.BackgroundColor3=pink,pink,pink,pink
			bar.BackgroundColor3=panel
		end
		-- Nhóm nhỏ có kích thước cố định. Không đặt CanvasGroup trên cả cửa sổ.
		local shownPercent
		do
			local idle,amount,eligible=0,0,false
			local hold=clamp(tonumber(config.ZoomToolsDelay) or 4,.5,60)
			local fade=clamp(tonumber(config.ZoomToolsFade) or .35,.08,2)
			local function paint()
				local opacity=amount*amount*(3-2*amount)
				bar.GroupTransparency=1-opacity
				bar.Visible=amount>0
			end
			function ui.wakeZoom()
				if not eligible or hidden or ui.flying then return false end
				idle=0
				if not settings.Motion then
					amount=1
					paint()
				elseif not bar.Visible then
					bar.Visible=true
					bar.GroupTransparency=1-amount
				end
				return true
			end
			function ui.stopZoom()
				idle,amount=0,0
				paint()
			end
			function ui.setZoomEligible(enabled)
				eligible=enabled
				if not enabled or hidden then
					ui.stopZoom()
				else
					ui.wakeZoom()
				end
			end
			-- Khôi phục thanh khi tiêu đề ra ngoài màn hình. Khi ẩn, thanh không bắt thao tác.
			function ui.zoomPointer(i)
				if hidden or not eligible or ui.flying or not i.Position then return end
				local area=stage.AbsoluteSize
				local x,y=i.Position.X-stage.AbsolutePosition.X,i.Position.Y-stage.AbsolutePosition.Y
				if math.abs(x-area.X*.5)<=min(137,area.X*.5) and y>=area.Y-57 and y<=area.Y+3 then
					ui.wakeZoom()
				end
			end
			function ui.tickZoom(dt)
				if not bar.Visible or not eligible or hidden then return end
				if input and (input.mode=="drag" or input.mode=="resize") then idle=0 else idle+=dt end
				local before=amount
				if idle<=hold then
					amount=settings.Motion and min(1,amount+dt/.13) or 1
				else
					amount=settings.Motion and max(0,amount-min(dt,idle-hold)/fade) or 0
				end
				if amount~=before or amount==0 then paint() end
			end
			ui.stopZoom()
		end
		local function showZoom()
			local percentValue=round(scale/baseline*100)
			if shownPercent~=percentValue then
				shownPercent=percentValue
				percent.Text=tostring(percentValue).."%"
			end
			ui.setZoomEligible(CFG.Resize and (expanded or scale>fit or scale>baseline*1.001 or scale<baseline*.8))
		end
		function ui.zoomTarget(animate)
			local a=stage.AbsoluteSize
			if a.X<1 or a.Y<1 then return end
			fit=max(.01,min((a.X-12)/W,(a.Y-12)/H))
			if CFG.Adaptive then
				-- Chừa lề trong SafeArea. Chỉ co đồng đều, giữ nguyên tỉ lệ icon và vùng chạm.
				baseline=max(.01,min(a.X*(portrait and .94 or .90)/W,a.Y*.953/H,1.25,fit))
			else
				baseline=max(.01,min(a.X*(portrait and .93 or .868)/W,a.Y*.923/H,
					config.Size and 1 or CFG.MaxScale,fit))
			end
			-- Giới hạn theo màn hình chỉ áp dụng cho kích thước gốc.
			if not expanded then boost=0 end
			local full=max(fit*1.08,baseline*settings.Zoom*1.15)
			local high=max(2.5,full/baseline+.5)
			scale=expanded and clamp(full+boost*baseline,.5*baseline,high*baseline) or baseline*settings.Zoom
			pendingView=true
			local center=expanded and mid or pos
			tx=bounds(center.X*a.X,W*scale,a.X,true)
			ty=bounds(center.Y*a.Y,H*scale,a.Y,true)
			if not animate or not settings.Motion then
				current,px,py=scale,tx,ty
				window.Position=rel(tx/a.X,ty/a.Y)
			end
			zoomIcon.Visible,shrinkIcon.Visible=not expanded,expanded
			showZoom()
			grip.Visible=CFG.Resize and not expanded and not searching
			if not animate or not settings.Motion then ui.tickView(0) end
		end
		local function approach(v,to,eps,rate,dt)
			if not settings.Motion or abs(v-to)<eps then return to end
			return v+(to-v)*(1-math.exp(-dt*rate))
		end
		-- Dùng lại một lớp nhẹ cho toàn bộ đường bay. Đảo hướng ngay tại tiến độ hiện tại.
		local fold=0
		do
			local duration=clamp(tonumber(config.MinimizeDuration) or .52,.24,1.2)
			local shape=frame(stage,"Fold",14,ink)
			shape.AnchorPoint,shape.Visible,shape.Active=mid,false,true
			local corner=roundBox(shape,24)
			local edge=stroke(shape,pink,1,1.5)
			local iconBox=image(shape,"Emblem","",1)
			iconBox.AnchorPoint=mid
			iconBox.ScaleType=Enum.ScaleType.Crop
			roundBox(iconBox,true)
			local letter=label(iconBox,"K",16,heavy,white)
			letter.TextXAlignment=Enum.TextXAlignment.Center
			local black=rgb(0,0,0)
			local function ease(a,b,t)
				local u=clamp((t-a)/(b-a),0,1)
				return u*u*(3-2*u)
			end
			local function mix(a,b,t) return a+(b-a)*t end
			local function draw(t)
				local target=dock.Position
				local dw,dh=dock.Size.X.Offset,dock.Size.Y.Offset
				local cover=ease(0,.19,t)
				local shrink=ease(.19,.55,t)
				local travel=ease(.39,.85,t)
				local unfold=ease(.79,.94,t)
				local disk=clamp(dh*1.2,44,78)
				local w=mix(mix(W*current,disk,shrink),dw,unfold)
				local h=mix(mix(H*current,disk,shrink),dh,unfold)
				local a=stage.AbsoluteSize
				local lift=min(66,math.abs(px-target.X.Offset)*.16+18,a.Y*.11)
				-- Kể cả khi tâm cửa sổ nằm ngoài màn hình, hình tròn vẫn đi qua vùng nhìn thấy.
				local inset=min(disk*.5,a.X*.5,a.Y*.5)
				local cx=mix(px,clamp(px,inset,a.X-inset),shrink)
				local cy=mix(py,clamp(py,inset,a.Y-inset),shrink)
				local x=mix(cx,target.X.Offset,travel)
				local y=mix(cy,target.Y.Offset,travel)
				y-=4*travel*(1-travel)*min(lift,max(0,y-inset))
				local radius=ui.dockCorner.CornerRadius
				local finalRadius=clamp(radius.Scale*min(dw,dh)+radius.Offset,0,min(dw,dh)*.5)
				local rounding=mix((portrait and 24 or 27)*current,min(w,h)*.5,ease(.19,.5,t))
				corner.CornerRadius=UDim.new(0,round(mix(rounding,finalRadius,unfold)))
				shape.Size=at(max(1,round(w)),max(1,round(h)))
				if a.X>0 and a.Y>0 then shape.Position=rel(x/a.X,y/a.Y) end
				shape.BackgroundColor3=mask.BackgroundColor3:Lerp(black,shrink)
				shape.Rotation=0
				shape.BackgroundTransparency=1-cover
				edge.Color=pink
				edge.Transparency=1-.86*cover
				local tile=ui.dockTile
				local finalSize=tile.Size.X.Offset
				local side=mix(disk*.82,finalSize,unfold)
				local offsetX=tile.Position.X.Offset+finalSize*.5-dw*.5
				iconBox.Position=UDim2.new(.5,round(offsetX*unfold),.5,0)
				iconBox.Size=at(round(side),round(side))
				iconBox.BackgroundColor3=pink
				local alpha=1-ease(.12,.38,t)
				iconBox.BackgroundTransparency=alpha
				iconBox.ImageTransparency=alpha
				letter.TextTransparency=alpha
				letter.Visible=iconBox.Image=="" or not iconBox.IsLoaded
				shape.Visible=true
				window.Visible=t<.19 and orbit.radius~=nil
			end
			-- Một hình duy nhất. Lấy nghiệm lò xo theo thời gian thay vì cộng dồn
			-- từng khung hình, để thao tác đảo chiều luôn đi qua cùng một điểm.
			ui.hideDuration=clamp(tonumber(config.HideDuration) or duration*2.1,.75,1.8)
			ui.liquidPath=false
			ui.drawDrop=(function()
				local function spring(u,zeta,omega)
					if u<=0 then return 0 end
					if u>=1 then return 1 end
					local k=math.sqrt(1-zeta*zeta)
					local phase=u*omega*.31
					local rest=math.exp(-zeta*phase)*(math.cos(k*phase)+zeta/k*math.sin(k*phase))
					return 1-rest*(1-ease(.74,1,u))
				end
				return function(t)
					local a=stage.AbsoluteSize
					local dw,dh=dock.Size.X.Offset,dock.Size.Y.Offset
					local dx,dy=dock.Position.X.Offset,dock.Position.Y.Offset
					local sw,sh=W*current,H*current
					local disk=clamp(min(dw,dh)*.44,13,32)
					local head=clamp(min(sw,sh)*.16,40,76)
					local gather=ease(.135,.42,t)
					local inset=min(head*.5,a.X*.5,a.Y*.5)
					local ax=mix(px,clamp(px,inset,a.X-inset),gather)
					local ay=mix(py,clamp(py,inset,a.Y-inset),gather)
					local x,y,angle=ax,ay,0
					local w,h=mix(sw,head,gather),mix(sh,head,gather)
					local r=mix((portrait and 24 or 27)*current,min(w,h)*.5,gather)
					if t>=.42 then
						-- Bézier bậc hai. Đạo hàm cho hướng và tốc độ theo pixel/giây.
						local u=clamp((t-.42)/.29,0,1)
						local p=u*u*(3-2*u)
						local vx,vy=dx-ax,dy-ay
						local distance=math.sqrt(vx*vx+vy*vy)
						local lift=min(66,distance*.17,a.Y*.12,max(0,(ay+dy-2*inset)*.25))
						x,y=mix(ax,dx,p),mix(ay,dy,p)-4*lift*p*(1-p)
						local tangent=vy-4*lift*(1-2*p)
						local speed=math.sqrt(vx*vx+tangent*tangent)*6*u*(1-u)/(.29*ui.hideDuration)
						local stretch=clamp(speed/1800,0,.32)*(1-ease(.72,.96,p))
						local size=mix(head,disk,p)*(1+.28*math.sin(p*math.pi)*min(1,distance/120))
						w,h=size*(1+stretch),size*(1-.28*stretch)
						if stretch>0 then angle=math.deg(math.atan2(tangent,vx)) end
						r=h*.5
					end
					-- Dừng tròn tại tâm OPEN rồi mới nở. Hai trục có độ giảm chấn riêng.
					if t>=.77 then
						local u=(t-.77)/.17
						local sx,sy=spring(u,.72,22),spring(u,.78,22)
						w=mix(disk,dw,sx)
						h=mix(disk,dh,sy)
						-- Chỉ giới hạn phần nảy dư nếu nút đang nằm sát mép.
						w=min(w,max(dw,2*min(dx,a.X-dx)-2))
						h=min(h,max(dh,2*min(dy,a.Y-dy)-2))
						local cr=ui.dockCorner.CornerRadius
						local target=clamp(cr.Scale*min(dw,dh)+cr.Offset,0,min(dw,dh)*.5)
						r=mix(min(w,h)*.5,target,ease(0,.85,u))
					end
					if a.X>0 and a.Y>0 then
						shape.Position=rel(x/a.X,y/a.Y)
						shape.Size=rel(w/a.X,h/a.Y)
					end
					shape.Rotation=angle
					corner.CornerRadius=UDim.new(clamp(r/max(1,min(w,h)),0,.5),0)
					shape.BackgroundColor3=black
					shape.BackgroundTransparency=1-ease(0,.135,t)
					edge.Transparency=1
					iconBox.Visible=false
					window.Visible=t<.135 and orbit.radius~=nil
					shape.Visible=true
				end
			end)()
			function ui.foldStep(dt)
				local target=hidden and 1 or 0
				if fold~=target then
					if settings.Motion then
						if fold==0 then ui.liquidPath=true elseif fold==1 then ui.liquidPath=false end
						local seconds=ui.liquidPath and ui.hideDuration or duration
						fold=clamp(fold+(hidden and 1 or -1)*dt/seconds,0,1)
					else fold=target end
				end
				ui.flying=fold~=target
				if ui.flying then
					if fold>=.94 then
						shape.Visible=false
						window.Visible=false
						ui.fadeDock(1-ease(.94,1,fold),not ui.liquidPath)
						dock.Visible=true
					else
						dock.Visible=false
						if ui.liquidPath then
							ui.drawDrop(fold)
						else
							iconBox.Visible=true
							if iconBox.Image~=ui.dockURL then iconBox.Image=ui.dockURL end
							draw(fold)
						end
					end
				elseif shape.Visible or ui.toggling then
					shape.Visible=false
					shape.Rotation=0
					ui.fadeDock(0)
					window.Visible=not hidden and orbit.radius~=nil
					dock.Visible=hidden
					ui.toggling=false
					if not hidden then showZoom() end
				end
				return ui.flying
			end
		end
		function ui.tickView(dt)
			if input and input.delta then
				ui.flushGesture(input)
				if input.mode=="resize" then showZoom() end
			end
			if not pendingView then return end
			local moving=input and (input.mode=="drag" or input.mode=="resize")
			local rate=moving and 50 or 24
			current=approach(current,scale,.00008,rate,dt)
			if px~=tx or py~=ty then
				px,py=approach(px,tx,.08,rate,dt),approach(py,ty,.08,rate,dt)
				local a=stage.AbsoluteSize
				if a.X>0 and a.Y>0 then window.Position=rel(px/a.X,py/a.Y) end
			end
			if abs(uiScale.Scale-current)>.000001 then uiScale.Scale=current end
			local animating=ui.foldStep(dt)
			pendingView=animating or px~=tx or py~=ty or current~=scale
		end
		function ui.visibility()
			pendingView=true
			ui.toggling=true
			if hidden then ui.stopZoom() end
			ui.tickView(0)
		end
	end
	-- Chỉ bố trí lại thanh tiêu đề khi cập nhật tag, giữ nguyên danh sách và bàn phím.
	function ui.drawHeader()
		local m=ui.headerMetrics
		if not m then return end
		local covered=field.Visible
		local hideLeft=covered and (portrait or fieldRight-searchWidth<20+headerSize*2+6)
		local right=m.right
		if ui.layoutTop then right=ui.layoutTop(right,m.y,headerSize,m.gap) end
		if covered then
			for _,item in ipairs(ui.top) do item.Node.Visible=false end
			if ui.more then ui.more.Visible=false end
		end
		for _,k in ipairs({"close","grow","minus","search"}) do
			tools[k].Visible=not (covered and (portrait or k=="search"))
				and (k~="grow" or CFG.Resize) and (k~="search" or not config.HideSearchBar)
		end
		ui.menu.Visible=not hideLeft and pageIndex~=nil
		backBtn.Visible=ui.menu.Visible
		dragger.Visible=not covered
		brand.Visible,logo.Visible=not pageIndex,not pageIndex
		box(dragger,0,0,right,header.Size.Y.Offset)
		logo.Position=at(31,m.y+headerSize/2)
		box(brand,54,m.y,max(0,right-60),headerSize)
		zoomIcon.Visible,shrinkIcon.Visible=not expanded,expanded
	end
	local arrangePage
	do
		local function arrangeHome()
			local tall,short = portrait,compact
			local heroHeight = tall and 318 or H
			local ah = heroHeight*CFG.Seat
			local aw = ah*CFG.Cell.X/CFG.Cell.Y
			local centerX = tall and 93 or W*.237
			box(art,centerX-aw/2,heroHeight-ah,aw,ah)
			box(shade,0,heroHeight*.52,W,heroHeight*.48+1)
			box(ticker,0,tall and 64 or 46,W,66)
			local sx,sy = tall and 199 or 22,tall and 118 or 54
			box(charTitle,sx,sy,151,17)
			box(charSub,sx,sy+16,151,15)
			local gy = tall and 189 or H-110
			box(gameTitle,sx,gy,tall and 151 or W*.48,34)
			gameTitle.Text=ui.tr(CFG.Game)
			gameTitle.TextSize = clamp(math.floor(26*gameTitle.Size.X.Offset/max(1,measure(gameTitle.Text,26,heavy))),14,26)
			gameTitle.TextWrapped = tall
			gameTitle.TextYAlignment = Enum.TextYAlignment.Center
			box(gameSub,sx,gy+34,tall and 151 or W*.49,tall and 34 or 19)
			gameSub.TextWrapped = tall
			gameSub.Text = ui.tr(CFG.Author)
			local nextX = sx
			for i,group in ipairs(socials) do
				local b,node,title = table.unpack(group)
				local bw = tall and 42 or group[4]
				local bh = tall and 38 or (short and 34 or 31)
				box(b,nextX,tall and 263 or H-bh-19,bw,bh)
				node.Position = at(tall and bw/2 or 16,bh/2)
				title.Visible = not tall
				box(title,28,0,bw-29,bh)
				nextX += bw+6
			end
			local left,top = tall and 0 or round(W*.535),tall and heroHeight or 0
			box(wheel,left,top,W-left,H-top)
			local o = orbit
			o.radius,o.cy,o.cx = tall and 332 or 454,(H-top)*.503,tall and 53 or W*.571-left
			o.pitch = tall and 55 or (short and 57 or 66)
			o.dirty,o.selected = true,0
			for i,f in ipairs({track,outer}) do
				local radius = o.radius-(i-1)*103
				box(f,o.cx+o.radius-radius,o.cy-radius,radius*2,radius*2)
			end
			box(pin,o.cx-9.5,o.cy-9.5,19,19)
			paintWheel()
		end
		arrangePage = function()
			local tab=pageIndex and tabs[pageIndex]
			local sidebarOn = tab and not portrait and settings.Telemetry and not tab.Wide and H>=337 and W-CFG.Side>=390
			sidebar.Visible,miniStats.Visible = sidebarOn==true,not sidebarOn and settings.Telemetry and (not tab or not tab.Grid)
			local top = headerSize+21
			local pad = portrait and 15 or 21
			box(pageTop,pad,top,W-2*pad,48)
			box(pageBadge,0,2,42,42)
			box(pageTitle,53,-1,W-2*pad-141,27)
			pageTitle.TextSize = portrait and 21 or 24
			box(pageSub,53,26,W-2*pad-141,19)
			box(pagePrev,W-2*pad-79,6,36,36)
			box(pageNext,W-2*pad-36,6,36,36)
			local y = top+59
			local bottom = miniStats.Visible and 40 or 13
			box(list,pad-3,y,W-2*pad+6-(sidebarOn and CFG.Side+14 or 0),H-y-bottom)
			box(sidebar,W-pad-CFG.Side,y+4,CFG.Side,201)
			box(miniStats,pad,H-37,W-pad*2,28)
			if ui.smallUser then
				ui.smallUser.Visible=not sidebarOn and settings.Telemetry
				if ui.smallUser.Visible then
					box(ui.smallUser,W-pad-116,top+8,32,32)
					pageTitle.Size,pageSub.Size=at(W-2*pad-178,27),at(W-2*pad-178,19)
				end
			end
		end
		layout = function(animate)
			local a = stage.AbsoluteSize
			if a.X<1 or a.Y<1 then return end
			if not hidden and not ui.flying then window.Visible = true end
			portrait = a.X/a.Y < 1.03
			compact = not portrait and (a.Y<410 or a.X<680)
			W=clamp(round(a.X*CFG.Size.X.Scale+CFG.Size.X.Offset),510,1260)
			H=clamp(round(a.Y*CFG.Size.Y.Scale+CFG.Size.Y.Offset),310,860)
			if portrait then
				W,H=360,620
			elseif CFG.Adaptive then
				-- Màn ngang thấp dùng 610 × 354. Mở rộng dần tới 680 × 420 trên PC.
				local room=clamp(min((a.Y-572)/148,(a.X-880)/320),0,1)
				W,H=610+round(70*room),354+round(66*room)
				compact=H<390
			end
			window.Size = at(W,H)
			for _,corner in ipairs(ui.corners) do
				corner.CornerRadius=UDim.new(0,portrait and 24 or 27)
			end
			if ui.modal then ui.modal:Fit() end
			if ui.video then ui.video:FindFirstChild("UICorner").CornerRadius=UDim.new(0,portrait and 24 or 27) end
			ui.placeDock()
			ui.zoomTarget(animate and not hidden)
			ui.reflowNotices()
			if ui.drawer then ui.closeDrawer(true) end
			headerSize = (CFG.Adaptive or compact or portrait) and 38 or 33
			local gap = portrait and 5 or 6
			local top = (CFG.Adaptive or compact) and 8 or 12
			local right = W-(portrait and 11 or 14)
			header.Size = at(W,headerSize+top+5)
			local nextX = right
			for _,k in ipairs({"close","grow","minus","search"}) do
				local visible = (k~="grow" or CFG.Resize) and (k~="search" or not config.HideSearchBar)
				tools[k].Visible = visible
				if visible then
					box(tools[k],nextX-headerSize,top,headerSize,headerSize)
					nextX -= headerSize+gap
				end
			end
			ui.headerMetrics={right=nextX,y=top,gap=gap}
			box(backBtn,14,top,headerSize,headerSize)
			box(ui.menu,20+headerSize,top,headerSize,headerSize)
			fieldRight = tools.search.Position.X.Offset+headerSize
			if portrait then fieldRight = right end
			searchWidth = min(fieldRight-12,338)
			field.Position = at(fieldRight,top)
			field.Size = at(searching and searchWidth or headerSize,headerSize)
			box(query,15,0,searchWidth-headerSize-17,headerSize)
			searchClose.Size = at(headerSize,headerSize)
			box(results,7,7,searchWidth-14,220)
			if searching then
				resultsBox.Position = at(fieldRight-searchWidth,headerSize+20)
				filter()
			end
			ui.drawHeader()
			arrangeHome()
			arrangePage()
			if pageIndex then refreshPage() end
		end
	end
	-- Bốn dải màu có nhịp vào và ra riêng. Đổi trang ở thời điểm che kín.
	-- Chỉ ghép bốn dải chéo khi đang chuyển trang.
	local curtain = make("CanvasGroup",mask,{Name="Transition",Size=fill,ZIndex=40,
		BackgroundTransparency=1,BorderSizePixel=0,Active=true,Visible=false})
	ui.roundLayer(curtain)
	button(curtain,"BlockInput",6)
	curtain.Visible = false
	local showPage,swap,animateSwap
	do
		local stripes = {}
		local delayStep,travel,hold = .076,.218,.035
		local coveredAt = travel+3*delayStep
		local angle = math.rad(18)
		for i=1,4 do
			local strip = frame(curtain,"Stripe"..i,i,pink)
			strip.AnchorPoint,strip.Rotation = mid,18
			stripes[i] = strip
		end
		function ui.paintStripes()
			for i,strip in ipairs(stripes) do
				local code=ui.stripeOverrides and ui.stripeOverrides[i-2] or (i%2==1 and settings.StripeA or settings.StripeB)
				strip.BackgroundColor3=ui.parseColor(code)
			end
		end
		local function drawStripes(t)
			-- Bù độ nghiêng ở cả hai đầu và chồng mép 3 px để không hở khi co GUI.
			local extra = H*math.tan(angle)/2+4
			local spacing = (W+2*extra)/4
			local start,finish = W+extra+spacing/2+5,-extra-spacing/2-5
			for i,strip in ipairs(stripes) do
				local rest = -extra+(i-.5)*spacing
				local offset = (i-1)*delayStep
				local incoming = clamp((t-offset)/travel,0,1)
				local outgoing = clamp((t-coveredAt-hold-offset)/travel,0,1)
				local function ease(x) return x*x*(3-2*x) end
				local x = start+(rest-start)*ease(incoming)+(finish-rest)*ease(outgoing)
				strip.Visible = incoming>0 and outgoing<1
				box(strip,x,H/2,spacing*math.cos(angle)+3,H/math.cos(angle)+spacing*math.sin(angle)+16)
			end
		end
		showPage = function(idx,focus)
			if ui.drawer then ui.closeDrawer(true) end
			ui.stopCapture()
			pageIndex = idx
			page.Visible,home.Visible = idx~=nil,idx==nil
			if ui.syncVideo then ui.syncVideo() end
			if idx then
				orbit.x,orbit.target,orbit.v,orbit.dirty = idx,idx,0,true
				updateWord(idx)
				pageHeading(idx)
				arrangePage()
			end
			refreshPage(focus)
			ui.drawHeader()
			gui:SetAttribute("Page",idx and tabs[idx][1] or "Home")
		end
		swap = function(idx,focus)
			if transition or hidden then return end
			if ui.drawer then ui.closeDrawer(true) end
			ui.cancelPointer()
			pending = nil
			if searching then setSearch(false) end
			if not settings.Motion or (idx and idx==pageIndex) then
				showPage(idx,focus)
				return
			end
			transition = {t=0,idx=idx,focus=focus,switched=false}
			drawStripes(0)
			curtain.Visible = true
		end
		animateSwap = function(dt)
			local s = transition
			s.t += dt
			if not s.switched and s.t>=coveredAt then
				s.t = coveredAt
				s.switched = true
				drawStripes(s.t)
				showPage(s.idx,s.focus)
				return
			end
			drawStripes(s.t)
			if s.t>=2*coveredAt+hold then
				transition,curtain.Visible = nil,false
			end
		end
	end
	openTab = function(idx,focus) swap(idx,focus) end
	back = function()
		if ui.drawer then ui.closeDrawer()
		elseif searching then setSearch(false)
		elseif pageIndex then swap(nil) end
	end
	choose = function(index)
		if not canSpin() then return end
		rotateTo(index)
		if abs(index-orbit.x)<.035 or not settings.Motion then
			openTab(index)
		else
			pending = {idx=index,t=0}
		end
	end
	hide = function(mode)
		if ui.gated then return end
		if mode and ui.modal then ui.modal:Close() end
		if transition then
			local s=transition
			transition,curtain.Visible=nil,false
			if not s.switched then showPage(s.idx,s.focus) end
		end
		ui.cancelPointer()
		ui.stopCapture()
		if searching then setSearch(false) end
		if ui.drawer then ui.closeDrawer(true) end
		pending = nil
		rotateTo(orbit.x)
		hidden = mode~=nil
		if ui.syncVideo then ui.syncVideo() end
		gui:SetAttribute("Minimized",hidden)
		if hidden then
			clearNotice()
			ui.placeDock()
		end
		ui.visibility()
	end

	-- Chỉ theo dõi một ngón tay cho tới khi thả.
	function ui.stopCapture()
		local r=ui.capture
		if not r then return end
		ui.capture=nil
		if ui.rows[r[1]] then ui.rows[r[1]]() end
	end
	function ui.keyName(value)
		if typeof(value)=="EnumItem" then value=value.Name end
		if type(value)~="string" then return end
		local name=#value==1 and value:upper() or value
		local ok,key=pcall(function() return Enum.KeyCode[name] end)
		if not ok or not key or key==Enum.KeyCode.Unknown or key==CFG.Hotkey then return end
		return key.Name
	end
	function ui.keyDown(key)
		local found=false
		for _,r in ipairs(ui.bindings) do
			if not ui.blocked(r) and settings[r[1]]==key.Name then
				found=true
				if not r.Down then
					r.Down=key
					if r.Mode=="Toggle" then r.On=not r.On else r.On=true end
					ui.callback(r,r.On,key)
				end
			end
		end
		return found
	end
	function ui.keyUp(key)
		for _,r in ipairs(ui.bindings) do
			if r.Down and (not key or r.Down==key) then
				local last=r.Down
				r.Down=nil
				if r.Mode=="Hold" then
					r.On=false
					ui.callback(r,false,last)
				end
			end
		end
	end

	local release
	do
		release = function(i,cancel)
			local p = input
			if not p then return end
			if i and p.obj~=i and (p.obj.UserInputType==Enum.UserInputType.Touch or i.UserInputType~=p.obj.UserInputType) then return end
			input = nil
			if p.mode=="spin" then
				if p.moved then
					local velocity = p.speed*math.exp(-max(0,os.clock()-p.t-.04)*17)
					if cancel or not settings.Motion then velocity = 0 end
					local lead = clamp(velocity*CFG.Momentum,-4.4,4.4)
					rotateTo(orbit.x+lead)
					orbit.v = clamp(velocity,-18,18)*.77
				elseif not cancel and p.target then
					choose(p.target)
				else
					rotateTo(orbit.x)
				end
			elseif p.mode=="slider" then
				p.target.finish(cancel)
			elseif p.mode=="drag" or p.mode=="resize" then
				ui.finishMove(p,cancel)
			elseif p.mode=="dock" then
				if p.moved then
					if ui.dockDrag then
						ui.flushGesture(p)
						ui.saveDock()
					end
				elseif not cancel then hide(nil) end
			end
		end
		ui.cancelPointer = function() release(nil,true) end
		listen(UIS.InputChanged,function(i)
			if i.UserInputType==Enum.UserInputType.MouseMovement and not input then ui.zoomPointer(i) end
			local p = input
			if not p then return end
			if p.obj.UserInputType==Enum.UserInputType.Touch then
				if i~=p.obj then return end
			elseif i.UserInputType~=Enum.UserInputType.MouseMovement then return end
			if p.mode=="slider" then
				if not p.target.move(i.Position) then release(nil,true) end
				return
			end
			if p.mode=="dock" and not ui.dockDrag then
				if (i.Position-p.start).Magnitude>=7 then p.moved=true end
				return
			end
			local delta = i.Position-p.start
			local deadZone = (p.mode=="resize" or p.mode=="drag") and 1 or
				(p.obj.UserInputType==Enum.UserInputType.Touch and 7 or 4)
			if not p.moved and delta.Magnitude<deadZone then return end
			p.moved = true
			if p.mode=="spin" then
				local factor = settings.Sensitivity/(orbit.pitch*max(.01,uiScale.Scale))
				local now = os.clock()
				local dt = max(1/300,now-p.t)
				local velocity = clamp((p.prev.Y-i.Position.Y)*factor/dt,-24,24)
				p.speed += (velocity-p.speed)*(1-math.exp(-dt*24))
				p.prev,p.t = i.Position,now
				local raw = p.origin-delta.Y*factor
				local bound = clamp(raw,1,#tabs)
				local over = raw-bound
				orbit.x = bound+.34*over/(1+abs(over))
				orbit.v,orbit.dirty = p.speed,true
			else
				-- Chỉ giữ vị trí cuối cùng giữa hai khung hình.
				p.delta=delta
			end
		end)
		listen(UIS.InputEnded,function(i)
			release(i,i.UserInputState==Enum.UserInputState.Cancel)
			if i.UserInputType==Enum.UserInputType.Keyboard then ui.keyUp(i.KeyCode) end
		end)
		listen(UIS.WindowFocusReleased,function() release(nil,true) ui.stopCapture() ui.keyUp(nil) end)
		listen(UIS.InputBegan,function(i,processed)
			if ui.modal or ui.gated then
				if ui.modal and not ui.gated and i.KeyCode==Enum.KeyCode.Escape then ui.modal:Close() end
				return
			end
			if searching and i.KeyCode==Enum.KeyCode.ButtonB then setSearch(false) return end
			if isPress(i) then ui.zoomPointer(i) return end
			if i.UserInputType~=Enum.UserInputType.Keyboard or transition or not orbit.radius then return end
			local key = i.KeyCode
			if ui.capture and not UIS:GetFocusedTextBox() then
				local r=ui.capture
				ui.stopCapture()
				if key~=Enum.KeyCode.Escape and key~=Enum.KeyCode.Unknown then
					local ok,reason=khanhlyHUB:SetValue(r[1],key.Name)
					if not ok then notify(reason) end
				end
				return
			end
			if ui.drawer then
				if key==Enum.KeyCode.Escape or key==Enum.KeyCode.Backspace and not UIS:GetFocusedTextBox() then ui.closeDrawer() end
				return
			end
			if searching and (key==Enum.KeyCode.Escape or (key==Enum.KeyCode.K and
				(UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)))) then
				setSearch(false)
				return
			end
			if processed or UIS:GetFocusedTextBox() then return end
			local ctrl=UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)
			if not searching and not ctrl and ui.keyDown(key) then return end
			if key==CFG.Hotkey then
				if hidden then hide(nil) else hide("mini") end
			elseif not hidden and not input then
				if ctrl and key==Enum.KeyCode.Zero then
					khanhlyHUB:ResetZoom()
				elseif key==Enum.KeyCode.K and ctrl then
					setSearch(not searching)
				elseif searching then
					if key==Enum.KeyCode.Backspace then setSearch(false) end
				elseif pageIndex then
					if key==Enum.KeyCode.Backspace then back()
					elseif key==Enum.KeyCode.Left then stepPage(-1)
					elseif key==Enum.KeyCode.Right then stepPage(1) end
				elseif key==Enum.KeyCode.Down then rotateTo(orbit.target+1)
				elseif key==Enum.KeyCode.Up then rotateTo(orbit.target-1)
				elseif key==Enum.KeyCode.Return then choose(orbit.target)
				elseif key.Value>=Enum.KeyCode.One.Value and key.Value<=Enum.KeyCode.Nine.Value then
					rotateTo(key.Value-Enum.KeyCode.One.Value+1)
				end
			end
		end)
		listen(stage:GetPropertyChangedSignal("AbsoluteSize"),function()
			release(nil,true)
			if transition then
				local s = transition
				transition,curtain.Visible = nil,false
				if not s.switched then showPage(s.idx,s.focus) end
			end
			layout(false)
			if orbit.radius and ui.initialTab then
				local idx=ui.initialTab
				ui.initialTab=nil
				showPage(idx)
			end
		end)
	end
	local elapsed,elapsedSample,frameCount,fps = 0,0,0,0
	-- Dùng chung bộ đếm FPS, tự ngắt khi cửa sổ bị hủy.
	function khanhlyHUB:OnStats(fn)
		if not alive or type(fn)~="function" then return nil end
		if not ui.statsEvent then ui.statsEvent=make("BindableEvent",gui,{Name="StatsUpdated"}) end
		local connection=ui.statsEvent.Event:Connect(fn)
		table.insert(connections,connection)
		return connection
	end
	local function stats()
		local ping,memory,ms = "—","—",nil
		local success,value=pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		if not success or type(value)~="number" then
			success,value=pcall(function() return player:GetNetworkPing()*1000 end)
		end
		if success and type(value)=="number" then ms=round(value) ping=ms.." ms" end
		success,value = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
		if success then memory = round(value).." MB" end
		local time = string.format("%02d:%02d:%02d",math.floor(elapsed/3600),math.floor(elapsed/60)%60,math.floor(elapsed)%60)
		met[1].Text,met[2].Text,met[3].Text,met[4].Text = time,tostring(fps),ping,memory
		miniStats.Text = time.."    ·    "..fps.." FPS    ·    "..ping.."    ·    "..memory
		if ui.statsEvent then ui.statsEvent:Fire(fps,ms) end
	end
	ui.applyColors()
	if config.Theme then khanhlyHUB:SetTheme(config.Theme)
	elseif khanhlyHUB.NewElements and not config.Presets then
		khanhlyHUB:SetColors("191523","FDA2C6")
	end
	if config.MainColor or config.Accent then khanhlyHUB:SetColors(config.MainColor or settings.MainColor,config.Accent or settings.Accent) end
	if config.TransitionColors then khanhlyHUB:SetTransitionColors(config.TransitionColors) end
	layout(false)
	gui:SetAttribute("Fullscreen",false)
	gui:SetAttribute("Page","Home")
	hide(nil)
	listen(RunService.RenderStepped,function(delta)
		if not alive then return end
		if input and input.mode=="slider" and not input.target.tick() then release(nil,true) end
		ui.tickView(min(delta,.1))
		ui.tickZoom(delta)
		if ui.sliding then ui.tickSections(min(delta,.08)) end
		ui.tickNotices(delta)
		elapsed,elapsedSample,frameCount = elapsed+delta,elapsedSample+delta,frameCount+1
		if elapsedSample>=.6 then
			fps = round(frameCount/elapsedSample)
			elapsedSample,frameCount = 0,0
			if not hidden and (ui.statsEvent or (pageIndex and settings.Telemetry)) then stats() end
		end
		if hidden or not orbit.radius or not window.Visible then return end
		local dt = min(delta,.08)
		if transition then animateSwap(dt) end
		if not home.Visible then return end
		if settings.Art and ui.characterURL=="" and #sheets>0 then
			if settings.Sprite then spriteTime = (spriteTime+delta)%(CFG.Frames/CFG.Fps) end
			drawSprite()
		end
		local o = orbit
		local dragging = input and input.mode=="spin"
		if not dragging and (o.x~=o.target or o.v~=0) then
			if settings.Motion then stepSpring(o,dt,19,.84) else o.x,o.v=o.target,0 end
			o.dirty = true
		end
		if o.dirty then paintWheel() end
		if pending then
			pending.t += dt
			if abs(o.x-pending.idx)<.028 or pending.t>.38 then
				local index = pending.idx
				o.x,o.v,pending = index,0,nil
				paintWheel()
				openTab(index)
			end
		end
		ticker.Visible = settings.Marquee
		if settings.Marquee and o.stride>0 then
			local opacity = clamp(1-abs(o.v)*.21,0,1)
			o.fade += (opacity-o.fade)*(1-math.exp(-dt*12))
			outline.Transparency = 1-.18*o.fade
			if settings.Motion then
				o.wordOffset = (o.wordOffset+dt*22)%o.stride
				word.Position = at(-o.wordOffset,0)
			end
		end
	end)

	-- Đăng ký control và tab. Mỗi Flag dùng chung cho GetValue, SetValue và Changed.
	do
		local count=0
		local control = {}
		control.__index=control
		local tabMethods = {}
		tabMethods.__index=tabMethods
		local function parseOptions(values)
			if type(values)~="table" then return end
			local result,meta,order,actions={},{},{},false
			for _,v in ipairs(values) do
				local item=type(v)=="table" and table.clone(v) or {Title=tostring(v)}
				if item.Type=="Divider" then
					table.insert(order,{Separator=true,Title=item.Title})
				else
					local value=tostring(item.Value or item.Title or item.Name or "")
					if value~="" and not meta[value] then
						meta[value]=item
						table.insert(result,value)
						table.insert(order,value)
						if type(item.Callback)=="function" then actions=true end
					end
				end
			end
			return result,meta,order,actions
		end
		local function optionValue(r,v)
			if type(v)=="number" then return r[4][v] end
			if type(v)=="table" then v=v.Value or v.Title or v.Name end
			return v
		end
		local function firstOption(r)
			for _,v in ipairs(r[4]) do if not r.Meta[v].Locked then return v end end
			return r[4][1]
		end
		function ui.selected(r,value)
			local result,requested={},{}
			if type(value)~="table" then value={value} end
			for _,v in ipairs(value) do
				local key=optionValue(r,v)
				if key then requested[key]=true end
			end
			for _,choice in ipairs(r[4]) do
				if requested[choice] or value[choice]==true then table.insert(result,choice) end
			end
			return result
		end
		function control:GetValue()
			if alive and not self.Row.Dead then
				if self.Row[5]=="code" then return self.Row.Code end
				return khanhlyHUB:GetValue(self.Flag)
			end
		end
		function control:SetValue(value,alpha)
			local r=self.Row
			if r.Dead or not alive then return false end
			if r[5]=="code" then return self:SetCode(value) end
			if r[5]=="section" then return self:SetExpanded(value) end
			if r[5]=="dropdown" then value=optionValue(r,value) end
			if r[5]=="multi" and type(value)~="table" then value={value} end
			return khanhlyHUB:SetValue(self.Flag,value,alpha)
		end
		control.Set=control.SetValue
		control.Update=control.SetValue
		function control:Select(value)
			if not alive or self.Row.Dead then return false end
			if self.Row.Meta then return self:Set(value) end
			return self.Row.Tab:Select(self.Flag)
		end
		function control:SetValues(values)
			local r=self.Row
			if not alive or r.Dead or not r.Meta then return false end
			if values==nil and r.Provider then
				local ok,result=pcall(r.Provider)
				if not ok then return false,"Không lấy được lựa chọn" end
				values=result
			end
			local new,meta,order=parseOptions(values)
			if not new or #new==0 and not r.AllowNone then return false,"Danh sách trống" end
			local v=settings[r[1]]
			if not alive or r.Dead then return false end
			if ui.drawer and ui.drawer.key==r[1] then ui.closeDrawer(true) end
			r[4],r.Meta,r.Order=new,meta,order
			if r[5]=="multi" then
				v=ui.selected(r,v)
				if #v==0 and not r.AllowNone then v={firstOption(r)} end
			elseif not table.find(new,v) then v=r.AllowNone and "" or firstOption(r) end
			return self:SetValue(v)
		end
		control.Refresh=control.SetValues
		function control:SelectAll()
			local r=self.Row
			if r[5]~="multi" then return false end
			local vals={}
			for _,id in ipairs(r[4]) do if not r.Meta[id].Locked then table.insert(vals,id) end end
			return self:Set(vals)
		end
		function control:Press()
			local r=self.Row
			if not alive or ui.gated or ui.blocked(r) or r[5]~="button" then return false end
			changed:Fire(self.Group,self.Flag,true)
			ui.callback(r)
			return true
		end
		function control:SetTitle(s) self.Row[2]=tostring(s or "") return ui.repaint(self.Row) end
		function control:SetDesc(s) self.Row[3]=tostring(s or "") return ui.repaint(self.Row) end
		function control:Lock(reason)
			local r=self.Row
			r.Locked=true
			r.Reason=reason or r.Reason
			for _,b in ipairs(ui.bindings) do
				if ui.blocked(b) and b.Down then ui.keyUp(b.Down) end
			end
			return ui.repaint(r)
		end
		function control:Unlock() self.Row.Locked=false return ui.repaint(self.Row) end
		function control:SetPlaceholder(v)
			if self.Row[5]~="input" then return false end
			self.Row.Placeholder=tostring(v or "")
			return ui.repaint(self.Row)
		end
		function control:SetImage(v,size)
			self.Row.Image=v
			self.Row.ImageSize=tonumber(size) or self.Row.ImageSize
			return ui.repaint(self.Row)
		end
		function control:SetThumbnail(v,h)
			self.Row.Thumbnail=v
			self.Row.ThumbnailHeight=tonumber(h) or self.Row.ThumbnailHeight
			return ui.repaint(self.Row)
		end
		function control:SetCode(v)
			if self.Row[5]~="code" then return false end
			self.Row.Code=tostring(v or "")
			return ui.repaint(self.Row)
		end
		function control:OnCopy(fn)
			if self.Row[5]~="code" or self.Row.Dead then return false end
			self.Row.OnCopy=fn
			return self
		end
		function control:Copy()
			local r=self.Row
			if not alive or ui.gated or r[5]~="code" or not r.CanCopy or ui.blocked(r) then return false end
			local copy=config.Clipboard or setclipboard or toclipboard
			local copied=false
			if type(copy)=="function" then
				local ok,result=pcall(copy,r.Code)
				copied=ok and result~=false
			end
			if not copied then
				local row=list:FindFirstChild(self.Flag)
				local view=row and row:FindFirstChild("CodeScroll")
				local text=view and view:FindFirstChild("Source")
				if text then
					text:CaptureFocus()
					text.CursorPosition=#r.Code+1
					text.SelectionStart=1
				end
				notify("Hãy sao chép phần mã đã chọn bằng Ctrl+C hoặc menu cảm ứng.")
			else notify("Đã sao chép mã") end
			ui.callback({Callback=r.OnCopy},r.Code,copied)
			return copied,copied and "copied" or "manual"
		end
		function control:SetTransparency(v) return self:Set(self:GetValue(),v) end
		function control:GetTransparency() return self.Row.Alpha end
		function control:Bounds(lo,hi)
			local r=self.Row
			if not alive or r.Dead or r[5]~="slider" or not tonumber(lo) or not tonumber(hi) then return false end
			lo,hi=tonumber(lo),tonumber(hi)
			local range=ui.ranges[self.Flag]
			if range then lo,hi=max(lo,range[6]),min(hi,range[7]) end
			if not (lo<hi and lo>-math.huge and hi<math.huge) then return false end
			r[6],r[7]=lo,hi
			return self:SetValue(settings[self.Flag])
		end
		function control:SetMin(v) return self:Bounds(v,self.Row[7]) end
		function control:SetMax(v) return self:Bounds(self.Row[6],v) end
		function control:SetExpanded(v)
			local r=self.Row
			if r[5]~="section" or ui.blocked(r) then return false end
			if not alive then return false end
			return ui.changeSection(r,v==true)
		end
		function control:Open() return self:SetExpanded(true) end
		function control:Close() return self:SetExpanded(false) end
		function control:ToggleExpanded() return self:SetExpanded(not self.Row.Expanded) end
		function control:Destroy()
			local r=self.Row
			if not alive or r.Dead then return false end
			if ui.drawer then ui.closeDrawer(true) end
			ui.cancelPointer()
			local items=options[r.Tab.Title]
			for i=#items,1,-1 do
				local item=items[i]
				local p=item
				while p and p~=r do p=p.Parent end
				if p then
					local id=item[1]
					if item.Down then ui.keyUp(item.Down) end
					local atIndex=table.find(ui.bindings,item)
					if atIndex then table.remove(ui.bindings,atIndex) end
					item.Dead=true
					if not item.Bind then settings[id]=nil gui:SetAttribute(id,nil) end
					ui.entries[id],ui.rows[id]=nil,nil
					table.remove(items,i)
				end
			end
			ui.searchDirty=true
			if pageIndex==r.Tab.Index then refreshPage() end
			if searching then filter() end
			return true
		end
		local systemTypes={
			Theme="theme",Zoom="slider",Sensitivity="slider",NoticePosition="dropdown",
			Motion="toggle",Notifications="toggle",Sprite="toggle",Art="toggle",
			Telemetry="toggle",Marquee="toggle",
		}
		local function register(tab,c,kind,parent)
			assert(alive,"Cửa sổ đã bị hủy")
			if type(c)=="string" then c={Title=c} end
			if kind=="space" and type(c)=="number" then c={Height=c} end
			if c==nil then c={} end
			assert(type(c)=="table","Cần truyền bảng cấu hình")
			repeat count+=1 until not ui.entries["Control_"..count]
			local bind=kind=="theme" and "Theme" or c.Bind
			if bind then
				assert(systemTypes[bind]==kind,"Bind không phù hợp với loại nút")
				if bind=="Zoom" and not CFG.Resize then return nil end
				if bind=="Telemetry" and CFG.User.Enabled==false then return nil end
			end
			local key=tostring(bind or c.Flag or c.Id or ("Control_"..count))
			assert(#key>0 and #key<=90 and not key:match("^RBX") and not key:find("[^%w_]"),"Flag chỉ gồm a-z, A-Z, 0-9 và _")
			assert(not ui.entries[key] and (bind or (settings[key]==nil and gui:GetAttribute(key)==nil)),"Flag đã tồn tại: "..key)
			local r={key,tostring(c.Title or kind),tostring(c.Desc or c.Description or ""),false,kind}
			r.Custom,r.Callback,r.Icon=c.Notify~=true,c.Callback,c.Icon
			r.Hold=clamp(tonumber(c.HoldDuration) or CFG.SliderHold,.10,1)
			r.Tab,r.Parent,r.Bind=tab,parent,bind
			r.ChatId=count
			r.Persist=c.Save~=false and c.IgnoreConfig~=true
			r.Locked,r.Reason=c.Locked==true,c.LockedTitle
			r.Color,r.IconAlign,r.IconColor,r.Justify=c.Color,c.IconAlign,c.IconColor,c.Justify
			r.Confirm,r.ConfirmTitle=c.Confirm,c.ConfirmTitle
			r.Image,r.ImageSize=c.Image,tonumber(c.ImageSize)
			r.Thumbnail,r.ThumbnailHeight=c.Thumbnail,tonumber(c.ThumbnailHeight or c.ThumbnailSize)
			r.Checkbox=c.Type=="Checkbox" or c.Checkbox==true
			local value=c.Default
			if value==nil then value=c.Value end
			if bind then value=settings[key] end
			if kind=="event" then
				r.Mark,r.Image,r.Style=c.Icon or "star",c.Image,c.Style
				r.Color,r.Secondary=c.Color or violet,c.Secondary or border
				r.Tilt=c.Tilt==true
				value=c.Default==true
				local def=tabs[tab.Index]
				def.HasEvents,def.Wide=true,true
				if pageIndex==tab.Index then arrangePage() end
			elseif kind=="theme" then
				tabs[tab.Index].HasTheme=true
				value=nil
			elseif kind=="dropdown" then
				local vals=c.Values
				r.Provider=c.ValuesProvider
				if not vals and type(r.Provider)=="function" then
					local ok,result=pcall(r.Provider)
					if ok then vals=result end
				end
				local actions
				r[4],r.Meta,r.Order,actions=parseOptions(vals or {})
				r.Menu=not c.Multi and (c.Menu==true or c.Type=="Menu" or (actions and not c.Callback and value==nil and not c.AllowNone))
				r.AllowNone=c.AllowNone==true or r.Menu or #r[4]==0
				r.Search=c.SearchBarEnabled
				if c.Multi then
					r[5]="multi"
					value=ui.selected(r,value)
					if #value==0 and not r.AllowNone then value={firstOption(r)} end
				else
					value=optionValue(r,value)
					if not table.find(r[4],value) then value=r.AllowNone and "" or firstOption(r) end
				end
			elseif kind=="section" then
				r.Box=c.Box==true or c.BoxBorder==true
				r.Collapsible=c.Collapsible==true or c.Opened~=nil or c.Collapsed~=nil or c.Expandable==true
				r.Expanded=c.Opened~=false and not c.Collapsed
				value=nil
			elseif kind=="paragraph" then
				r.Buttons=c.Buttons or {}
				value=nil
			elseif kind=="code" then
				r.Code=tostring(c.Code or value or "")
				r.CanCopy,r.OnCopy=c.CanCopied~=false and c.CanCopy~=false,c.OnCopy
				r.FontSize=clamp(tonumber(c.CodeSize) or 14,10,24)
				r.Height=tonumber(c.Height)
				value=nil
			elseif kind=="space" or kind=="divider" then
				r.Height=clamp(tonumber(c.Height or c.Size) or 14,2,500)
				value=nil
			elseif kind=="slider" then
				if type(value)=="table" then
					c=table.clone(c)
					c.Min,c.Max,c.Step=c.Min or value.Min,c.Max or value.Max,c.Step or value.Step
					value=value.Default or value.Value
				end
				local range=ui.ranges[key]
				r[6],r[7]=tonumber(c.Min) or (range and range[6] or 0),tonumber(c.Max) or (range and range[7] or 100)
				if range then r[6],r[7]=max(r[6],range[6]),min(r[7],range[7]) end
				assert(r[7]>r[6],"Max phải lớn hơn Min")
				r[8]=tonumber(c.Step) or (range and range[8]) or 10^(-clamp(math.floor(tonumber(c.Rounding) or 0),0,3))
				assert(r[8]>0,"Step phải dương")
				value=ui.quantize(r,tonumber(value) or r[6])
			elseif kind=="input" then
				r.NumericOnly,r.ClearTextOnFocus=c.NumericOnly==true or c.Numeric==true,c.ClearTextOnFocus==true
				r.Multiline=c.Type=="Textarea" or c.MultiLine==true
				r.Height=clamp(tonumber(c.Height) or 104,66,320)
				r.OnChange=c.OnChange or c.TriggerOn=="Changed"
				r.Placeholder=tostring(c.Placeholder or "Nhập nội dung…")
				value=tostring(value or "")
				if r.NumericOnly and not tonumber(value) then value="" end
			elseif kind=="color" then
				r.Alpha=c.Transparency~=nil and c.Transparency~=false and clamp(tonumber(c.Transparency) or 0,0,1) or nil
				value=ui.hex(value or settings.Accent)
				assert(value,"Default cần là Color3 hoặc mã HEX")
			elseif kind=="key" then
				value=ui.keyName(c.Key or value or "K")
				assert(value,"Phím không hợp lệ hoặc trùng phím ẩn GUI")
				r.Mode=c.Mode or "Toggle"
				table.insert(ui.bindings,r)
			elseif kind=="toggle" then
				value=value==true
			else value=nil end
			local entry=setmetatable({Flag=key,Row=r,Group=tab.Title},control)
			r.Handle=entry
			ui.entries[key]={row=r,group=tab.Title,handle=entry}
			local children=options[tab.Title]
			local pos=#children+1
			if parent then
				pos=table.find(children,parent)+1
				while children[pos] do
					local p=children[pos].Parent
					while p and p~=parent do p=p.Parent end
					if not p then break end
					pos+=1
				end
			end
			table.insert(children,pos,r)
			if value~=nil then update(key,value) end
			ui.searchDirty=true
			if searching then filter() end
			if pageIndex==tab.Index then refreshPage() end
			return entry
		end
		for name,kind in pairs({Button="button",Toggle="toggle",Slider="slider",Dropdown="dropdown",
			TextInput="input",Input="input",Keybind="key",ColorPicker="color",
			Paragraph="paragraph",Section="section",Code="code",Divider="divider",Space="space",
			Event="event",ThemePanel="theme"}) do
			tabMethods[name]=function(self,c) return register(self,c,kind) end
			control[name]=function(self,c)
				if kind=="toggle" and not c then return self:ToggleExpanded() end
				if self.Row[5]~="section" or self.Row.Dead then return nil end
				return register(self.Row.Tab,c,kind,self.Row)
			end
		end
		local function withAlpha(c)
			if not c or type(c)~="table" or c.Transparency~=nil then return c end
			c=table.clone(c)
			c.Transparency=0
			return c
		end
		function tabMethods:Colorpicker(c) return self:ColorPicker(withAlpha(c)) end
		function control:Colorpicker(c) return self:ColorPicker(withAlpha(c)) end
		function tabMethods:Select(flag) return khanhlyHUB:SelectTab(self.Index,flag) end
		function khanhlyHUB:GetElement(flag) return ui.entries[flag] and ui.entries[flag].handle end
		function khanhlyHUB:Divider(c)
			ui.markers=ui.markers or {}
			table.insert(ui.markers,{Separator=true,Title=type(c)=="table" and c.Title or type(c)=="string" and c or ""})
		end
		function khanhlyHUB:Space(c)
			ui.markers=ui.markers or {}
			table.insert(ui.markers,{Space=clamp(tonumber(type(c)=="table" and c.Height or c) or 12,2,120)})
		end
		function khanhlyHUB:TabSection(c)
			c=c or {}
			if type(c)=="string" then c={Title=c} end
			local g={Title=c.Title or "Nhóm",IsGroup=true,Opened=c.Opened~=false and not c.Collapsed}
			function g:Tab(def)
				local spec=table.clone(def)
				spec.Group=self
				return khanhlyHUB:Tab(spec)
			end
			function g:SetExpanded(on)
				self.Opened=on==true
				if ui.drawer and not ui.drawer.key then
					ui.closeDrawer(true)
					ui.openDrawer()
				end
			end
			function g:Open() self:SetExpanded(true) end
			function g:Close() self:SetExpanded(false) end
			function g:Toggle() self:SetExpanded(not self.Opened) end
			return g
		end
		khanhlyHUB.Section=khanhlyHUB.TabSection
		function khanhlyHUB:Tab(c)
			assert(alive and type(c)=="table","Cần bảng cấu hình tab")
			local index=#tabs+1
			local title=tostring(c.Title or ("Tab "..index))
			assert(title~="" and not options[title] and title~="Home","Tên tab đã dùng: "..title)
			local tab={title,tostring(c.Desc or c.Description or CFG.Author),Icon=c.Icon or title,Group=type(c.Group)=="table" and c.Group or (type(c.Section)=="table" and c.Section or nil),
				Heading=c.Heading,index=index,Grid=c.Layout=="Grid",Wide=c.Layout=="Grid" or c.Wide==true}
			if ui.drawer then ui.closeDrawer(true) end
			tab.Markers=ui.markers
			ui.markers=nil
			tabs[index]=tab
			options[title]={}
			ui.addPill(tab)
			orbit.dirty,orbit.selected=true,0
			if orbit.radius then paintWheel() end
			ui.searchDirty=true
			if searching then filter() end
			local handle=setmetatable({Title=title,Index=index},tabMethods)
			-- Hỗ trợ cả danh sách Cards kiểu cũ lẫn Tab:Event với callback riêng.
			for _,card in ipairs(c.Cards or {}) do
				if card.Title then handle:Event(card)
				else
					handle:Event({Flag=card[1],Title=card[2],Desc=card[3],Icon=card[4],
						Color=card[5],Secondary=card[6],Callback=card.Callback})
				end
			end
			return handle
		end
	end
	-- API dùng trực tiếp trong ModuleScript hoặc qua PlayerGui.khanhlyHUB.API.
	function khanhlyHUB:GetValue(key)
		local v = settings[key]
		local spec=ui.entries[key]
		if spec and spec.row[5]=="color" then return ui.parseColor(v) end
		return type(v)=="table" and table.clone(v) or v
	end
	function khanhlyHUB:SetValue(key,value,alpha)
		if not alive or ui.gated then return false,"Cửa sổ chưa sẵn sàng" end
		if key=="CharacterImage" then return self:SetCharacterImage(value) end
		if key=="Theme" then return self:SetTheme(value) end
		if key=="StripeA" then return self:SetTransitionColors(value,settings.StripeB) end
		if key=="StripeB" then return self:SetTransitionColors(settings.StripeA,value) end
		if key=="Zoom" and not CFG.Resize then return false,"Đã khóa kích thước" end
		if key=="MainColor" then return self:SetColors(value,settings.Accent) end
		if key=="Accent" then return self:SetColors(settings.MainColor,value) end
		local spec = ui.entries[key]
		local r = spec and spec.row
		local alphaChanged=false
		if settings[key]==nil then return false,"Không có tùy chọn này" end
		if ui.ranges[key] then
			if type(value)~="number" or value~=value then return false,"Giá trị cần là số" end
			value=ui.quantize(r or ui.ranges[key],value)
		elseif key=="NoticePosition" and not r then
			if not table.find({"Trên phải","Dưới phải","Trên trái","Dưới trái"},value) then return false end
		elseif r and r[5]=="input" then
			if type(value)~="string" and type(value)~="number" then return false,"Cần văn bản" end
			value=tostring(value)
			if r.NumericOnly and value~="" and not tonumber(value) then return false,"Cần nhập số" end
		elseif r and r[5]=="color" then
			value=ui.hex(value)
			if not value then return false,"Cần Color3 hoặc mã HEX" end
			if alpha~=nil then
				if type(alpha)~="number" or alpha~=alpha then return false,"Độ trong suốt phải là số" end
				local new=clamp(alpha,0,1)
				alphaChanged=r.Alpha~=new
				local redraw=r.Alpha==nil and r.Open
				r.Alpha=new
				if redraw then ui.repaint(r) end
			end
		elseif r and r[5]=="key" then
			value=ui.keyName(value)
			if not value then return false,"Phím bị trùng hoặc không hợp lệ" end
		elseif r and r[5]=="slider" then
			if type(value)~="number" or value~=value then return false,"Giá trị cần là số" end
			value = ui.quantize(r,value)
		elseif r and r[5]=="multi" then
			if type(value)~="table" then return false,"Cần một danh sách" end
			local clean=ui.selected(r,value)
			if #clean==0 and (not r.AllowNone or next(value)~=nil) then
				return false,r.AllowNone and "Lựa chọn không hợp lệ" or "Cần chọn ít nhất một mục"
			end
			value = clean
		elseif r and type(r[4])=="table" then
			if r.AllowNone and value==nil then value="" end
			if not (r.AllowNone and value=="") and not table.find(r[4],value) then return false,"Lựa chọn không hợp lệ" end
		elseif type(value)~="boolean" then
			return false,"Giá trị cần là true hoặc false"
		end
		if ui.drawer and ui.drawer.key==key and r and r[5]~="multi" then ui.closeDrawer(true) end
		if key=="Zoom" then
			applyZoom(value)
			return true
		end
		local old=settings[key]
		local different=old~=value or alphaChanged
		if type(value)=="table" and type(old)=="table" and #value==#old then
			different=false
			for i,v in ipairs(value) do if old[i]~=v then different=true break end end
		end
		if different then update(key,value,spec and spec.group or "Settings") end
		if key=="Telemetry" then
			arrangePage()
			if pageIndex then refreshPage() end
		elseif key=="Art" then
			art.Visible,backdrop.Visible,ui.pageImage.Visible = value,value,value
			if ui.syncVideo then ui.syncVideo() end
			if pageIndex and tabs[pageIndex].HasEvents then refreshPage() end
		elseif key=="Notifications" and not value then
			self:ClearNotifications()
		elseif key=="NoticePosition" then
			ui.reflowNotices()
		end
		if ui.rows[key] then ui.rows[key](true) end
		if ui.drawer and ui.drawer.key==key then
			for _,item in ipairs(ui.drawer.items) do item.paint() end
			ui.drawer.hintText()
		end
		if different and r and r[5]~="key" then
			if r[5]=="color" and r.Alpha~=nil then ui.callback(r,self:GetValue(key),r.Alpha)
			else ui.callback(r,self:GetValue(key)) end
		end
		return true
	end
	function khanhlyHUB:OnChanged(fn)
		assert(type(fn)=="function","OnChanged cần hàm nhận sự kiện")
		return changed.Event:Connect(fn)
	end
	function khanhlyHUB:Open()
		if not alive or ui.gated then return false end
		if hidden then hide(nil) end
		return true
	end
	function khanhlyHUB:Minimize()
		if not alive or ui.gated then return false end
		if not hidden then hide("mini") end
		return true
	end
	function khanhlyHUB:Toggle()
		if hidden then return self:Open() end
		return self:Minimize()
	end
	-- Chỉ chia sẻ nhãn công khai và trạng thái công tắc, không đọc Input, key hay code.
	function khanhlyHUB:ChatCatalog()
		if not alive or ui.gated then return false end
		local data={}
		for i,t in ipairs(tabs) do
			local title=ui.tr(t[1])
			table.insert(data,{Tab=i,Page=title,Title=title,Kind="tab",Desc=ui.tr(t.Heading or t[2])})
			for _,r in ipairs(options[t[1]]) do
				local kind=r[5]
				if kind~="space" and kind~="divider" and not r.Dead then
					local item={Tab=i,Page=title,Title=ui.tr(r[2]),Kind=kind,Flag=r[1],
						Desc=ui.tr(r[3]),Id=r.ChatId,Locked=ui.blocked(r)}
					if kind=="toggle" then item.On=settings[r[1]] end
					table.insert(data,item)
				end
			end
		end
		return data
	end
	function khanhlyHUB:ChatSelect(index,flag,id,on)
		if not alive or ui.gated or ui.modal or ui.flying or transition or input or not orbit.radius then return false end
		local tab=tabs[index]
		if not tab then return false end
		if flag then
			local entry=ui.entries[flag]
			local r=entry and entry.row
			if not r or r.ChatId~=id or r.Tab.Index~=index or ui.blocked(r) then return false end
			if on~=nil and (type(on)~="boolean" or r[5]~="toggle") then return false end
		elseif on~=nil then return false end
		if not self:SelectTab(index,flag) then return false end
		if on~=nil and settings[flag]~=on then return self:SetValue(flag,on) end
		return true
	end
	function khanhlyHUB:SelectTab(tab,focus)
		local idx
		for i,entry in ipairs(tabs) do
			if tab==i or tab==entry[1] or (type(tab)=="table" and tab.Index==i) then idx=i break end
		end
		if not idx and tab~="Home" then return false,"Không có tab này" end
		if not self:Open() or transition then return false,"Đang chuyển trang" end
		if not orbit.radius then
			ui.initialTab=idx
			return true
		end
		if pageIndex~=idx or focus then swap(idx,focus) end
		return true
	end
	function khanhlyHUB:ResetOpenPosition()
		ui.saveDock(true)
		return true
	end
	function khanhlyHUB:Destroy()
		if alive then cleanup() gui:Destroy() end
	end
	-- Chức năng cửa sổ bổ sung, giữ nguyên bố cục nếu client cũ không dùng.
	;(function()
		local w=khanhlyHUB
		w.ConfigManager=configManager(w,storageFor(config,player),ui,settings,function() return alive end)
		function w:SetLanguage(lang)
			if not alive or type(lang)~="string" then return false end
			Library.Language=lang
			ui.searchDirty=true
			for i,p in ipairs(pills) do
				p.title.Text,p.sub.Text=ui.tr(tabs[i][1]),ui.tr(tabs[i][2])
				p.width,p.full=measure(p.title.Text,12,bold),measure(p.sub.Text,p.sub.TextSize,reg)+72
			end
			brand.Text=ui.tr(CFG.Brand)
			if pageIndex then pageHeading(pageIndex) end
			layout(false)
			return true
		end
		function w:SetToggleKey(value)
			if not alive then return false end
			local name=typeof(value)=="EnumItem" and value.Name or tostring(value)
			if #name==1 then name=string.upper(name) end
			local ok,code=pcall(function() return Enum.KeyCode[name] end)
			if not ok or not code or code==Enum.KeyCode.Unknown then return false end
			for _,r in ipairs(ui.bindings) do if settings[r[1]]==name then return false,"Trùng keybind" end end
			CFG.Hotkey=code
			return true
		end
		function w:SetTitle(name)
			CFG.Name,CFG.Brand=tostring(name),tostring(name)
			brand.Text=ui.tr(CFG.Name)
			return true
		end
		function w:SetAuthor(text) CFG.Author=tostring(text) gameSub.Text=ui.tr(CFG.Author) return true end
		function w:SetSize(size)
			if typeof(size)~="UDim2" and not (type(size)=="table" and size.X and size.Y) then return false end
			CFG.Adaptive=false
			CFG.Size=size
			config.Size=size
			layout(true)
			return true
		end
		function w:SetBackgroundImage(imageId)
			CFG.Images.Background=imageId
			backdrop.Image,ui.pageImage.Image=asset("Background"),asset("Background")
			return true
		end
		function w:SetBackgroundImageTransparency(value)
			local n=clamp(tonumber(value) or .73,0,1)
			backdrop.ImageTransparency,ui.pageImage.ImageTransparency=n,max(.7,n)
			return true
		end
		function w:ToggleTransparency(value)
			if value==nil then value=not config.Transparent end
			config.Transparent=value==true
			mask.BackgroundTransparency,home.BackgroundTransparency,page.BackgroundTransparency=
				config.Transparent and .81 or .015,config.Transparent and .2 or 0,config.Transparent and .16 or 0
			return true
		end
		function w:OpenSearch() setSearch(true) return searching end
		function w:CloseSearch() setSearch(false) return not searching end
		function w:ToggleSearch() setSearch(not searching) return searching end
		function w:IsSearchOpen() return searching end
		w.Close=w.Minimize
		function ui.syncVideo()
			local video=ui.video
			if not video or not alive then return end
			video.Parent=pageIndex and page or home
			video.Visible=settings.Art and not ui.gated and not hidden
			video.Playing=video.Visible
		end
		function w:SetBackgroundVideo(value)
			if not alive then return false end
			if not value or value=="" then
				if ui.video then ui.video:Destroy() ui.video=nil end
				return true
			end
			local url=normalizeAsset(value)
			if not url:match("^rbxassetid://%d+$") then return false,"Cần ID video Roblox" end
			local ok=pcall(function()
				if not ui.video then
					ui.video=make("VideoFrame",home,{Name="BackgroundVideo",Size=fill,BackgroundTransparency=1,
						BorderSizePixel=0,ZIndex=1,Looped=true,Volume=0})
					roundBox(ui.video,portrait and 24 or 27)
				end
				ui.video.Video=url
				ui.syncVideo()
			end)
			if not ok then self:SetBackgroundVideo(nil) return false,"Không hỗ trợ VideoFrame" end
			return true
		end
		local function addTop(c,tag)
			local item={Title=tostring(c.Title or c.Name or (tag and "Tag" or "Action")),Icon=c.Icon,Callback=c.Callback,Tag=tag}
			local b=button(header,tag and "Tag" or "CustomAction",5)
			item.Node=b
			roundBox(b,true)
			b.BackgroundTransparency=tag and .78 or .925
			b.BackgroundColor3=tag and violet or white
			if c.Color then ui.paint(b,c.Color) end
			if tag then
				item.Label=label(b,ui.tr(item.Title),12,bold,white)
				item.Label.TextXAlignment=Enum.TextXAlignment.Center
			else
				local logo=icon(b,c.Icon or "gem",0,0,17,white)
				 logo.Position=rel(.5,.5)
			end
			b.Activated:Connect(function()
				if alive and not field.Visible and not item.Dead and not ui.modal then ui.callback(item,w) end
			end)
			table.insert(ui.top,item)
			function item:Destroy()
				if self.Dead or not alive then return false end
				self.Dead=true
				table.remove(ui.top,table.find(ui.top,self))
				b:Destroy()
				ui.drawHeader()
				return true
			end
			function item:SetTitle(title)
				if self.Dead or not alive then return false end
				if tostring(title)~=self.Title then
					self.Title=tostring(title)
					ui.drawHeader()
				end
				return true
			end
			function item:SetColor(value)
				if self.Dead or not alive then return false end
				if not colorOf(value) and typeof(value)~="ColorSequence"
					and not (type(value)=="table" and typeof(value.Color)=="ColorSequence") then return false end
				ui.paint(b,value)
				return true
			end
			if orbit.radius then ui.drawHeader() end
			return item
		end
		function w:Tag(c) return addTop(type(c)=="table" and c or {Title=c},true) end
		function w:CreateTopbarButton(name,ico,callback)
			return addTop(type(name)=="table" and name or {Title=name,Icon=ico,Callback=callback},false)
		end
		w.AddToolbarButton=w.CreateTopbarButton
		w.Topbar={Button=function(_,...) return w:CreateTopbarButton(...) end}
		function ui.layoutTop(right,y,side,gap)
			local minX=portrait and 106 or 124
			local more={}
			for i,item in ipairs(ui.top) do
				local size=side
				if item.Tag then
					item.Label.Text=ui.tr(item.Title)
					size=clamp(measure(item.Label.Text,12,bold)+(#ui.top>2 and 16 or 22),46,110)
				end
				local reserve=i<#ui.top and side+gap or 0
				item.Node.Visible=right-size-reserve>=minX and #more==0
				if item.Node.Visible then
					box(item.Node,right-size,y,size,side)
					right-=size+gap
				else
					table.insert(more,{Title=ui.tr(item.Title),Callback=function() ui.callback(item,w) end,Variant="Secondary"})
				end
			end
			ui.overflow=more
			if #more>0 then
				if not ui.more then
					ui.more=button(header,"More",5)
					roundBox(ui.more,true)
					ui.more.BackgroundColor3,ui.more.BackgroundTransparency=white,.915
					label(ui.more,"•••",14,bold).TextXAlignment=Enum.TextXAlignment.Center
					ui.more.Activated:Connect(function() w:Popup({Title="Tiện ích",Buttons=ui.overflow}) end)
				end
				box(ui.more,right-side,y,side,side)
				right-=side+gap
			end
			if ui.more then ui.more.Visible=#more>0 end
			return right
		end
		w.User={}
		function w.User:Enable() return w:SetValue("Telemetry",true) end
		function w.User:Disable() return w:SetValue("Telemetry",false) end
		function w.User:SetAnonymous(on)
			if not alive or type(on)~="boolean" then return false end
			CFG.User.Anonymous=on
			ui.display.Text=on and "Ẩn danh" or player.DisplayName
			ui.username.Text=on and "••••" or "@"..player.Name
			headshot.Image=on and "" or "rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=420&h=420"
			if ui.smallUser then
				ui.tinyPhoto.Image=headshot.Image
				ui.tinyPhoto.Visible,ui.tinyGhost.Visible=not on,on
			end
			return true
		end
		if type(CFG.User.Callback or CFG.User.OnClick)=="function" then
			local callback=CFG.User.Callback or CFG.User.OnClick
			local target=box(button(sidebar,"UserIcon",5),6,5,CFG.Side-12,46)
			local function clicked()
				if CFG.User.Anonymous then ui.callback({Callback=callback},nil)
				else ui.callback({Callback=callback},player) end
			end
			target.Activated:Connect(clicked)
			local small=button(page,"UserIcon",7)
			roundBox(small,true)
			small.BackgroundColor3,small.BackgroundTransparency=panel,.16
			ui.tinyPhoto=image(small,"Avatar",avatarURL)
			roundBox(ui.tinyPhoto,true)
			ui.tinyGhost=icon(small,"ghost",16,16,16,white)
			ui.tinyPhoto.Visible,ui.tinyGhost.Visible=avatarURL~="",avatarURL==""
			small.Activated:Connect(clicked)
			ui.smallUser=small
		end
		for _,c in ipairs(config.TopbarButtons or {}) do addTop(c,false) end
		for _,c in ipairs(config.Tags or {}) do w:Tag(c) end
	end)()
	-- Một hộp thoại tại một thời điểm. Dùng chung cả trên màn hình dọc.
	;(function()
		local function modal(c,kind,gate)
			local handle={}
			function handle:Close()
				if not alive or ui.modal~=self or (gate and ui.gated) then return false end
				ui.modal=nil
				self.Layer:Destroy()
				self.Layer=nil
				return true
			end
			function handle:Show()
				if not alive or (ui.gated and not gate) then return false end
				if ui.modal==self then return self end
				if ui.modal then ui.modal:Close() end
				if hidden then khanhlyHUB:Open() end
				ui.cancelPointer()
				ui.stopCapture()
				ui.keyUp(nil)
				if ui.drawer then ui.closeDrawer(true) end
				if searching then setSearch(false) end
				ui.modal=self
				local layer=frame(gui,kind,50)
				self.Layer=layer
				local backdropButton=button(layer,"Backdrop",1)
				backdropButton.BackgroundColor3,backdropButton.BackgroundTransparency=rgb(3,3,10),.38
				local card=frame(layer,"Card",2,panel,20)
				card.AnchorPoint,card.Position,card.Active=mid,rel(.5,.5),true
				stroke(card,violet,.5)
				local scaleIn=make("UIScale",card,{Scale=settings.Motion and .94 or 1})
				tween(scaleIn,.21,{Scale=1})
				local title=label(card,tostring(c.Title or (gate and "Kích hoạt" or "khanhlyHUB")),18,heavy)
				local badge=box(frame(card,"Badge",3,violet,11),16,14,32,32)
				icon(badge,c.Icon or "gem",16,16,18,ink)
				local content=scrolling(card,"Content")
				local desc=label(content,tostring(c.Content or c.Desc or c.Description or c.Note or ""),14,reg,muted)
				desc.TextWrapped,desc.TextYAlignment,desc.TextTruncate=true,Enum.TextYAlignment.Top,Enum.TextTruncate.None
				local actions={}
				local field,status
				local function action(i,def,fn)
					local b=button(content,"Action"..i,4)
					local primary=def.Variant=="Primary" or def.Primary or (def.Variant==nil and i==1)
					b.BackgroundColor3,b.BackgroundTransparency=primary and violet or white,primary and .04 or .9
					if def.Color then ui.paint(b,def.Color) end
					roundBox(b,11)
					local text=label(b,tostring(def.Title or def.Text or "OK"),14,bold,primary and ink or white)
					text.TextXAlignment=Enum.TextXAlignment.Center
					b.Activated:Connect(function()
						if ui.modal~=self then return end
						if fn then fn() return end
						if def.Close~=false and not def.KeepOpen then self:Close() end
						ui.callback(def,self)
					end)
					table.insert(actions,b)
				end
				if gate then
					field=make("TextBox",content,{Name="Key",Text="",BackgroundColor3=ink,TextColor3=white,
						ClearTextOnFocus=false,TextSize=15,PlaceholderText=c.Placeholder or "Nhập key",Font=reg,
						BorderSizePixel=0,ZIndex=4,TextTruncate=Enum.TextTruncate.AtEnd})
					roundBox(field,10)
					status=label(content,"",12,reg,rgb(255,159,164))
					local function submit()
						if ui.checking or ui.modal~=self then return end
						status.Text="Đang kiểm tra…"
						local ok,reason=khanhlyHUB:SubmitKey(field.Text)
						if not ok and ui.modal==self then status.Text=reason or "Key chưa đúng" end
					end
					action(1,{Title=c.ButtonTitle or "Xác nhận"},submit)
					field.FocusLost:Connect(function(enter) if enter then submit() end end)
				else
					local close=button(card,"Close",4)
					icon(close,"close",17,17,17,muted)
					close.Activated:Connect(function() self:Close() end)
					if c.Dismissible~=false then backdropButton.Activated:Connect(function() self:Close() end) end
					local buttons=c.Buttons or {}
					if #buttons==0 then buttons={{Title="Đóng",Callback=c.Callback}} end
					for i,def in ipairs(buttons) do action(i,def) end
				end
				function self:Fit()
					local a=stage.AbsoluteSize
					local width=clamp(a.X-24,150,kind=="Popup" and 364 or 412)
					local inner=width-40
					box(title,58,12,width-108,36)
					local close=card:FindFirstChild("Close")
					if close then box(close,width-45,13,34,34) end
					local y=ui.wrapHeight(desc.Text,inner,14)
					box(desc,2,2,inner,y)
					y+=13
					if gate then
						box(field,2,y,inner,40)
						box(status,3,y+42,inner-2,23)
						y+=70
					end
					local cols=(#actions==2 and inner>=254) and 2 or 1
					local bw=(inner-(cols-1)*8)/cols
					for i,b in ipairs(actions) do box(b,2+(i-1)%cols*(bw+8),y+math.floor((i-1)/cols)*47,bw,40) end
					y+=math.ceil(#actions/cols)*47
					local h=min(y+70,max(120,a.Y-22))
					card.Size=at(width,h)
					box(content,18,55,width-33,h-67)
					content.CanvasSize=at(0,y)
				end
				self:Fit()
				return self
			end
			return handle
		end
		function khanhlyHUB:Dialog(c) return modal(c or {},"Dialog") end
		function khanhlyHUB:Popup(c)
			local h=modal(c or {},"Popup")
			h:Show()
			return h
		end
		local gate=config.KeySystem
		if type(gate)=="table" and gate.Enabled~=false then
			local id=tostring(gate.Id or CFG.Name)
			ui.gated=true
			stage.Visible=false
			gui:SetAttribute("Authenticated",false)
			function khanhlyHUB:SubmitKey(key,fromCache)
				if not alive or not ui.gated or ui.checking then return false,"Chưa thể kiểm tra" end
				if type(key)~="string" or key=="" or #key>512 then return false,"Cần nhập key hợp lệ" end
				ui.checking=true
				local ok,accepted=pcall(function()
					if type(gate.KeyValidator)=="function" then return gate.KeyValidator(key)==true end
					if type(gate.Key)=="table" then
						for _,v in ipairs(gate.Key) do if tostring(v)==key then return true end end
						return false
					end
					return gate.Key~=nil and tostring(gate.Key)==key
				end)
				if not alive then return false end
				if not ok or not accepted then
					ui.checking=false
					return false,ok and "Key không đúng" or "Không kết nối được bộ kiểm tra"
				end
				ui.gated,ui.checking=false,false
				if ui.modal then ui.modal:Close() end
				stage.Visible=true
				gui:SetAttribute("Authenticated",true)
				gui:SetAttribute("Ready",true)
				layout(false)
				ui.syncVideo()
				if gate.SaveKey and not fromCache then
					local saved=ui.savedKey(id,key)
					if not saved then notify("Đã mở GUI nhưng chưa lưu được key.") end
				end
				ui.callback({Callback=gate.OnSuccess})
				return true
			end
			function khanhlyHUB:ForgetKey() return ui.savedKey(nil,"") end
			local saved=gate.SaveKey and ui.savedKey(id)
			if not (saved and khanhlyHUB:SubmitKey(saved,true)) and alive then
				modal(gate,"KeySystem",true):Show()
			end
		end
	end)()
	if config.BackgroundVideo then khanhlyHUB:SetBackgroundVideo(config.BackgroundVideo) end
	if #ui.top>0 or ui.smallUser then layout(false) end
	do
		local api=make("BindableFunction",nil,{Name="API"})
		api.OnInvoke = function(method,...)
			if not alive or ui.gated or not gui.Parent then return false,"GUI chưa sẵn sàng" end
			if type(method)~="string" or not methods[method] then return false,"Tên lệnh không hợp lệ" end
			local ok,result,reason=pcall(khanhlyHUB[method],khanhlyHUB,...)
			if not ok then return false,tostring(result) end
			return result,reason
		end
		gui:SetAttribute("Ready",not ui.gated)
		api.Parent=gui
	end
	self.Window=khanhlyHUB
	return khanhlyHUB
end

function Library:Notify(options)
	if not self.Window then return false end
	return self.Window:Notify(options)
end
return Library

end

local khanhlyHUB = makeLibrary()
if mode == "library" then return khanhlyHUB end

local function buildLobby()
-- Cấu hình sảnh dùng chung cho cả hai chế độ
local logo = "rbxassetid://111450164466537"
local photo = "rbxassetid://74892959476466" -- hoặc 96368639036805
local Options = {
    NewElements = true, -- Xóa dòng này hoặc đặt false để dùng 12 tab Classic
    Title="khanhlyHUB", SubTitle="Blox Fruits",
    Author="Farm, raid, sea event tự động · cập nhật 15/12",
    Icon=logo, Theme="Dark", Resizable=true,
    Background = photo,
    ZoomToolsDelay = 4, -- giây chờ trước khi ẩn thanh thu phóng
    ZoomToolsFade = 0.35,
    MinimizeDuration = 0.52,
    CharacterImage = "", -- ID số hoặc rbxassetid://...; để trống dùng Sheets bên dưới
    SliderHold = 0.20, -- Số giây giữ trước khi kéo ngang
    CharacterName = "Takanashi Hoshino", CharacterDesc = "Abydos · Hội trưởng",
    Sheets = {
        "rbxassetid://111165532119193", "rbxassetid://86336842923727",
        "rbxassetid://93406097041560", "rbxassetid://104045621137072",
    },
    Cell=Vector2.new(132,150), Columns=7, PerSheet=42, Frames=135, Fps=15, Seat=.84,
    SocialButtons = {
        {Title="YouTube",Icon="YouTube",Width=78,Account=""},
        {Title="TikTok",Icon="TikTok",Width=69,Account=""},
        {Title="Discord",Icon="Discord",Width=79,Account=""},
    },
    Presets = {
        {"Hồng","12111B","FF92B8"}, {"Tím","171329","BF97FF"}, {"Lam","0C1727","77BEFF"},
        {"Ngọc","091D1C","60E5BF"}, {"Cam","201613","FFAF7D"},
    },
    Folder = "Khanhly_Elements",
    Transparent = true, AdaptiveSize = true,
    SideBarWidth = 166, ScrollBarEnabled = true, HideSearchBar = false,
    BackgroundImageTransparency = 0.73,
    ToggleKey = Enum.KeyCode.RightShift,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function(player)
            khanhlyHUB:Popup({
                Title = "Hồ sơ",
                Content = player and player.DisplayName or "Ẩn danh",
                Icon = "ghost",
            })
        end,
    },
}

-- Cho phép client thay các tùy chọn mà không cần chỉnh bản Raw.
if type(mode) == "table" then
    for k,v in pairs(mode) do Options[k]=v end
    Options.NewElements = mode.NewElements == true
    logo,photo = Options.Icon,Options.Background
end

if Options.NewElements == true then
    -- 01. Chủ đề, biểu tượng và bản dịch
    khanhlyHUB:RegisterIcon("hub", logo)
    khanhlyHUB:Localization({
        Enabled=true, DefaultLanguage="vi", Prefix="loc:",
        Translations={
            vi={controls="Điều khiển",quick="Tùy chọn nhanh",audio="Âm thanh",notes="Ghi chú",save="Lưu",load="Tải",remove="Xóa"},
            en={controls="Controls",quick="Quick settings",audio="Sound",notes="Notes",save="Save",load="Load",remove="Delete"},
        },
    })
    local plum = khanhlyHUB:Gradient({
        [0]={Color="#382842"}, [100]={Color="#242132"},
    }, {Rotation=22})
    khanhlyHUB:AddTheme({Name="Mận", Background="#191523", Accent="#FDA2C6", Button=plum})
end

-- Chỉ tạo một cửa sổ. Trang ban đầu là Home.
local Window = khanhlyHUB:CreateWindow(Options)
Window:EditOpenButton({
    Title = "Open Example UI", Icon = logo,
    Size = UDim2.fromOffset(150,50), -- chiều rộng và chiều cao của OPEN
    CornerRadius = UDim.new(0,25), -- UDim.new(0.5,0) để bo hết hai đầu
    StrokeThickness = 2, Draggable = true,
    Color = ColorSequence.new(Color3.fromHex("FF0F7B"), Color3.fromHex("F89B29")),
})

if Options.NewElements == true then
    -- 03. Thông báo tạm thời
    local function info(message)
        khanhlyHUB:Notify({
            Title = "khanhlyHUB",
            Content = message,
            Icon = "check-circle",
            Duration = 2.4,
        })
    end

    -- 04. Nhãn phiên bản
    Window:Tag({Title="v5.0", Color=Color3.fromHex("995876")})

    -- 05. Nút trợ giúp trên thanh tiêu đề
    Window:CreateTopbarButton("Trợ giúp", "star", function()
        Window:Popup({
            Title = "Phím tắt",
            Content = "RightShift  ·  Ẩn và mở\nCtrl + K  ·  Tìm kiếm\nCtrl + 0  ·  Đặt lại mức thu phóng",
            Icon = "star",
        })
    end)

    -- 06. Nhãn FPS
    local FPSTag = Window:Tag({
        Title = "FPS: —",
        Color = Color3.fromRGB(100,150,255),
    })

    local function updateFPS(fps)
        FPSTag:SetTitle("FPS: "..fps)
        FPSTag:SetColor(Color3.fromHex(fps>=50 and "38CE92" or fps>=30 and "FFC43D" or "F35965"))
    end

    -- 07. Nhãn ping. Dùng chung sự kiện với FPS, tự ngắt khi hủy GUI.
    local PingTag = Window:Tag({
        Title = "Ping: —",
        Color = Color3.fromRGB(100,200,255),
    })

    local function updatePing(ms)
        PingTag:SetTitle(ms and "Ping: "..ms.." ms" or "Ping: —")
        PingTag:SetColor(Color3.fromHex(not ms and "8294AD" or ms<=50 and "38CE92"
            or ms<=100 and "FFC43D" or ms<=200 and "FF962E" or "F35965"))
    end

    if Window.OnStats then
        Window:OnStats(function(fps, ms)
            updateFPS(fps)
            updatePing(ms)
        end)
    else
        warn("Hãy cập nhật main.lua trên GitHub để bật tag FPS và ping.")
    end

    -- 08. Nhóm tab và từng trang
    local group = Window:TabSection({Title="Thử thành phần", Opened=true})
    local main = group:Tab({Title="loc:controls", Desc="Công tắc và phím tắt", Icon="gem"})
    local choices = group:Tab({Title="Lựa chọn", Desc="Danh sách và lệnh", Icon="menu", Wide=true})
    local notes = group:Tab({Title="loc:notes", Desc="Văn bản, ảnh và mã nguồn", Icon="Items", Wide=true})
    local appearance = Window:Tab({Title="Giao diện", Desc="Chủ đề và hiệu ứng", Icon="Settings", Wide=true})
    local profiles = Window:Tab({Title="Cấu hình", Desc="Lưu và tải tùy chọn", Icon="Stats", Wide=true})
    local about = Window:Tab({Title="Thông tin", Desc="Hồ sơ và ví dụ", Icon="info", Wide=true})

    -- 09. Section đóng mở
    local quick = main:Section({
        Flag = "Quick",
        Title = "loc:quick",
        Icon = "star",
        Box = true,
        Collapsible = true,
        Opened = true,
    })

    -- 10. Toggle dạng công tắc
    quick:Toggle({
        Flag = "Sound",
        Title = "loc:audio",
        Desc = "Bật âm thanh trong ví dụ",
        Default = true,
        Callback = function(on) print("Âm thanh", on) end,
    })

    -- 11. Toggle dạng ô tích
    quick:Toggle({
        Flag = "ConfirmDelete",
        Title = "Nhắc trước khi xóa",
        Type = "Checkbox",
        Value = true,
        Callback = function(on) print("Nhắc trước khi xóa", on) end,
    })

    -- 12. Slider số nguyên
    quick:Slider({
        Flag = "Volume",
        Title = "Âm lượng",
        Value = {Min=0, Max=100, Default=60},
        Step = 1,
        Callback = function(value) print("Âm lượng", value) end,
    })

    -- 13. Slider số thập phân
    main:Slider({
        Flag = "Factor",
        Title = "Hệ số",
        Min = 0, Max = 2, Step = .05, Default = 1.25,
        Callback = function(value) print("Hệ số", value) end,
    })

    -- 14. Gán phím
    main:Keybind({
        Flag = "NotifyKey",
        Title = "Phím thông báo",
        Key = "K",
        Mode = "Toggle",
        Callback = function(on) info(on and "Phím tắt đã bật" or "Phím tắt đã tắt") end,
    })

    -- 15. Nút bấm cơ bản
    main:Button({
        Title = "Thử thông báo",
        Callback = function() info("Thông báo hoạt động.") end,
    })

    -- 16. Nút bấm có xác nhận
    main:Button({
        Title = "Đặt lại âm lượng",
        Desc = "Xác nhận trước khi chuyển về 60",
        Icon = "Settings", IconAlign = "Left",
        Color = khanhlyHUB:Gradient({[0]={Color="#553265"}, [100]={Color="#393468"}}),
        Confirm = true,
        ConfirmTitle = "Đặt lại âm lượng?",
        Callback = function() Window:SetValue("Volume",60) end,
    })

    -- 17. Dropdown chọn một
    local single = choices:Dropdown({
        Flag = "Single",
        Title = "Chọn một",
        Values = {"Sáng","Chiều","Tối"},
        Value = "Chiều",
        Multi = false,
        Callback = function(selected) print("Đã chọn", selected) end,
    })

    -- 18. Dropdown chọn nhiều, cho phép bỏ chọn hết
    local multi = choices:Dropdown({
        Flag = "Features",
        Title = "Chọn nhiều",
        Values = {"A","B","C","D"},
        Default = {"A","C"},
        Multi = true,
        AllowNone = true,
        Callback = function(items) print("Đã chọn",table.concat(items,", ")) end,
    })

    -- 19. Dropdown có tìm kiếm, biểu tượng và lựa chọn bị khóa
    choices:Dropdown({
        Flag = "Landing",
        Title = "Màn hình bắt đầu",
        Value = "main",
        SearchBarEnabled = true,
        Values = {
            {Title="Điều khiển", Desc="Cài đặt nhanh", Value="main", Icon="gem"},
            {Title="Ghi chú", Desc="Đọc hoặc nhập nội dung", Value="notes", Icon="Items"},
            {Type="Divider", Title="Đang phát triển"},
            {Title="Thống kê", Value="stats", Icon="Stats", Locked=true},
        },
        Callback = function(key) print("Trang",key) end,
    })

    -- 20. Dropdown chạy lệnh
    choices:Dropdown({
        Title = "Thao tác",
        Type = "Menu",
        Desc = "Chạy lệnh cho từng mục",
        Values = {
            {Title="Khôi phục kích thước",Icon="shrink",Callback=function() Window:ResetZoom() end},
            {Title="Mở ghi chú",Icon="Items",Callback=function() notes:Select() end},
            {Title="Thông báo",Icon="star",Callback=function() info("Bạn vừa chọn một lệnh.") end},
        },
    })

    -- 21. Paragraph có ảnh và nhiều nút
    notes:Paragraph({
        Title = "Sổ tay",
        Image = logo,
        ImageSize = 54,
        Desc = "Lưu ghi chú cùng cấu hình của bạn.",
        Buttons = {
            {Title="Mở cấu hình", Callback=function() profiles:Select() end},
            {Title="Trợ giúp", Callback=function() info("Chạm vào ô để viết nhiều dòng.") end},
        },
    })

    -- 22. Input một dòng
    notes:Input({
        Title = "Tiêu đề",
        Placeholder = "Nhập một dòng",
        Flag = "NoteName",
        Callback = function(text) print("Tiêu đề",text) end,
    })

    -- 23. Input nhiều dòng
    notes:Input({
        Title = "Nội dung",
        Type = "Textarea",
        Flag = "NoteBody",
        Placeholder = "Nhập nhiều dòng…",
        Height = 100,
        Callback = function(text) print("Độ dài",utf8.len(text)) end,
    })

    -- 24. Đường phân cách
    notes:Divider()

    -- 25. Hiển thị mã và xử lý sao chép
    local snippet = notes:Code({
        Title = "Ví dụ Luau",
        Code = 'local volume = Window:GetValue("Volume")\nprint(volume)',
    })
    snippet:OnCopy(function(_,ok)
        print(ok and "Đã sao chép" or "Chọn và sao chép thủ công")
    end)

    -- 26. Khoảng trắng
    notes:Space(12)

    -- 27. Paragraph có ảnh bìa
    notes:Paragraph({
        Title = "Ảnh bìa",
        Thumbnail = photo,
        ThumbnailHeight = 138,
        Desc = "Ảnh tự cắt theo tỉ lệ khung.",
    })

    -- 28. Bảng chủ đề
    appearance:ThemePanel({Title="Chủ đề"})

    -- 29. Chọn màu và độ trong suốt
    appearance:Colorpicker({
        Flag = "SampleColor",
        Title = "Màu xem thử",
        Value = "#F795BA",
        Transparency = .15,
        Desc = "Chỉnh màu và độ trong suốt",
        Callback = function(color,alpha) print(color:ToHex(),alpha) end,
    })

    -- 30. Đổi ngôn ngữ cho các chuỗi có tiền tố loc
    appearance:Dropdown({
        Flag = "Locale", Title = "Ngôn ngữ mẫu",
        Values = {"vi","en"}, Default = "vi",
        Callback = function(lang) Window:SetLanguage(lang) end,
    })

    -- 31. Công tắc hiệu ứng
    appearance:Toggle({Title="Hiệu ứng chuyển cảnh",Bind="Motion"})

    -- 32. Công tắc thông báo
    appearance:Toggle({Title="Thông báo",Bind="Notifications"})

    -- 33. Thông tin tài khoản và ảnh đại diện
    local player = game:GetService("Players").LocalPlayer
    local premium = player.MembershipType==Enum.MembershipType.Premium
    local avatar = "rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=420&h=420"
    about:Paragraph({
        Title = "Xin chào, "..player.DisplayName,
        Desc = "Tuổi tài khoản  ·  "..tostring(player.AccountAge or 0).." ngày\nUser ID  ·  "..player.UserId
            .."\nTài khoản  ·  "..(premium and "Premium" or "Thường"),
        Image = avatar,
        ImageSize = 80,
    })

    -- 34. Paragraph có biểu tượng, ảnh bìa và hành động
    about:Paragraph({
        Title = "khanhlyHUB",
        Desc = "Xem các tùy chọn giao diện.",
        Image = "info", ImageSize = 30,
        Thumbnail = photo, ThumbnailSize = 100,
        Color = Color3.fromHex("30273D"),
        Buttons = {
            {Title="Mở giao diện",Icon="Settings",Callback=function() appearance:Select() end},
        },
    })

    -- 35. Paragraph cơ bản
    about:Paragraph({Title="Thông tin",Desc="Giữ rồi kéo thanh trượt. Dùng Ctrl + K để tìm nhanh."})

    -- 36. Loại bộ nhớ
    local cm = Window.ConfigManager
    profiles:Paragraph({
        Title = "Bộ nhớ",
        Desc = cm.Mode=="Memory" and "Cấu hình chỉ dùng trong phiên này." or "Chế độ lưu hiện tại • "..cm.Mode,
    })

    -- 37. Tên cấu hình
    local name = profiles:Input({
        Title = "Tên cấu hình", Flag = "ProfileName", Value = "Mặc định", Save = false,
    })

    -- 38. Chọn cấu hình đã lưu
    local saved = profiles:Dropdown({
        Title = "Đã lưu", Flag = "ProfileList", Values = cm:AllConfigs(), AllowNone = true, Save = false,
        Callback = function(v) if v~="" then name:Set(v) end end,
    })

    -- 39. Lưu, tải, xóa và làm mới danh sách
    local function run(action)
        local key = name:GetValue()
        local ok,reason = Window[action](Window,key)
        if not ok then info(reason or "Không áp dụng được cấu hình") return end
        saved:Refresh(cm:AllConfigs())
        if action~="DeleteConfig" then saved:Select(key) end
        info(({SaveConfig="Đã lưu ",LoadConfig="Đã tải ",DeleteConfig="Đã xóa "})[action]..key)
    end

    -- 40. Xác nhận xóa bằng Dialog
    local function remove()
        if not Window:GetValue("ConfirmDelete") then run("DeleteConfig") return end
        Window:Dialog({
            Title = "Xóa cấu hình?",
            Content = name:GetValue(),
            Buttons = {
                {Title="Hủy",Variant="Secondary"},
                {Title="Xóa",Variant="Primary", Callback=function() run("DeleteConfig") end},
            },
        }):Show()
    end

    -- 41. Cụm nút quản lý cấu hình
    profiles:Paragraph({
        Title = "Quản lý cấu hình",
        Buttons = {
            {Title="loc:save", Callback=function() run("SaveConfig") end},
            {Title="loc:load", Callback=function() run("LoadConfig") end},
            {Title="loc:remove", Callback=remove},
        },
    })

    -- Giữ sảnh Home khi khởi động. Có thể gọi main:Select() để vào thẳng tab Điều khiển.
    return Window
end

-- CLASSIC · 12 TAB
local Tabs = {}
Tabs.Farm = Window:Tab({ Title="Farm", Icon="Farm", Desc="Đang farm Reborn Skeleton", Heading="Auto Farm Level" })
Tabs.Fruit = Window:Tab({ Title="Fruit", Icon="Fruit", Desc="Trong túi Dragon" })
Tabs.Items = Window:Tab({ Title="Items", Icon="Items", Desc="Cày Cursed Dual Katana" })
Tabs.Melee = Window:Tab({ Title="Melee", Icon="Melee", Desc="Godhuman · 600 mastery" })
Tabs.Boss = Window:Tab({ Title="Boss", Icon="Boss", Desc="Cake Prince còn 12 phút" })
Tabs.Raid = Window:Tab({ Title="Raid", Icon="Raid", Desc="Chip Flame" })
Tabs.Sea = Window:Tab({ Title="Sea", Icon="Sea", Desc="Kitsune đang lên" })
Tabs.Race = Window:Tab({ Title="Race", Icon="Race", Desc="Mink V4 · 3 gear" })
Tabs.Event = Window:Tab({ Title="Event", Icon="Event", Desc="Event Giáng sinh", Wide=true })
Tabs.Travel = Window:Tab({ Title="Travel", Icon="Travel", Desc="Third Sea · Tiki Outpost" })
Tabs.Stats = Window:Tab({ Title="Stats", Icon="Stats", Desc="Điểm kỹ năng" })

-- Gắn hàm riêng theo Flag ở đây hoặc thay Callback trên từng nút.
local Actions = {}
local function onChange(flag)
    return function(value)
        if Actions[flag] then Actions[flag](value) end
    end
end

-- Farm
Tabs.Farm:Toggle({ Flag="Level", Title="Auto Farm Level", Desc="Tự động theo cấp hiện tại",
    Default=false, Notify=true, Callback=onChange("Level") })
Tabs.Farm:Dropdown({ Flag="Target", Title="Phương pháp farm", Desc="Chọn loại mục tiêu",
    Values={"Theo cấp","Quái gần nhất","Theo tên"}, Default="Theo cấp", Callback=onChange("Target") })
Tabs.Farm:Toggle({ Flag="Quest", Title="Nhận nhiệm vụ", Desc="Lấy nhiệm vụ trước khi bắt đầu",
    Default=true, Notify=true, Callback=onChange("Quest") })
Tabs.Farm:Dropdown({ Flag="Weapon", Title="Vũ khí", Desc="Ưu tiên khi chiến đấu",
    Values={"Melee","Sword","Fruit","Gun"}, Default="Melee", Callback=onChange("Weapon") })
Tabs.Farm:Toggle({ Flag="Mastery", Title="Farm Mastery", Desc="Ưu tiên kỹ năng cần luyện",
    Default=false, Notify=true, Callback=onChange("Mastery") })

-- Fruit
Tabs.Fruit:Dropdown({ Flag="FruitPick", Title="Trái ưu tiên", Desc="Chọn trái trong bộ sưu tập",
    Values={"Dragon","Kitsune","Buddha","Flame"}, Default="Dragon", Callback=onChange("FruitPick") })
Tabs.Fruit:Toggle({ Flag="Store", Title="Cất trái", Desc="Ghi nhớ lựa chọn cất vào túi",
    Default=true, Notify=true, Callback=onChange("Store") })
Tabs.Fruit:Toggle({ Flag="FruitNotify", Title="Thông báo trái", Desc="Nhắc khi có trái mới",
    Default=false, Notify=true, Callback=onChange("FruitNotify") })

-- Items
Tabs.Items:Dropdown({ Flag="Equipment", Title="Vật phẩm", Desc="Mục tiêu thu thập",
    Values={"Cursed Dual Katana","Soul Guitar","Yama","Tushita"}, Default="Cursed Dual Katana", Callback=onChange("Equipment") })
Tabs.Items:Toggle({ Flag="Recipe", Title="Theo dõi nguyên liệu", Desc="Đánh dấu nguyên liệu còn thiếu",
    Default=true, Notify=true, Callback=onChange("Recipe") })
Tabs.Items:Toggle({ Flag="Rare", Title="Chỉ đồ hiếm", Desc="Lọc vật phẩm thường",
    Default=false, Notify=true, Callback=onChange("Rare") })

-- Melee
Tabs.Melee:Dropdown({ Flag="Style", Title="Võ thuật", Desc="Chọn môn võ",
    Values={"Godhuman","Electric Claw","Dragon Talon","Sharkman Karate"}, Default="Godhuman", Callback=onChange("Style") })
Tabs.Melee:Toggle({ Flag="Train", Title="Luyện võ", Desc="Theo dõi tiến trình luyện",
    Default=false, Notify=true, Callback=onChange("Train") })
Tabs.Melee:Dropdown({ Flag="Skill", Title="Kỹ năng ưu tiên", Desc="Phím kỹ năng",
    Values={"Z","X","C"}, Default="Z", Callback=onChange("Skill") })

-- Boss
Tabs.Boss:Dropdown({ Flag="BossPick", Title="Chọn Boss", Desc="Mục tiêu theo dõi",
    Values={"Cake Prince","Dough King","Indra","Longma"}, Default="Cake Prince", Callback=onChange("BossPick") })
Tabs.Boss:Toggle({ Flag="Respawn", Title="Nhắc hồi sinh", Desc="Đánh dấu thời gian xuất hiện",
    Default=true, Notify=true, Callback=onChange("Respawn") })
Tabs.Boss:Toggle({ Flag="BossQuest", Title="Nhiệm vụ Boss", Desc="Ưu tiên nhiệm vụ đi kèm",
    Default=false, Notify=true, Callback=onChange("BossQuest") })

-- Raid
Tabs.Raid:Dropdown({ Flag="Chip", Title="Chip Raid", Desc="Chọn hệ nguyên tố",
    Values={"Flame","Ice","Light","Magma","Buddha"}, Default="Flame", Callback=onChange("Chip") })
Tabs.Raid:Dropdown({ Flag="RaidSkills", Title="Chọn kỹ năng", Desc="Chọn một hoặc nhiều phím",
    Values={"Z","X","C","V","F"}, Multi=true, AllowNone=true, Default={"Z"}, Callback=onChange("RaidSkills") })
Tabs.Raid:Dropdown({ Flag="Team", Title="Tổ đội", Desc="Chế độ tham gia",
    Values={"Bạn bè","Công khai","Một mình"}, Default="Bạn bè", Callback=onChange("Team") })
Tabs.Raid:Toggle({ Flag="Awaken", Title="Thức tỉnh", Desc="Nhắc nâng cấp kỹ năng",
    Default=false, Notify=true, Callback=onChange("Awaken") })

-- Sea
Tabs.Sea:Dropdown({ Flag="SeaType", Title="Sea Event", Desc="Chọn sự kiện trên biển",
    Values={"Kitsune","Leviathan","Terrorshark","Sea Beast"}, Default="Kitsune", Callback=onChange("SeaType") })
Tabs.Sea:Dropdown({ Flag="Danger", Title="Độ nguy hiểm", Desc="Chọn vùng biển",
    Values={"6","5","4","3","2","1"}, Default="6", Callback=onChange("Danger") })
Tabs.Sea:Toggle({ Flag="Island", Title="Đảo bí ẩn", Desc="Đánh dấu đảo trên bản đồ",
    Default=true, Notify=true, Callback=onChange("Island") })

-- Race
Tabs.Race:Dropdown({ Flag="RaceName", Title="Chủng tộc", Desc="Chọn tộc ưu tiên",
    Values={"Mink","Human","Angel","Shark","Cyborg","Ghoul"}, Default="Mink", Callback=onChange("RaceName") })
Tabs.Race:Dropdown({ Flag="RaceGear", Title="Bánh răng", Desc="Mốc tiến hóa",
    Values={"3 gear","2 gear","1 gear","4 gear"}, Default="3 gear", Callback=onChange("RaceGear") })
Tabs.Race:Toggle({ Flag="Moon", Title="Trăng tròn", Desc="Nhắc thời điểm thử thách",
    Default=false, Notify=true, Callback=onChange("Moon") })

-- Event: mỗi thẻ dùng được Image="rbxassetid://..." thay cho hình dựng sẵn.
local function tracked(flag,title)
    return function(enabled)
        if Actions[flag] then Actions[flag](enabled) end
        Window:Notify({Title="khanhlyHUB",Content=(enabled and "Đã theo dõi  ·  " or "Đã bỏ theo dõi  ·  ")..title})
    end
end
Tabs.Event:Event({
    Flag="Winter", Title="WINTER EVENT", Desc="Quà Giáng sinh giới hạn", Icon="snow",
    Style="Snow", Color=Color3.fromRGB(98,196,255), Secondary=Color3.fromRGB(76,80,180),
    Callback=tracked("Winter","WINTER EVENT"),
})
Tabs.Event:Event({
    Flag="Fishing", Title="FISHING EVENT", Desc="Vật phẩm giải đấu câu cá", Icon="fish",
    Style="Bubbles", Tilt=true, Color=Color3.fromRGB(53,224,210), Secondary=Color3.fromRGB(25,93,170),
    Callback=tracked("Fishing","FISHING EVENT"),
})
Tabs.Event:Event({
    Flag="Rip", Title="RIP EVENT", Desc="Phần thưởng tuần lễ Rip", Icon="Farm",
    Style="Crossed", Color=Color3.fromRGB(194,137,255), Secondary=Color3.fromRGB(103,39,164),
    Callback=tracked("Rip","RIP EVENT"),
})
Tabs.Event:Event({
    Flag="Oni", Title="RED WEEK (ONI)", Desc="Sưu tầm mặt nạ Oni", Icon="oni",
    Color=Color3.fromRGB(255,108,151), Secondary=Color3.fromRGB(158,20,64),
    Callback=tracked("Oni","RED WEEK (ONI)"),
})
Tabs.Event:Event({
    Flag="Summer", Title="SUMMER WEEK 2025", Desc="Khám phá đảo mùa hè", Icon="Sea",
    Style="Beach", Color=Color3.fromRGB(255,213,129), Secondary=Color3.fromRGB(57,169,214),
    Callback=tracked("Summer","SUMMER WEEK 2025"),
})
Tabs.Event:Event({
    Flag="Magnet", Title="MAGNET EVENT", Desc="Thu thập Magnet Tokens", Icon="magnet",
    Tilt=true, Color=Color3.fromRGB(255,150,194), Secondary=Color3.fromRGB(160,62,127),
    Callback=tracked("Magnet","MAGNET EVENT"),
})

-- Travel
Tabs.Travel:Dropdown({ Flag="World", Title="Vùng biển", Desc="Chọn thế giới",
    Values={"Third Sea","Second Sea","First Sea"}, Default="Third Sea", Callback=onChange("World") })
Tabs.Travel:Dropdown({ Flag="Destination", Title="Điểm đến", Desc="Chọn địa danh",
    Values={"Tiki Outpost","Port Town","Hydra Island","Great Tree"}, Default="Tiki Outpost", Callback=onChange("Destination") })
Tabs.Travel:Toggle({ Flag="Pin", Title="Đánh dấu", Desc="Ghi nhớ điểm đến",
    Default=true, Notify=true, Callback=onChange("Pin") })

-- Stats
Tabs.Stats:Dropdown({ Flag="Focus", Title="Chỉ số chính", Desc="Ưu tiên điểm kỹ năng",
    Values={"Melee","Defense","Sword","Gun","Blox Fruit"}, Default="Melee", Callback=onChange("Focus") })
Tabs.Stats:Toggle({ Flag="Balance", Title="Chia đều", Desc="Cân bằng chỉ số",
    Default=false, Notify=true, Callback=onChange("Balance") })
Tabs.Stats:Dropdown({ Flag="Batch", Title="Điểm mỗi lần", Desc="Chọn số lượng",
    Values={"10","25","50","100"}, Default="10", Callback=onChange("Batch") })

-- Cài đặt cũng được khai báo ở client. Bind nối nút với thuộc tính của cửa sổ.
Tabs.Settings = Window:Tab({ Title="Settings", Desc="Giao diện & chuyển động", Icon="Settings", Layout="Grid" })
local Settings = Tabs.Settings
Settings:ThemePanel({ Title="Màu giao diện", Desc="Bảng màu, nền, điểm nhấn và chuyển tab" })
Settings:Slider({ Bind="Sensitivity", Title="Độ nhạy vòng xoay", Desc="Tốc độ vuốt", Min=.6, Max=1.65, Step=.05 })
Settings:Slider({ Bind="Zoom", Title="Kích thước GUI", Desc="Giữ rồi kéo để đổi tỉ lệ", Min=.5, Max=2.5, Step=.001 })
Settings:Toggle({ Bind="Motion", Title="Hiệu ứng chuyển cảnh", Desc="Bốn dải màu lần lượt lướt qua" })
Settings:Toggle({ Bind="Notifications", Title="Thông báo", Desc="Hiện thẻ thông báo", Notify=true })
Settings:Dropdown({ Bind="NoticePosition", Title="Vị trí thông báo", Desc="Chọn góc hiển thị",
    Values={"Trên phải","Dưới phải","Trên trái","Dưới trái"} })
Settings:Button({ Flag="DockReset", Title="Nút OPEN", Desc="Đặt lại vị trí nút mở", Icon="back",
    Callback=function()
        Window:ResetOpenPosition()
        Window:Notify({Title="khanhlyHUB",Content="Đã đặt lại vị trí nút OPEN"})
    end })
Settings:Toggle({ Bind="Sprite", Title="Hoạt ảnh nhân vật", Desc="135 khung hình · 15 FPS" })
Settings:Toggle({ Bind="Art", Title="Hình minh họa", Desc="Nhân vật và bìa sự kiện" })
Settings:Toggle({ Bind="Marquee", Title="Chữ chạy nền", Desc="Tên tab phía sau nhân vật" })
Settings:Toggle({ Bind="Telemetry", Title="Thông số thiết bị", Desc="Thời gian, FPS, ping và RAM" })
return Window
end

buildLobby()
return khanhlyHUB
