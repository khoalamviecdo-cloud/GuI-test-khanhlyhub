-- khanhlyHUB 4.2 • V2 | ModuleScript hoặc main.lua
-- Chỉ tạo giao diện khi gọi :CreateWindow(). Không tải thêm mã từ mạng.
local Library = {Version="4.2"}
-- Dùng từ LocalScript khác trên cùng máy khách, không khởi tạo thêm cửa sổ.
local methods = {
    GetValue=true,SetValue=true,SetCharacterImage=true,SetZoom=true,ResetZoom=true,
    SetTransitionColors=true,EditOpenButton=true,SetColors=true,SetTheme=true,
    Notify=true,ClearNotifications=true,Open=true,Minimize=true,Toggle=true,
    ToggleFullscreen=true,SelectTab=true,ResetOpenPosition=true,Destroy=true,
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

function Library:CreateWindow(config)
    config = config or {}
    local khanhlyHUB = {}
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
        User = config.User or {},
        Side = math.clamp(tonumber(config.SideBarWidth) or 166,136,240),
        Name = tostring(config.Title or "khanhlyHUB"),
        Author = tostring(config.Author or "khanhlyHUB"),
        Size = config.Size or UDim2.fromOffset(680,420),
    }
    CFG.Fps=math.clamp(tonumber(CFG.Fps) or 15,1,60)
    CFG.Frames=math.max(1,math.floor(tonumber(CFG.Frames) or 135))
    CFG.PerSheet=math.max(1,math.floor(tonumber(CFG.PerSheet) or 42))
    CFG.Columns=math.max(1,math.floor(tonumber(CFG.Columns) or 7))
    CFG.Images.Logo = config.Icon or CFG.Images.Logo
    CFG.Images.Background = config.Background or CFG.Images.Background
    if config.Hotkey then CFG.Hotkey = config.Hotkey end
    CFG.Brand,CFG.Game=CFG.Name:match("^(.-)%s+[xX]%s+(.+)$")
    CFG.Brand=tostring(config.Brand or CFG.Brand or CFG.Name)
    CFG.Game=tostring(config.SubTitle or CFG.Game or CFG.Name)
    local function normalizeAsset(key)
        local id = tostring(key or "")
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
        return make("TextLabel",p,{Name = "Label",Text = s, TextColor3 = c or white, TextSize = size,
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
        if type(key)=="string" and (key:match("^rbxassetid://") or key:match("^%d+$")) then return normalizeAsset(key) end
        return normalizeAsset(CFG.Images[key])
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
    local changed = make("BindableEvent",gui,{Name = "Changed"})
    local alive, connections = true,{}
    local function listen(signal,fn) table.insert(connections,signal:Connect(fn)) end
    local function cleanup()
        if not alive then return end
        alive = false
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
            if not alive or not settings.Notifications then return false end
            if type(config)~="table" then config = {Content=tostring(config)} end
            local duration = clamp(tonumber(config.Duration) or 2.8,.5,30)
            local accent = config.Type=="Error" and rgb(255,125,124) or violet
            local f = frame(stack,"Notice",1,panel,16)
            stroke(f,accent,.48)
            local badge = box(frame(f,"Badge",1,accent,true),12,17,32,32)
            icon(badge,config.Type=="Error" and "close" or "check",16,16,18,ink)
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
            return true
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
            if not alive then return end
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
    function ui.quantize(r,value)
        local lo,hi,step = r[6],r[7],r[8]
        return round(clamp(lo+round((value-lo)/step)*step,lo,hi)*1000)/1000
    end
    function ui.valueText(key,value)
        if key=="Zoom" then return round(value*100).."%" end
        if key=="Sensitivity" then return string.format("%.2f×",value) end
        if type(value)=="table" then return #value>0 and table.concat(value,"  ·  ") or "Chưa chọn" end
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
        local text = string.upper(tabs[index][1]).."  ·  "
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
        return #tabs>0 and not (ui.drawer or pageIndex or searching or hidden or transition)
    end
    local function isPress(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    local function begin(i,mode,target)
        if ui.flying or not isPress(i) or (transition and mode~="dock") or (ui.drawer and mode~="drag") or (hidden and mode~="dock") then return end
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
        local sub = label(bg,tab[2],11,reg,rgb(210,199,213))
        local num = label(bg,tostring(index),10,reg)
        local info = {b=b,bg=bg,edge=edge,circle=circle,tint=tint,resize=resize,
            title=title,sub=sub,num=num,full=measure(tab[2],11,reg)+72,width=measure(tab[1],12,bold)}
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
            local h = (compact and 46 or 48)*s
            local w = min(wheel.Size.X.Offset-x-10,(max(141,p.full))*s+(1-focus)*10+hot*25)
            w = max(w,80)
            local diameter,tx = h-11*s,round(52*s)
            box(p.b,x,y,w,max(h,min(53,o.pitch-2)))
            p.bg.Size = at(w,h)
            p.bg.BackgroundColor3 = panel:Lerp(pink,.12*light)
            p.bg.BackgroundTransparency = 1-clamp((.57+.37*light+hot)*fade,0,1)
            p.edge.Color,p.edge.Transparency = white:Lerp(pink,light),1-fade*(.058+.49*light+hot)
            box(p.circle,h/2,h/2,diameter,diameter)
            p.circle.BackgroundColor3 = border:Lerp(pink,light)
            p.circle.BackgroundTransparency = 1-fade*(.44+.56*light)
            p.resize.Scale = s*18/24
            p.tint(white:Lerp(ink,light),1-fade*(.82+.18*light))
            local fs = round((portrait or compact) and 14*s or 12*s)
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
        local arrow=icon(dock,"next",106,25,13,white)
        local symbol,gradient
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
            if typeof(opt.Color)=="ColorSequence" then
                if not gradient then gradient=make("UIGradient",ui.dockEdge,{Rotation=20}) end
                gradient.Color=opt.Color
                ui.dockColor=rgb(255,255,255)
            else
                if gradient then gradient:Destroy() gradient=nil end
                ui.dockColor=typeof(opt.Color)=="Color3" and opt.Color or nil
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
    box(label(sidebar,CFG.User.Anonymous and "Ẩn danh" or player.DisplayName,13,bold),56,12,CFG.Side-64,20)
    box(label(sidebar,CFG.User.Anonymous and "••••" or "@"..player.Name,11,reg,muted),56,30,CFG.Side-64,15)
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
        pageTitle.Text = tabs[i].Heading or key
        pageSub.Text = tabs[i][2]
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
            roundBox(b,14)
            local edge = stroke(b,border,.67)
            b.MouseEnter:Connect(function() tween(edge,.16,{Transparency=.18,Color=violet}) end)
            b.MouseLeave:Connect(function() tween(edge,.2,{Transparency=.67,Color=border}) end)
            rows[name] = {y,edge}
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
                        if cancel or not khanhlyHUB:SetValue(r[1],value) then restore() end
                    end
                end
                begin(i,"slider",action)
            end)
        end
        -- Phần trăm dựa trên kích thước tuyệt đối của thanh sau UIScale.
        local function slider(r,x,y,w)
            local key,title = r[1],r[2]
            local extra = r.Callback and r[3]~="" and 16 or 0
            local b = rowBase(key,x,y,w,66+extra)
            box(label(b,title,14,bold),14,5,w-98,23)
            if extra>0 then box(label(b,r[3],12,reg,muted),14,26,w-28,16) end
            local number = box(label(b,"",14,bold,violet),w-80,5,65,23)
            number.TextXAlignment = Enum.TextXAlignment.Right
            local hit = box(button(b,"Slider"),0,26+extra,w,40)
            local track = box(frame(hit,"Rail",1,white,true),17,16,w-34,5)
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
        end
        local function addOption(r,y,w,group,x)
            local key,title,description,mode = table.unpack(r)
            local h = portrait and 55 or (compact and 54 or (tabs[pageIndex].Grid and 60 or 48))
            local b = rowBase(key,x or 3,y,w,h)
            local pick,action = type(mode)=="table",r[5]=="button"
            local cap = (pick or action) and w-54 or w-88
            box(label(b,title,15,bold),15,h/2-20,cap,21)
            local note = box(label(b,description,12,reg,(pick or action) and violet or muted),15,h/2+1,cap,18)
            if pick then
                icon(b,"next",w-28,h/2,17,violet)
                ui.rows[key] = function()
                    note.Text = ui.valueText(key,settings[key])
                    if settings[key]=="" or (type(settings[key])=="table" and #settings[key]==0) then
                        note.Text = description~="" and description or "Chưa chọn"
                    end
                end
                ui.rows[key]()
                b.Activated:Connect(function() ui.openDrawer(r) end)
            elseif action then
                icon(b,r.Icon or "next",w-28,h/2,17,violet)
                b.Activated:Connect(function()
                    if transition or ui.drawer or input then return end
                    changed:Fire(group,key,true)
                    ui.callback(r)
                end)
            else
                ui.rows[key] = switch(b,key,w,h)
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
            local height = r.Open and 193 or 56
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
            local function paint(code)
                local c = ui.parseColor(code)
                sample.BackgroundColor3,field.Text = c,"#"..code
                for _,draw in ipairs(paints) do draw(code) end
            end
            if r.Open then
                for j,ch in ipairs({"R","G","B"}) do
                    local hit = box(button(b,ch,4),8,55+(j-1)*43,w-16,42)
                    local tone = ({rgb(255,127,156),rgb(105,225,174),rgb(130,176,255)})[j]
                    box(label(hit,ch,13,bold,tone),7,0,20,42)
                    local rail = box(frame(hit,"Rail",1,white,true),31,19,w-105,5)
                    rail.BackgroundTransparency = .85
                    local progress = frame(rail,"Fill",1,tone,true)
                    local thumb = frame(rail,"Handle",2,white,true)
                    thumb.Size,thumb.AnchorPoint = at(14,14),mid
                    local n = box(label(hit,"",13,bold),w-62,0,37,42)
                    n.TextXAlignment = Enum.TextXAlignment.Right
                    local k = 2*j-1
                    paints[j] = function(code)
                        local v = tonumber(code:sub(k,k+1),16)
                        n.Text = tostring(v)
                        progress.Size,thumb.Position = rel(v/255,1),rel(v/255,.5)
                    end
                    ui.holdSlider(hit,rail,thumb,r,function(x)
                        local v=round(255*clamp((x-rail.AbsolutePosition.X)/max(1,rail.AbsoluteSize.X),0,1))
                        local code=settings[key]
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
        local function renderRow(r,y,w,group)
            local key,kind = r[1],r[5]
            if kind=="slider" then
                slider(r,3,y,w)
                return y+74+(r.Callback and r[3]~="" and 16 or 0)
            elseif kind=="section" then
                local b,edge = rowBase(key,3,y,w,36)
                b.BackgroundTransparency,edge.Transparency = 1,1
                b.Active,b.Selectable = false,false
                box(frame(b,"Mark",1,violet,true),3,9,4,18)
                box(label(b,r[2],16,heavy),16,0,w-18,36)
                return y+39
            elseif kind=="color" then
                return picker(r,y,w)
            elseif kind=="input" then
                local h = r[3]~="" and 99 or 80
                local b = rowBase(key,3,y,w,h)
                box(label(b,r[2],15,bold),14,5,w-28,23)
                if h>80 then box(label(b,r[3],12,reg,muted),14,27,w-28,17) end
                local field = box(textBox(b,"Input",r.Placeholder),12,h-45,w-24,35)
                field.ClearTextOnFocus = r.ClearTextOnFocus
                ui.rows[key] = function() field.Text=settings[key] end
                ui.rows[key]()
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
            local pw=(w-28-(n-1)*6)/n
            local compactTiles=portrait or pw<75
            for i,preset in ipairs(ui.presets) do
                local tile = box(button(themeBox,"Preset"..i),14+(pw+6)*(i-1),34,pw,42)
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
            colorField(themeBox,14,86,half,"Nền","MainColor")
            colorField(themeBox,22+half,86,half,"Nhấn","Accent")
            box(label(themeBox,"Màu chuyển tab",13,bold),14,130,w-28,22)
            colorField(themeBox,14,157,half,"1 · 3","StripeA")
            colorField(themeBox,22+half,157,half,"2 · 4","StripeB")
            return y+220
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
        local lastPage
        refreshPage = function(focus)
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
            local tab,controls=tabs[pageIndex],options[group]
            local i=1
            while i<=#controls do
                local row=controls[i]
                local kind=row[5]
                if kind=="theme" then
                    y=themePanel(row,y,w)
                    i+=1
                elseif kind=="event" then
                    local cols=w>=510 and 2 or 1
                    local width=math.floor((w-(cols-1)*12)/cols)
                    for col=0,cols-1 do
                        local item=controls[i]
                        if not item or item[5]~="event" then break end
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
                        if not item then break end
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
            end
            if #controls==0 then
                local hint=box(label(list,"Chưa có tùy chọn",14,reg,muted),3,10,w,44)
                hint.TextXAlignment=Enum.TextXAlignment.Center
            end
            list.CanvasSize = at(0,y+3)
            local top = scrollY[pageIndex] or 0
            if focus and rows[focus] then
                local target = rows[focus]
                top = target[1]-5
                target[2].Color,target[2].Transparency = violet,.02
                tween(target[2],.85,{Transparency=.63})
            end
            list.CanvasPosition = v2(0,clamp(top,0,max(0,y+3-list.Size.Y.Offset)))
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
    local field = frame(header,"Field",5,rgb(41,36,57),true)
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
        local noMatch = label(results,"Không tìm thấy kết quả",14,reg,muted)
        function ui.reindex()
            for _,r in ipairs(records) do if r.item then r.item:Destroy() end end
            table.clear(records)
            for i,tab in ipairs(tabs) do
                table.insert(records,{i,nil,tab[1],fold(tab[1].." "..tab[2])})
                for _,r in ipairs(options[tab[1]]) do
                    table.insert(records,{i,r[1],r[2],fold(r[2].." "..r[3].." "..tab[1])})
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
            if on and config.HideSearchBar then return end
            if on then ui.stopCapture() end
            if (on and (hidden or transition or ui.drawer or input)) or on==searching then return end
            serial += 1
            local version = serial
            searching,pending,input = on,nil,nil
            ui.grip.Visible=CFG.Resize and not expanded and not on
            if on then
                clearNotice()
                rotateTo(orbit.x)
                field.Visible,searchLayer.Visible,query.Visible = true,true,true
                field.Size = at(headerSize,headerSize)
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
                task.delay(settings.Motion and .18 or 0,function()
                    if alive and serial==version then field.Visible = false end
                end)
            end
        end
        query:GetPropertyChangedSignal("Text"):Connect(filter)
        query.FocusLost:Connect(function(enter)
            if searching and enter and first then go(first) end
        end)
        dismiss.Activated:Connect(function() setSearch(false) end)
        searchClose.Activated:Connect(function()
            if query.Text=="" then setSearch(false) else query.Text="" query:CaptureFocus() end
        end)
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
            local count = 0
            for _,choice in ipairs(state.items) do
                local show = choice.text:find(text,1,true)~=nil
                choice.btn.Visible = show
                if show then
                    choice.btn.Position = at(2,2+count*46)
                    count += 1
                end
            end
            state.empty=count==0
            state.hintText()
            choices.CanvasPosition,choices.CanvasSize = v2(0,0),at(0,count*46+4)
        end
        function ui.openDrawer(r)
            if input or transition or hidden or searching or ui.drawer then return end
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
            local values = r and r[4] or tabs
            local searchable = #values>=4
            local top = searchable and 104 or 58
            body.Size,body.Position = at(width,height),UDim2.new(1,width,0,8)
            body.BackgroundColor3,edge.Color = panel,violet
            box(heading,18,10,width-64,36)
            heading.Text = r and r[2] or "Chuyển tab"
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
            for index,value in ipairs(values) do
                local text = r and tostring(value) or value[1]
                local item = button(choices,"Pick")
                local iw = width-34
                item.Size = at(iw,41)
                roundBox(item,10)
                if not r then icon(item,value.Icon,22,21,17,violet) end
                local tx = r and 15 or 42
                local title = box(label(item,text,14,bold),tx,0,iw-tx-38,41)
                local check = icon(item,"check",iw-21,20,17,violet)
                local function paint()
                    local selected = not r and index==pageIndex or (r and settings[key]==value)
                    if multi then selected = table.find(settings[key],value)~=nil end
                    check.Visible = selected==true
                    item.BackgroundColor3 = selected and violet or white
                    item.BackgroundTransparency = selected and .80 or .96
                    title.TextColor3 = selected and violet or white
                end
                paint()
                table.insert(state.items,{btn=item,text=ui.fold(text),paint=paint})
                item.MouseEnter:Connect(function() tween(item,.12,{BackgroundTransparency=.82}) end)
                item.MouseLeave:Connect(function()
                    tween(item,.12,{BackgroundTransparency=check.Visible and .80 or .96})
                end)
                item.Activated:Connect(function()
                    if ui.drawer~=state then return end
                    if not r then
                        ui.closeDrawer(true)
                        if index~=pageIndex then openTab(index) end
                    elseif multi then
                        local selected = table.clone(settings[key])
                        local atIndex = table.find(selected,value)
                        if atIndex and #selected==1 and not r.AllowNone then
                            footer.Text = "Cần giữ ít nhất một lựa chọn"
                            return
                        end
                        if atIndex then table.remove(selected,atIndex) else table.insert(selected,value) end
                        khanhlyHUB:SetValue(key,selected)
                    else
                        ui.closeDrawer()
                        khanhlyHUB:SetValue(key,r.AllowNone and settings[key]==value and "" or value)
                    end
                end)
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
                if name==preset[1] then return self:SetColors(preset[2],preset[3]) end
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
            baseline=max(.01,min(a.X*(portrait and .93 or .868)/W,a.Y*.923/H,
                config.Size and 1 or CFG.MaxScale,fit))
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
            local iconBox=frame(shape,"Emblem",1,pink,true)
            iconBox.AnchorPoint=mid
            local logo=image(iconBox,"Texture","",2)
            logo.ScaleType=Enum.ScaleType.Crop
            roundBox(logo,true)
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
                local reveal=ease(.94,1,t)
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
                shape.BackgroundTransparency=1-cover*(1-reveal)
                edge.Color=pink
                edge.Transparency=1-.86*cover*(1-reveal)
                local tile=ui.dockTile
                local finalSize=tile.Size.X.Offset
                local side=mix(disk*.82,finalSize,unfold)
                local offsetX=tile.Position.X.Offset+finalSize*.5-dw*.5
                iconBox.Position=UDim2.new(.5,round(offsetX*unfold),.5,0)
                iconBox.Size=at(round(side),round(side))
                iconBox.BackgroundColor3=pink
                local alpha=1-ease(.12,.38,t)*(1-reveal)
                iconBox.BackgroundTransparency=alpha
                logo.ImageTransparency=alpha
                letter.TextTransparency=alpha
                letter.Visible=logo.Image=="" or not logo.IsLoaded
                shape.Visible=true
                window.Visible=t<.19 and orbit.radius~=nil
                dock.Visible=t>=.94
            end
            -- Chỉ dùng cho chiều ẩn. Giữ nguyên nhịp mở của phiên bản trước.
            ui.hideDuration=clamp(tonumber(config.HideDuration) or duration*2.1,.75,1.8)
            ui.liquidPath=false
            ui.drawPool=(function()
                local water=frame(shape,"Water",2)
                ui.water=water
                water.Visible=false
                local wake={}
                for i=1,5 do
                    local bead=frame(water,"Flow"..i,1,black,true)
                    bead.AnchorPoint=mid
                    wake[i]=bead
                end
                local rings={}
                for i=1,2 do
                    local ring=frame(water,"Ripple"..i,2,nil,true)
                    ring.AnchorPoint,ring.Position=mid,rel(.5,.5)
                    local rim=stroke(ring,white,1,1)
                    grad(rim,rgb(204,217,232),rgb(56,66,84),60)
                    rings[i]={ring,rim}
                end
                local sheen=frame(water,"Meniscus",2,white)
                local glossCorner=roundBox(sheen,24)
                grad(sheen,rgb(176,192,210),rgb(37,42,54),77,
                    {{0,.3},{.09,.78},{.26,.98},{.54,1},{.87,.96},{1,.67}})
                local glint=frame(water,"Glint",3,white,true)
                glint.AnchorPoint=mid
                glint.Rotation=-27
                -- Xung lò xo tắt dần, tính theo tiến độ để đảo chiều không bị nhảy hình.
                local function pulse(u)
                    if u<=0 or u>=1 then return 0 end
                    return math.sin(u*math.pi*2.4)*math.exp(-3.5*u)*(1-u)
                end
                return function(t)
                    local a=stage.AbsoluteSize
                    local dw,dh=dock.Size.X.Offset,dock.Size.Y.Offset
                    local dx,dy=dock.Position.X.Offset,dock.Position.Y.Offset
                    local cover=ease(0,.17,t)
                    local gather=ease(.17,.55,t)
                    local flight=ease(.37,.764,t)
                    local land=ease(.634,.764,t)
                    local spread=ease(.798,.925,t)
                    local reveal=ease(.925,1,t)
                    local speed=4*flight*(1-flight)
                    local startW,startH=W*current,H*current
                    local full=clamp(min(startW,startH)*.21,54,108)
                    local endSize=clamp(min(dw,dh)*.44,13,32)
                    local drop=mix(full,min(full,dh*.94),flight)
                    -- Hai trục co lệch nhịp, rồi giọt nước tròn hẳn trước khi nở ra thành OPEN.
                    local pressure=.18*pulse((t-.34)/.36)+.115*pulse((t-.62)/.18)
                    local squeeze=math.sin(math.pi*gather)*.083+pressure
                    local w=mix(startW,drop,gather)*(1+squeeze)
                    local h=mix(startH,drop,gather)/(1+squeeze)
                    w,h=mix(w,endSize,land),mix(h,endSize,land)
                    local settle=pulse((t-.876)/.049)
                    w=mix(w,dw,spread)*(1+.044*settle)
                    h=mix(h,dh,ease(.798,.904,t))*(1-.065*settle)
                    -- Giữ đường bay trong vùng nhìn thấy, kể cả khi phóng lớn hoặc xoay màn hình.
                    local inset=min(full*.5,a.X*.5,a.Y*.5)
                    local ax=mix(px,clamp(px,inset,a.X-inset),gather)
                    local ay=mix(py,clamp(py,inset,a.Y-inset),gather)
                    local vx,vy=dx-ax,dy-ay
                    local distance=math.sqrt(vx*vx+vy*vy)
                    local lift=min(distance*.18,68,a.Y*.12,max(0,min(ay,dy)-inset))
                    local x,y=mix(ax,dx,flight),mix(ay,dy,flight)-lift*speed
                    local targetRadius=ui.dockCorner.CornerRadius
                    local radius=clamp(targetRadius.Scale*min(dw,dh)+targetRadius.Offset,0,min(dw,dh)*.5)
                    local r=mix((portrait and 24 or 27)*current,min(w,h)*.5,ease(.145,.46,t))
                    r=mix(r,radius,ease(.823,.925,t))
                    if a.X>0 and a.Y>0 then
                        shape.Position=rel(x/a.X,y/a.Y)
                        shape.Size=rel(w/a.X,h/a.Y)
                    end
                    corner.CornerRadius=UDim.new(clamp(r/max(1,min(w,h)),0,.5),0)
                    glossCorner.CornerRadius=corner.CornerRadius
                    shape.BackgroundColor3=black
                    shape.BackgroundTransparency=1-cover*(1-reveal)
                    edge.Color=rgb(149,162,180)
                    edge.Transparency=1-.34*cover*(1-reveal)*(1-speed)
                    water.Visible=t>0 and t<.94
                    iconBox.Visible=false
                    local wet=cover*(1-ease(.75,.92,t))
                    sheen.BackgroundTransparency=1-wet*.25
                    -- Các khối tròn đen gối nhau theo tiếp tuyến tạo đuôi nước mềm.
                    local tangentY=vy-4*lift*(1-2*flight)
                    local len=max(1,math.sqrt(vx*vx+tangentY*tangentY))
                    local pull=speed*ease(.41,.535,t)*(1-land)*min(1,distance/125)
                    for i,bead in ipairs(wake) do
                        bead.Visible=pull>.01
                        if bead.Visible then
                            local u=i/#wake
                            local lag=u*pull*.77
                            local size=1-u*.47
                            bead.Position=rel(.5-vx/len*lag,.5-tangentY/len*lag)
                            bead.Size=rel(size,size)
                        end
                    end
                    for i,ring in ipairs(rings) do
                        local phase=(t-.037-(i-1)*.086)/.40
                        local shown=phase>0 and phase<1
                        ring[1].Visible=shown
                        if shown then
                            local ratio=.94-.85*ease(0,1,phase)
                            ring[1].Size=rel(ratio,ratio)
                            ring[2].Transparency=1-.24*math.sin(phase*math.pi)*cover
                        end
                    end
                    glint.Position=rel(.33,.19+.025*speed)
                    glint.Size=rel(.18,.044)
                    glint.BackgroundTransparency=1-.52*ease(.39,.54,t)*(1-land)
                    shape.Visible=true
                    window.Visible=t<.17 and orbit.radius~=nil
                    dock.Visible=t>=.925
                    if dock.Visible then ui.dockEdge.Transparency=1-.97*reveal end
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
                    if ui.liquidPath then
                        ui.drawPool(fold)
                    else
                        ui.water.Visible=false
                        iconBox.Visible=true
                        if logo.Image~=ui.dockURL then logo.Image=ui.dockURL end
                        draw(fold)
                    end
                elseif shape.Visible or ui.toggling then
                    shape.Visible=false
                    if ui.liquidPath then ui.dockEdge.Transparency=.03 end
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
    local function showTools()
        ui.menu.Visible = pageIndex ~= nil
        backBtn.Visible = pageIndex ~= nil
        brand.Visible,logo.Visible = not pageIndex,not pageIndex
        zoomIcon.Visible,shrinkIcon.Visible = not expanded,expanded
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
            gameTitle.TextSize = clamp(math.floor(26*gameTitle.Size.X.Offset/max(1,measure(gameTitle.Text,26,heavy))),14,26)
            gameTitle.TextWrapped = tall
            gameTitle.TextYAlignment = Enum.TextYAlignment.Center
            box(gameSub,sx,gy+34,tall and 151 or W*.49,tall and 34 or 19)
            gameSub.TextWrapped = tall
            gameSub.Text = CFG.Author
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
        end
        layout = function(animate)
            local a = stage.AbsoluteSize
            if a.X<1 or a.Y<1 then return end
            if not hidden and not ui.flying then window.Visible = true end
            portrait = a.X/a.Y < 1.03
            compact = not portrait and (a.Y<410 or a.X<680)
            W=clamp(round(a.X*CFG.Size.X.Scale+CFG.Size.X.Offset),510,1260)
            H=clamp(round(a.Y*CFG.Size.Y.Scale+CFG.Size.Y.Offset),310,860)
            if portrait then W,H=360,620
            elseif compact and not config.Size then W,H=610,354 end
            window.Size = at(W,H)
            for _,corner in ipairs(ui.corners) do
                corner.CornerRadius=UDim.new(0,portrait and 24 or 27)
            end
            ui.placeDock()
            ui.zoomTarget(animate and not hidden)
            ui.reflowNotices()
            if ui.drawer then ui.closeDrawer(true) end
            headerSize = (compact or portrait) and 38 or 33
            local gap = portrait and 5 or 6
            local top = compact and 8 or 12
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
            box(backBtn,14,top,headerSize,headerSize)
            box(ui.menu,20+headerSize,top,headerSize,headerSize)
            box(dragger,0,0,nextX,header.Size.Y.Offset)
            logo.Position = at(31,top+headerSize/2)
            box(brand,54,top,max(0,nextX-60),headerSize)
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
            showTools()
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
            if idx then
                orbit.x,orbit.target,orbit.v,orbit.dirty = idx,idx,0,true
                updateWord(idx)
                pageHeading(idx)
                arrangePage()
            end
            refreshPage(focus)
            showTools()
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
            if settings[r[1]]==key.Name then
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
    local function stats()
        local ping,memory = "—","—"
        local success,value = pcall(function() return player:GetNetworkPing() end)
        if success then ping = round(value*1000).." ms" end
        success,value = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        if success then memory = round(value).." MB" end
        local time = string.format("%02d:%02d:%02d",math.floor(elapsed/3600),math.floor(elapsed/60)%60,math.floor(elapsed)%60)
        met[1].Text,met[2].Text,met[3].Text,met[4].Text = time,tostring(fps),ping,memory
        miniStats.Text = time.."    ·    "..fps.." FPS    ·    "..ping.."    ·    "..memory
    end
    ui.applyColors()
    if config.Theme then khanhlyHUB:SetTheme(config.Theme) end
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
        ui.tickNotices(delta)
        elapsed,elapsedSample,frameCount = elapsed+delta,elapsedSample+delta,frameCount+1
        if elapsedSample>=.6 then
            fps = round(frameCount/elapsedSample)
            elapsedSample,frameCount = 0,0
            if not hidden and pageIndex and settings.Telemetry then stats() end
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
        local function unique(values)
            assert(type(values)=="table","Values phải là một mảng")
            local result,seen={},{}
            for _,item in ipairs(values) do
                local value=tostring(item)
                if value~="" and not seen[value] then
                    seen[value]=true
                    table.insert(result,value)
                end
            end
            return result
        end
        function ui.selected(r,value)
            local result={}
            if type(value)=="table" then
                for _,choice in ipairs(r[4]) do
                    if table.find(value,choice) or value[choice]==true then table.insert(result,choice) end
                end
            elseif type(value)=="string" and table.find(r[4],value) then
                table.insert(result,value)
            end
            return result
        end
        function control:GetValue()
            return khanhlyHUB:GetValue(self.Flag)
        end
        function control:SetValue(value)
            return khanhlyHUB:SetValue(self.Flag,value)
        end
        control.Set=control.SetValue
        function control:SetValues(values)
            local r=self.Row
            if not alive or type(r[4])~="table" then return false end
            local new=unique(values)
            if #new==0 and not r.AllowNone then return false,"Danh sách trống" end
            local v=settings[r[1]]
            if ui.drawer and ui.drawer.key==r[1] then ui.closeDrawer(true) end
            r[4]=new
            if r[5]=="multi" then
                v=ui.selected(r,v)
                if #v==0 and not r.AllowNone then v={new[1]} end
            elseif not table.find(new,v) then v=r.AllowNone and "" or new[1] end
            return self:SetValue(v)
        end
        control.Refresh=control.SetValues
        function control:Press()
            if not alive or self.Row[5]~="button" then return false end
            changed:Fire(self.Group,self.Flag,true)
            ui.callback(self.Row)
            return true
        end
        local systemTypes={
            Theme="theme",Zoom="slider",Sensitivity="slider",NoticePosition="dropdown",
            Motion="toggle",Notifications="toggle",Sprite="toggle",Art="toggle",
            Telemetry="toggle",Marquee="toggle",
        }
        local function register(tab,c,kind)
            assert(alive,"Cửa sổ đã bị hủy")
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
            local value=c.Default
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
                r[4]=unique(c.Values)
                r.AllowNone=c.AllowNone==true
                assert(#r[4]>0 or r.AllowNone,"Cần Values hoặc AllowNone=true")
                if c.Multi then
                    r[5]="multi"
                    value=ui.selected(r,value)
                    if #value==0 and not r.AllowNone then value={r[4][1]} end
                elseif not table.find(r[4],value) then
                    value=r.AllowNone and "" or r[4][1]
                end
            elseif kind=="slider" then
                local range=ui.ranges[key]
                r[6],r[7]=tonumber(c.Min) or (range and range[6] or 0),tonumber(c.Max) or (range and range[7] or 100)
                if range then r[6],r[7]=max(r[6],range[6]),min(r[7],range[7]) end
                assert(r[7]>r[6],"Max phải lớn hơn Min")
                r[8]=tonumber(c.Step) or (range and range[8]) or 10^(-clamp(math.floor(tonumber(c.Rounding) or 0),0,3))
                assert(r[8]>0,"Step phải dương")
                value=ui.quantize(r,tonumber(value) or r[6])
            elseif kind=="input" then
                r.NumericOnly,r.ClearTextOnFocus=c.NumericOnly==true,c.ClearTextOnFocus==true
                r.Placeholder=tostring(c.Placeholder or "Nhập nội dung…")
                value=tostring(value or "")
                if r.NumericOnly and not tonumber(value) then value="" end
            elseif kind=="color" then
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
            ui.entries[key]={row=r,group=tab.Title}
            table.insert(options[tab.Title],r)
            if value~=nil then update(key,value) end
            ui.searchDirty=true
            if searching then filter() end
            if pageIndex==tab.Index then refreshPage() end
            return entry
        end
        for name,kind in pairs({Button="button",Toggle="toggle",Slider="slider",Dropdown="dropdown",
            TextInput="input",Keybind="key",ColorPicker="color",Section="section",Event="event",ThemePanel="theme"}) do
            tabMethods[name]=function(self,c) return register(self,c,kind) end
        end
        function tabMethods:Select() return khanhlyHUB:SelectTab(self.Index) end
        function khanhlyHUB:Tab(c)
            assert(alive and type(c)=="table","Cần bảng cấu hình tab")
            local index=#tabs+1
            local title=tostring(c.Title or ("Tab "..index))
            assert(title~="" and not options[title] and title~="Home","Tên tab đã dùng: "..title)
            local tab={title,tostring(c.Desc or c.Description or CFG.Author),Icon=c.Icon or title,
                Heading=c.Heading,index=index,Grid=c.Layout=="Grid",Wide=c.Layout=="Grid" or c.Wide==true}
            if ui.drawer then ui.closeDrawer(true) end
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
    function khanhlyHUB:SetValue(key,value)
        if not alive then return false,"GUI đã đóng" end
        if key=="CharacterImage" then return self:SetCharacterImage(value) end
        if key=="Theme" then return self:SetTheme(value) end
        if key=="StripeA" then return self:SetTransitionColors(value,settings.StripeB) end
        if key=="StripeB" then return self:SetTransitionColors(settings.StripeA,value) end
        if key=="Zoom" and not CFG.Resize then return false,"Đã khóa kích thước" end
        if key=="MainColor" then return self:SetColors(value,settings.Accent) end
        if key=="Accent" then return self:SetColors(settings.MainColor,value) end
        local spec = ui.entries[key]
        local r = spec and spec.row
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
        local different=old~=value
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
        if different and r and r[5]~="key" then ui.callback(r,self:GetValue(key)) end
        return true
    end
    function khanhlyHUB:OnChanged(fn)
        assert(type(fn)=="function","OnChanged cần hàm nhận sự kiện")
        return changed.Event:Connect(fn)
    end
    function khanhlyHUB:Open()
        if not alive then return false end
        if hidden then hide(nil) end
        return true
    end
    function khanhlyHUB:Minimize()
        if not alive then return false end
        if not hidden then hide("mini") end
        return true
    end
    function khanhlyHUB:Toggle()
        if hidden then return self:Open() end
        return self:Minimize()
    end
    function khanhlyHUB:SelectTab(tab)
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
        if pageIndex~=idx then swap(idx) end
        return true
    end
    function khanhlyHUB:ResetOpenPosition()
        ui.saveDock(true)
        return true
    end
    function khanhlyHUB:Destroy()
        if alive then cleanup() gui:Destroy() end
    end
    do
        local api=make("BindableFunction",nil,{Name="API"})
        api.OnInvoke = function(method,...)
            if not alive or not gui.Parent then return false,"GUI đã đóng" end
            if type(method)~="string" or not methods[method] then return false,"Tên lệnh không hợp lệ" end
            local ok,result,reason=pcall(khanhlyHUB[method],khanhlyHUB,...)
            if not ok then return false,tostring(result) end
            return result,reason
        end
        gui:SetAttribute("Ready",true)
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
