local _, UI = ...
UI.media = "Interface\\AddOns\\SwicUI\\Media\\"
local media = UI.media

-- A single geometry grid keeps the drawer aligned with its window when a
-- theme is changed during a session. All dimensions below are design units.
local metrics = {
    sideWidth=52, sideHeight=218, crestHeight=70, sideLogo=32,
    sideDoneY=77, sideTotalY=106, sideCountH=26, sideRule=22, sideBottom=3,
    sidebarWidth=192, settingsWidth=448, settingsHeight=578, settingsHeader=74, navHeight=36,
    width=384, windowHeaderHeight=88, drawerHeight=42, footerHeight=38,
    progress=2, frame=1, shadow=3, padding=16, formMargin=14, indent=12,
    headerHeight=24, subheaderHeight=22, rowHeight=42, rule=1, viewport=400,
    track=15, gutter=12, rail=3, thumb=6, minThumb=24, scrollInset=4, pageInset=6,
    tabHeight=34, tabInset=15, searchHeight=44, editHeight=30, editInset=8,
    formHeight=66, rowText=46, rowIcon=12, rowIconSize=24, pictureBorder=1, imageCrop=.055, badgeOffset=8, actionWidth=22,
    editWidth=84, editButton=30, valueWidth=114, buttonHeight=34,
    logo=55, drawerLogo=31, drawerButton=40, closeButton=30, minimap=30,
    barInset=10, logoInset=14, titleInset=80, barTitleInset=50,
    slider=202, knob=10, trackHeight=3, knobHeight=17, zoomCaption=86,
    drawerCrop={0,1,24/88,66/88},
}
local sizes = {
    railCount=16, railTotal=14, title=18, barTitle=14, subtitle=13, count=15, gear=21, chevron=18, close=18,
    group=12, groupMark=13, name=14, detail=11, value=12, status=22, badgeRim=17, badgeDisk=15, badgeCheck=15, action=17,
    tab=13, input=13, caption=13, percent=14, hint=11, placeholder=12, edit=18,
    confirm=21, empty=14, amount=13, clear=17, corner=16, footer=12, takeoff=18,
}
local body, display, symbols = media.."Inter.ttf", media.."Spectral.ttf", media.."Symbols.ttf"
local classic = {
    gold={1,.82,.52}, mint={.49,.89,.77}, amber={1,.73,.41}, white={.94,.96,1},
    dim={.65,.73,.84}, edge={.18,.24,.33}, night={.046,.072,.125}, field={.105,.15,.226},
    rule={.13,.18,.26}, shadow={0,0,0,.48}, hover={.6,.76,1,.09},
    needle={.85,.60,.32}, facet={1,.95,.76}, shade={.02,.05,.11,.35},
    tint={.63,.71,.84}, trim={0,0,0,0},
}
local function rgb(hex,a)
    return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,a}
end
local function mix(a,b,t,alpha)
    return {a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t,alpha}
