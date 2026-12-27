package.path = 'UE4SS/Mods/YEETCaravanCore/Scripts/?.lua;' .. package.path

local Store = require('state_store')
local prefix = 'YEET.state-io-test'
local world = 'synthetic'
local path = Store.path_for(world, prefix)
local temporary, backup = path .. '.tmp', path .. '.bak'

local function clean()
    for _, file in ipairs({ path, temporary, backup, path .. '.recovering' }) do os.remove(file) end
end

local function snapshot(file)
    local handle = io.open(file, 'rb')
    if not handle then return nil end
    local data = assert(handle:read('*a'))
    assert(handle:close())
    return data
end

local function save(revision)
    return Store.save(world, { world_id = world, revision = revision }, prefix)
end

-- All three operations can report errors without raising a Lua exception.
-- Suppress only the one being tested, and close every real test handle.
for _, failed in ipairs({ 'write', 'flush', 'close' }) do
    clean()
    assert(save(1))
    assert(save(2))
    local previous, fallback = snapshot(path), snapshot(backup)
    local open = io.open
    io.open = function(file, mode)
        local handle, err = open(file, mode)
        if not handle or file ~= temporary or mode ~= 'wb' then return handle, err end
        local wrapper = {}
        for _, method in ipairs({ 'write', 'flush', 'close' }) do
            wrapper[method] = function(_, ...)
                if method == failed then
                    if method == 'close' then handle:close() end
                    return nil, 'synthetic ' .. method .. ' error'
                end
                return handle[method](handle, ...)
            end
        end
        return wrapper
    end
    local ok, reason = save(3)
    io.open = open
    assert(not ok, failed .. ' was reported as success')
    assert(tostring(reason):find(failed, 1, true), 'lost the failure reason')
    assert(snapshot(path) == previous, 'primary changed after ' .. failed)
    assert(snapshot(backup) == fallback, 'backup changed after ' .. failed)
    assert(not snapshot(temporary), 'temporary left behind after ' .. failed)
    assert(save(4))
    assert(Store.load(world, prefix).revision == 4)
end

-- When the primary is missing, the backup is the only prior recovery point.
clean()
assert(save(1))
assert(save(2))
assert(os.remove(path))
local fallback = snapshot(backup)
local recovered, location = Store.load(world, prefix)
assert(recovered.revision == 1 and location == backup)
assert(save(3))
assert(snapshot(backup) == fallback, 'saving after recovery removed the only backup')
assert(os.remove(path))
assert(Store.load(world, prefix).revision == 1)

-- A failed publication must never report success or consume a sole backup.
for _, has_primary in ipairs({ false, true }) do
    clean()
    assert(save(1))
    assert(save(2))
    if not has_primary then assert(os.remove(path)) end
    local old_primary, old_backup = snapshot(path), snapshot(backup)
    local rename = os.rename
    os.rename = function(from, to)
        if from == temporary and to == path then return nil, 'publication blocked' end
        return rename(from, to)
    end
    local ok, reason = save(3)
    os.rename = rename
    assert(not ok and tostring(reason):find('publication blocked', 1, true))
    assert(snapshot(path) == old_primary, 'rollback changed the previous primary')
    if not has_primary then assert(snapshot(backup) == old_backup, 'failed save consumed the sole backup') end
    assert(not snapshot(temporary), 'temporary left behind after publication failure')
end

-- A corrupt primary must not displace a backup that just recovered this world.
for _, blocked in ipairs({ false, true }) do
    clean()
    assert(save(1))
    assert(save(2))
    local valid = snapshot(backup)
    local invalid = assert(io.open(path, 'wb'))
    assert(invalid:write('{not-json'))
    assert(invalid:close())
    local restored, source = Store.load(world, prefix)
    assert(restored.revision == 1 and source == backup)
    if blocked then
        local rename = os.rename
        os.rename = function(from, to)
            if from == temporary and to == path then return nil, 'publication blocked' end
            return rename(from, to)
        end
        local ok = save(3)
        os.rename = rename
        assert(not ok and snapshot(path) == '{not-json', 'unable to restore bad primary on failure')
        assert(snapshot(backup) == valid, 'failed recovery consumed the last readable backup')
    end
    assert(save(3))
    assert(snapshot(backup) == valid, 'corrupt primary replaced the last readable backup')
    assert(not snapshot(path .. '.recovering'))
    assert(Store.load(world, prefix).revision == 3)
    assert(save(4))
    assert(os.remove(path))
    assert(Store.load(world, prefix).revision == 3, 'normal backup rotation did not resume')
end

clean()
print('state_store_io_spec.lua: all tests passed')
