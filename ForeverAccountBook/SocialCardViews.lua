-- Reusable card surface for the 526 x 335 game area. Controls are built only
-- when a player first opens a board size or quiz.
local _,ns=...
local C=ns.SocialCards
local ink={.94,.97,1}
local soft={.69,.79,.86}
local mint={.47,.95,.81}
local amber={1,.82,.49}
local coral={1,.65,.55}
local function place(o,p,x,y,w,h)
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);o:SetSize(w,h)
    return o
end
local function fill(p,x,y,w,h,r,g,b,layer)
    local o=place(p:CreateTexture(nil,layer or "BACKGROUND"),p,x,y,w,h)
    o:SetColorTexture(r,g,b)
    return o
end
local function txt(p,x,y,w,h,size,color,align,wrap)
    local s=place(p:CreateFontString(nil,"OVERLAY","GameFontNormal"),p,x,y,w,h)
    local big=ns.Journey and ns.Journey.setting and ns.Journey.setting("large",false)
    s:SetFont(STANDARD_TEXT_FONT,size+(big and 1 or 0),"")
    s:SetTextColor(unpack(color))
    s:SetJustifyH(align or "LEFT");s:SetJustifyV("MIDDLE")
    s:SetWordWrap(wrap or false)
    return s
end
local function hideTip(b)
    if GameTooltip and b.hovering then GameTooltip:Hide() end
    b.hovering=nil
end
local function showTip(b)
    if GameTooltip and b.tip then
        GameTooltip:SetOwner(b,"ANCHOR_TOP")
        GameTooltip:SetText(b.tip,.94,.97,1,true)
        GameTooltip:Show();b.hovering=true
    end
end
local function press(b)
    local f=b.panel
    if not f.game or f.game.done or not b.ready or not f.action or not b:IsShown() then return end
    hideTip(b)
    f.action(b.index)
end
local function tile(p,f,i,x,y,w,h)
    local b=place(CreateFrame("Button",nil,p),p,x,y,w,h)
    b.panel=f;b.index=i
    b.bg=fill(b,0,0,w,h,.08,.17,.24)
    b.edge=fill(b,0,0,w,2,.22,.36,.46,"BORDER")
    b.glow=fill(b,0,0,w,h,1,1,1,"HIGHLIGHT")
    b.glow:SetColorTexture(.68,.92,1,.11)
    b:SetScript("OnEnter",showTip);b:SetScript("OnLeave",hideTip);b:SetScript("OnHide",hideTip)
    b:SetScript("OnClick",ns.Guard and ns.Guard("Raid social card",press) or press)
    return b
end
local function create(parent)
    local f=place(CreateFrame("Frame",nil,parent),parent,0,0,526,335)
    fill(f,0,0,526,335,.034,.078,.12)
    f.mark=place(f:CreateTexture(nil,"ARTWORK"),f,6,5,32,32)
    f.title=txt(f,48,0,318,21,14,ink)
    f.prompt=txt(f,48,21,472,19,12,soft)
    f.score=txt(f,366,0,152,21,12,mint,"RIGHT")
    fill(f,2,42,522,3,.13,.21,.29)
    f.progress=fill(f,2,42,1,3,.40,.85,.75,"BORDER")
    f.panes={}
    return f
end
local function pane(f,key)
    local p=place(CreateFrame("Frame",nil,f),f,0,49,526,286)
    f.panes[key]=p
    p.buttons={}
    return p
end
local function grid(f,n)
    local p=pane(f,n)
    local w=math.floor(526/n)-4
    local h=math.floor(285/n)-4
    for i=1,n*n do
        local x=2+((i-1)%n)*(w+4)
        local y=math.floor((i-1)/n)*(h+4)
        local b=tile(p,f,i,x,y,w,h)
        local head=n==3 and 27 or 17
        b.badge=txt(b,1,3,w-2,head-3,n==3 and 13 or 11,soft,"CENTER")
        b.caption=txt(b,3,head,w-6,h-head-1,n==3 and 15 or 12,ink,"CENTER",true)
        p.buttons[i]=b
    end
    return p