end
UI.tooltip = {title=classic.gold, text={.9,.93,1}, warning=classic.amber}
local single = {crest={.65,.785,0,70/88},window={0,1,0,1},drawer=metrics.drawerCrop,takeoff={0,.86,0,1}}
local atlas = {crest={.468,.603,.5,.5+70/176},window={0,1,0,.5},drawer={0,1,.5+24/176,.5+66/176},takeoff={0,.86,0,.5}}
local presets = {}
UI.themes = presets
-- Ornament codes also select mirrored inlays in Corners.tga. The host can
-- provide its own two landscapes for Default, including an uncluttered bar.
local function add(id,name,colors,ornament,serif,sky)
    colors.tick = rgb("70FF9C")
    colors.badge = rgb("072818")
    colors.rim = mix(colors.night,colors.tick,.52)
    local fonts = {body=body, symbol=symbols, title=serif and display or body}
    local def = {id=id, name=name, colors=colors, fonts=fonts, metrics=metrics,
        sizes=sizes, disabledAlpha=sky and .58 or .45, coords=sky and atlas or single, ornament=ornament, background=sky, drawerBackground=sky}
    presets[#presets+1] = def
    return def
end
add("default","Default",classic,"",false)
local function landscape(id,name,base,panel,accent,success,warning,ink,secondary,ornament,serif)
    local bg,fg,key,dim = rgb(base),rgb(ink),rgb(accent),rgb(secondary)
    local paper = id=="parchment"
    local c = {
        gold=key, mint=rgb(success), amber=rgb(warning), white=fg, dim=dim,
        night=bg, field=rgb(panel), edge=mix(bg,key,.38), rule=mix(bg,dim,.23),
        hover=mix(bg,key,.88,.105), shadow={0,0,0,.55},
        needle=mix(bg,key,.72), facet=mix(fg,key,.23), trim=mix(bg,key,.79),
        shade={bg[1],bg[2],bg[3],.28}, tint={1,1,1},
    }
    local def = add(id,name,c,ornament,serif,media.."Skies\\"..id)
    if paper then
        c.shadow = {.08,.04,.02,.38}
        c.facet = rgb("B16927")
    end
    -- Keep text aligned between themes; a larger cap height balances the serif.
    if serif then def.sizes = setmetatable({title=19,barTitle=15},{__index=sizes}) end
end
--                       canvas   fields   accent   success  warning  text     muted    trim
landscape("citadel","Citadel", "0F1B2A","1B3045","FFE1A7","85E4DF","FFB682","F1F6FF","B3C9E0","23",true)
landscape("ember","Emberforge","221416","3C2322","FFBE81","A5DFBC","FFD078","FFF0DE","DEBAAD","45",false)
landscape("parchment","Parchment","F8EFDB","EADCC0","713A19","12644F","942F1E","292219","675338","67",true)
landscape("WARRIOR","Warrior","211719","392629","FFB39D","A8DBC7","FFD38B","FFF1E6","DDBCB4","45",false)
landscape("PALADIN","Paladin","231826","3D293E","FFC6E2","A2E5DB","FFDA93","FFF5FB","DCC0D6","23",true)
landscape("HUNTER","Hunter","0E1E1A","1C352C","C4ED92","80E4C2","FFCA85","F2F8E7","B3CDB9","67",false)
landscape("ROGUE","Rogue","191A20","2D2C31","FFE77F","ABDF9D","FFB683","FFFAE7","CAC6BB","89",false)
landscape("PRIEST","Priest","191D2E","2C3246","F5ECCC","9CE5DC","FFC596","F9F9FF","C0C7E3","23",true)
landscape("SHAMAN","Shaman","0A192D","152E4D","90CEFF","73E8E0","FFCB83","F1F9FF","ACC9E7","45",false)
landscape("MAGE","Mage","131832","252D52","90E5FF","96EFCA","FFD29D","F0F6FF","BAC9EE","89",true)
landscape("WARLOCK","Warlock","1C142B","332542","D8B1FF","B5EB87","FFBB94","F7F1FF","CFBDE7","89",true)
landscape("DRUID","Druid","201B17","372B21","FFBE78","B9E395","FFDA8C","FFF5DD","D9C4AE","67",true)

landscape("alliance","Alliance","0E1B34","18315B","FFDC86","82E8CE","FFBE86","F4F6FF","B9D3EF","23",true)
landscape("horde","Horde","211315","402225","FFC694","ACE5AA","FFB492","FFF2E5","E3BAAC","45",false)

landscape("winter","Winter Veil","0B231F","173830","FFDB89","95F4C4","FF9D92","FFFAE8","B9DBCE","23",true)

-- Keep the original catalog and saved IDs stable. A variant uses the same
-- layout and palette as its partner but has independent artwork and type.
local faces = {
    default="cinzel",
    citadel="marcellussc",
    ember="grenze",
    parchment="imfellenglishsc",
    alliance="cormorantsc",
    horde="pirataone",
    DRUID="almendra",
    HUNTER="alegreyasc",
    MAGE="uncialantiqua",
    PALADIN="caudex",
    PRIEST="forum",
    ROGUE="medievalsharp",
    SHAMAN="metamorphous",
    WARLOCK="grenzegotisch",
    WARRIOR="yesevaone",
    winter="berkshireswash"
}
local illustratedFrame = {rim=20, cap=20}
UI.variants = {}
local byID = {}
for _,base in ipairs(presets) do
    local path = media.."Gallery\\"..base.id
    local title = media.."Faces\\"..faces[base.id]..".ttf"
    local variant = {
        id=base.id..":art", name=base.name, artistic=base.id, frame=illustratedFrame,
        fonts={body=body,symbol=symbols,title=title,group=display},
        sizes=setmetatable({title=19,barTitle=15,group=14},{__index=sizes}),
        colors=base.colors, metrics=metrics, disabledAlpha=.58, ornament="",
        coords=atlas, background=path, drawerBackground=path,
    }
    UI.variants[base.id] = variant
    byID[base.id],byID[variant.id] = base,variant
end

-- The instrument palette is resolved explicitly, outside the public catalog.
local instrumentColors = {
    gold=rgb("F3EFDE"), mint=rgb("9FE3B0"), amber=rgb("EBE7D7"), white=rgb("EDEADB"),
    dim=rgb("ACBCC5"), edge=rgb("232735"), night=rgb("080910"), field=rgb("191C27"),
    rule=rgb("080910"), shadow={0,0,0,.58}, hover={.86,.85,.76,.1},
    needle=rgb("BAB7AE"), facet=rgb("F1EFDF"), shade={0,0,0,.35},
    tint={1,1,1}, trim={0,0,0,0}, tick=rgb("80F5A6"),
    badge=rgb("092318"), rim=rgb("40805C"),
}
local instrumentSizes = setmetatable({title=21,barTitle=19,readout=16,small=12,name=13,subtitle=12,tab=12,
    input=12,caption=12,detail=11,value=14,placeholder=11,footer=11},{__index=sizes})
local large,small = media.."BoeingCDU-Large.ttf",media.."BoeingCDU-Small.ttf"
UI.instrumentTheme = {id="fms",name="Boeing CDU",colors=instrumentColors,
    fonts={body=media.."IBMPlexMono.ttf",title=large,readout=large,small=small,symbol=symbols},
    metrics=metrics,sizes=instrumentSizes,disabledAlpha=.7,coords=single,ornament="",
    housing={rim=76,cap=52,texture=media.."Faceplate"}}
byID.fms = UI.instrumentTheme

function UI.hasTheme(id)
    return byID[id] ~= nil
end

-- Existing addons may still read the original unthemed constants.
UI.colors = classic
UI.width,UI.rowHeight,UI.headerHeight,UI.subheaderHeight =
    metrics.width,metrics.rowHeight,metrics.headerHeight,metrics.subheaderHeight

function UI.resolveTheme(id,opts,out)
    local def = byID[id] or presets[1]
    out = out or {colors={}}
    -- Preserve each host's color references, including those in pooled rows.
    for role,color in pairs(def.colors) do
        local target = out.colors[role] or {}
        target[1],target[2],target[3],target[4] = unpack(color)
        out.colors[role] = target
    end
    out.artistic,out.housing = def.artistic,def.housing
    out.frame = def.frame or def.housing
    out.id,out.name,out.metrics = def.id,def.name,def.metrics
    if opts.sidebar then
        out.metrics = setmetatable({width=metrics.settingsWidth}, {__index=def.metrics})
    end
    out.fonts,out.sizes,out.ornament = def.fonts,def.sizes,def.ornament
    out.coords,out.disabledAlpha = def.coords,def.disabledAlpha
    out.background = def ~= UI.instrumentTheme and (def.background or opts.background) or nil
    out.drawerBackground = def ~= UI.instrumentTheme and (def.drawerBackground or opts.drawerBackground or out.background) or nil
    return out
end

-- Only explicit picks publish a theme. Restoring a window, changing
-- character or painting the companion settings window must never publish.
local bindings = {}
local function shareable(id)
    return byID[id] and id~="fms"
end

function UI.bindThemes(host,settings,db,class,changed)
    if type(SwicUIThemeDB)~="table" then SwicUIThemeDB={} end
    local saved = SwicUIThemeDB
    if type(saved.enabled)~="table" then saved.enabled={} end
    local key,L = host.options.id,settings.options.translate
    local sync = {follow=db.classTheme==true}
    bindings[key] = sync

    function sync:Row()
        return {key="themeSync",label=L("Use global theme"),on=saved.enabled[key]==true,
            detail="SwicUI",tip=L("Follow the last theme picked in any SwicUI add-on. Turn off to restore this add-on's own theme.")}
    end

    function sync:Apply(initial)
        local shared = saved.enabled[key]==true
        local source = shared and saved or db
        local id = shared and saved.id or db.theme
        self.follow = source.classTheme==true
        if self.follow and UI.variants[class] then
            id = type(id)=="string" and id:match(":art$") and UI.variants[class].id or class
        end
        if not byID[id] then id="default" end
        host:SetTheme(id,true)
        settings:SetTheme(id,true)
        if changed and not initial then changed() end
    end

    function sync:Toggle()
        local enable = saved.enabled[key]~=true
        if enable and not shareable(saved.id) then
            saved.id = shareable(host.theme.id) and host.theme.id or "default"
            saved.classTheme = self.follow
        end
        saved.enabled[key] = enable
        self:Apply()
    end

    function sync:Pick(id,follow)
        if not byID[id] then return end
        -- An instrument panel is private to the host that unlocked it.
        if not shareable(id) then saved.enabled[key]=false end
        if saved.enabled[key]~=true then db.theme,db.classTheme=id,follow end
        if shareable(id) then
            saved.id,saved.classTheme=id,follow==true
            for other,binding in pairs(bindings) do
                if other~=key and saved.enabled[other]==true then binding:Apply() end
            end
        end
        self:Apply()
    end

    if saved.enabled[key]==true then
        if shareable(saved.id) then sync:Apply(true)
        else saved.enabled[key]=false end
    end
    return sync
end
