-- Offline Lua 5.1 only. Enumerate prototypes, not just closures a test happened
-- to create. Refuse ambiguous source ranges rather than reporting a false pass.
return function(addon, suites)
    local expected, visited, sources = {}, {}, {}
    local function key(path, first, last)
        return path..":"..first..","..last
    end
    for line in io.lines(addon.."/"..addon..".toc") do
        local file = line:match("^%s*([^#%s]+%.lua)%s*$")
        if file then
            local path = addon.."/"..file:gsub("\\","/")
            assert(path:match("^[%w_./%-]+$") and not path:find("..",1,true), "unsafe module path")
            assert(loadfile(path))
            sources["@"..path] = path
            local reader = assert(io.popen("luac5.1 -p -l "..path))
            local listing = reader:read("*a")
            reader:close()
            assert(listing:find("main <",1,true), "luac5.1 failed on "..path)
            for first,last in listing:gmatch("function <[^>]-:(%d+),(%d+)>") do
                local id = key(path,first,last)
                assert(not expected[id], "put these functions on separate lines: "..id)
                expected[id] = true
            end
        end
    end
    assert(next(expected), "empty coverage manifest")
    local function observe()
        local info = debug.getinfo(2,"S")
        local path = sources[info.source]
        if not path then return end
        visited[key(path,info.linedefined,info.lastlinedefined)] = true
    end
    -- Keep suites independent: game globals and their mocks must not leak.
    for _,suite in ipairs(suites) do
        local original = {}
        for k,v in pairs(_G) do original[k] = v end
        debug.sethook(observe,"c")
        dofile(suite)
        debug.sethook()
        for k in pairs(_G) do if original[k] == nil then _G[k] = nil end end
        for k,v in pairs(original) do _G[k] = v end
    end
    local missing,total = {},0
    for id in pairs(expected) do
        total = total+1
        if not visited[id] then missing[#missing+1] = id end
    end
    for _,path in pairs(sources) do
        assert(visited[key(path,0,0)],"module never loaded: "..path)
    end
    table.sort(missing)
    print(("%s: %d/%d production functions called"):format(addon,total-#missing,total))
    if #missing > 0 then error("Untested functions:\n"..table.concat(missing,"\n")) end
end