end
-- Tiny original slot silhouettes. The outline is available even on a client
-- that has never cached the underlying item. A row has at most three spans.
local shapes={
    Head={".....##.....","...######...","..########..",".##########.",".##########.",
        ".##..##..##.",".#...##...#.",".##..##..##.",".##..##..##.",".##......##.","..#......#.."},
    Shoulder={"............","............","..##....##..",".####..####.","############","#####..#####",
        "####....####",".##......##.","..#......#.."},
    Chest={".###....###.","#####..#####","############","############","##.######.##",
        "...######...","...######...","...######...","...######...","...######...","...######..."},
    Hands={"............","...##..##...","..###..###..",".####..####.",".####..####.","#####..#####",
        "#####..#####",".####..####.","..###..###..","..###..###..",".####..####."},
    Waist={"............","............","............","....####....","############","####....####",
        "####.#######","############","....####...."},
    Legs={"..########..","..########..","..########..","..########..","..###..###..","..###..###..",
        "..###..###..","..###..###..","..###..###..",".####..####.",".####..####."},
    Feet={"............",".####..####.",".####..####.","..###..###..","..###..###..","..###..###..",
        "..###..###..",".####..####.","#####..#####","#####..#####","###.#..#.###"},
    Wrist={"............","............",".####..####.",".####..####.","..###..###..","..###..###..",
        "..###..###..","..###..###..",".####..####.",".####..####."},
    Neck={"..#......#..",".#........#.",".#........#.",".#........#.","..#......#..","...#....#...",
        "....####....",".....##.....","....####....","....####....",".....##....."},
    Finger={"....####....","...######...","....####....","...######...","..##....##..",".##......##.",
        ".##......##.",".##......##.",".##......##.","..##....##..","...######..."},
    Trinket={".....##.....","....####....",".....##.....","....####....","...######...","..###..###..",
        "..##....##..","..###..###..","...######...","....####....",".....##....."},
    Back={"....####....","...######...","...######...","..########..","..########..","..########..",
        "..########..",".##########.",".##########.",".##########.","####.##.####","###......###"},
    Shield={".....##.....","..########..",".##########.",".##########.",".##########.",".##########.",
        "..########..","..########..","...######...","....####....",".....##....."}
}
local function silhouette(p,key)
    if p.shape==key then return end
    p.shape=key
    local count=0
    if key then
        if not p.strips then
            p.strips={}
            for i=1,36 do p.strips[i]=p:CreateTexture(nil,"ARTWORK") end
        end
        for j,row in ipairs(shapes[key]) do
            for start,span in row:gmatch("()(#+)") do
                count=count+1
                local bar=p.strips[count]
                bar:ClearAllPoints()
                place(bar,p,18+(start-1)*6,16+(j-1)*6,6*#span,6)
                bar:SetColorTexture(.07,.13,.21)
                bar:Show()
            end
        end
    end
    for i=count+1,#(p.strips or {}) do p.strips[i]:Hide() end
end
local function quiz(f)
    local p=pane(f,"quiz")
    fill(p,2,0,522,105,.065,.14,.206)
    p.border=fill(p,16,14,76,76,.86,.71,.43,"BORDER")
    p.icon=place(p:CreateTexture(nil,"ARTWORK"),p,18,16,72,72)
    p.clue=txt(p,107,4,401,68,16,ink,"CENTER",true)
    p.hint=txt(p,100,73,420,29,12,soft,"CENTER",true)
    for i=1,4 do
        local x,y=2+263*((i-1)%2),110+72*math.floor((i-1)/2)
        local b=tile(p,f,i,x,y,259,68)
        b.letter=txt(b,3,4,32,60,18,amber,"CENTER")
        b.caption=txt(b,39,3,212,62,14,ink,"LEFT",true)
        p.buttons[i]=b
    end
    p.note=txt(p,6,254,514,29,12,mint,"CENTER")
    return p
end
local function highlight(b,text,badge,color,bg,r,g,blue)
    b.bg:SetColorTexture(unpack(bg))
    b.edge:SetColorTexture(r,g,blue)
    b.caption:SetText(text)
    local tag=b.letter or b.badge
    tag:SetText(badge);tag:SetTextColor(unpack(color))
    b.glow:SetShown(b.ready and true or false)
    b.tip=text
end
local neutral={.068,.15,.212}
local positive={.07,.265,.25}
local special={.26,.188,.104}
local covered={.065,.10,.164}
local wrong={.279,.115,.108}
local function card(f,t,me,style)
    local n=t.size
    local p=f.panes[n] or grid(f,n)
    local board=t.cards[me] or t.preview
    local title=t.kind=="hunt" and "Scavenger hunt" or C.modes[t.mode].." bingo"
    f.title:SetText(title.."   /   "..style.name)
    f.prompt:SetText(C.prompt(t))
    f.score:SetText(t.cards[me] and C.status(t,me) or "Watching first card")
    f.progress:SetWidth(math.max(1,522*board.count/(n*n-1)))
    f.progress:SetShown(board.count>0)
    for i,b in ipairs(p.buttons) do
        local free=i==(n*n+1)/2
        local hidden=board.hidden[i]
        local col=(i-1)%n
        local row=math.floor((i-1)/n)
        local label=string.char(65+col)..(row+1)
        local target=t.mode==3 and (row==0 or row==n-1) and (col==0 or col==n-1)
            or t.mode==4 and (row==math.floor(n/2) or col==math.floor(n/2))
        b.ready=not t.done and t.cards[me] and not hidden and not board.marks[i]
        if free then
            highlight(b,"Free space","FREE",amber,special,unpack(amber))
        elseif hidden then
            highlight(b,"Mystery",label.."   ?",soft,covered,.12,.21,.29)
        elseif board.marks[i] then
            highlight(b,board.cells[i],label.."  DONE",mint,positive,unpack(mint))
        elseif target then
            highlight(b,board.cells[i],label.."  GOAL",amber,special,unpack(amber))
        else
            highlight(b,board.cells[i],label,soft,neutral,style.r*.48,style.g*.48,style.b*.48)
        end
    end
    return p
end
local function answers(f,t,me,style)
    local p=f.panes.quiz or quiz(f)
    local q=t.question
    local chosen=t.answers[me]
    local playing=t.members[me]
    f.title:SetText(q.category)
    f.prompt:SetText(t.done and "The answer is revealed." or C.prompt(t))
    f.score:SetText(C.status(t,me))
    f.progress:SetWidth(math.max(1,522*t.answered/#t.players))
    f.progress:SetShown(t.answered>0)
    local icon=q.iconId and ns.Gear and ns.Gear.icon(q.iconId) or 134400
    p.border:SetColorTexture(style.r,style.g,style.b)
    -- Every player must see the same item clue or host emblem in a quiz.
    p.icon:SetTexture(q.iconId and icon or style.icon)
    local key=not t.done and q.silhouette
    p.icon:SetShown(not key)
    silhouette(p,key)
    p.clue:SetText(q.prompt)
    local hint=q.hint
    if not key and icon~=134400 then hint=nil end
    if t.done then p.hint:SetText(q.explain)
    else p.hint:SetText(hint or (playing and "One answer each" or "Spectator")) end
    for i,b in ipairs(p.buttons) do
        local letter=string.char(64+i)
        b.ready=playing and not chosen and not t.done
        if t.done and i==q.correct then
            highlight(b,q.choices[i],letter,mint,positive,unpack(mint))
        elseif i==chosen and t.done then
            highlight(b,q.choices[i],letter,coral,wrong,unpack(coral))
        elseif i==chosen then
            highlight(b,q.choices[i],letter,amber,special,unpack(amber))
        else
            highlight(b,q.choices[i],letter,soft,neutral,style.r*.55,style.g*.55,style.b*.55)
        end
    end
    p.note:SetText(t.done and C.prompt(t) or chosen and "Answer "..string.char(64+chosen).." locked in. Waiting for the reveal."
        or playing and "Click an answer to lock it in." or "Waiting for the players.")
    return p
end
function C.cardStyle(t)
    local base=C.themes[t.theme]
    if not t.style and not t.color then return base end
    local style={icon=base.icon,name=t.style or base.name,r=base.r,g=base.g,b=base.b}
    local h=t.color
    if h and h:match("^%x%x%x%x%x%x$") then
        style.r=tonumber(h:sub(1,2),16)/255
        style.g=tonumber(h:sub(3,4),16)/255
        style.b=tonumber(h:sub(5,6),16)/255
        -- Brighten dark inks on the night background so the card stays readable.
        if .21*style.r+.72*style.g+.07*style.b<.58 then
            style.r=.58+.42*style.r;style.g=.58+.42*style.g;style.b=.58+.42*style.b
        end
    end
    return style
end
function C.render(parent,t,me,action)
    local f=parent.socialCardView or create(parent)
    parent.socialCardView=f
    f.game=t;f.action=action
    if not t then f:Hide();return f end
    local style=C.cardStyle(t)
    f.mark:SetTexture(style.icon)
    f.title:SetTextColor(style.r,style.g,style.b)
    f.progress:SetColorTexture(style.r,style.g,style.b)
    local active=(t.question and answers or card)(f,t,me,style)
    for _,p in pairs(f.panes) do p:SetShown(p==active) end
    f.current=active
    f:Show()
    return f
end
