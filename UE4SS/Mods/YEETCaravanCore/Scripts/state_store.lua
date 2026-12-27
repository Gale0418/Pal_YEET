local Json = require('json')
local Store = {}
local recovered_paths = {}

local function sanitize(value)
    value = tostring(value or 'unknown-world'):gsub('[^%w_-]', '_')
    return value:sub(1, 96)
end

function Store.path_for(world_id, prefix)
    return string.format('%s.%s.json', prefix or 'YEET.state', sanitize(world_id))
end

local function read_json(path)
    local file = io.open(path, 'rb')
    if not file then return nil, 'not found' end
    local text = file:read('*a'); file:close()
    local ok, value = pcall(Json.decode, text)
    if not ok or type(value) ~= 'table' then return nil, 'invalid state: ' .. tostring(value) end
    return value, path
end

function Store.load(world_id, prefix)
    if type(io) ~= 'table' or type(io.open) ~= 'function' then return nil, 'io unavailable' end
    local path = Store.path_for(world_id, prefix)
    local value, result = read_json(path)
    recovered_paths[path] = nil
    if value then return value, result end

    local backup_value, backup_result = read_json(path .. '.bak')
    if backup_value then
        recovered_paths[path] = true
        return backup_value, backup_result
    end
    return nil, string.format('primary=%s; backup=%s', tostring(result), tostring(backup_result))
end

function Store.save(world_id, value, prefix)
    if type(io) ~= 'table' or type(io.open) ~= 'function' then return false, 'io unavailable' end
    local path = Store.path_for(world_id, prefix)
    local temporary, backup = path .. '.tmp', path .. '.bak'
    local ok, text = pcall(Json.encode, value)
    if not ok then return false, 'encode failed: ' .. tostring(text) end
    local file, err = io.open(temporary, 'wb')
    if not file then return false, tostring(err) end
    -- Disk errors can surface at any stage, including a buffered close.
    local written, write_error = file:write(text, '\n')
    local flushed, flush_error
    if written then flushed, flush_error = file:flush() end
    local closed, close_error = file:close()
    if not written or not flushed or not closed then
        os.remove(temporary)
        return false, 'temporary write failed: ' .. tostring(write_error or flush_error or close_error)
    end

    local rollback
    local current = io.open(path, 'rb')
    if current then
        current:close()
        -- Recheck only after recovery. A broken primary must never replace
        -- the good backup, even if publishing the new file fails.
        if recovered_paths[path] and not read_json(path) and read_json(backup) then
            rollback = path .. '.recovering'
        else
            rollback = backup
            os.remove(backup)
        end
        local backed_up, backup_error = os.rename(path, rollback)
        if not backed_up then
            os.remove(temporary)
            return false, 'backup failed: ' .. tostring(backup_error)
        end
    end
    local renamed, rename_error = os.rename(temporary, path)
    if not renamed then
        if rollback then os.rename(rollback, path) end
        os.remove(temporary)
        return false, tostring(rename_error)
    end
    if rollback and rollback ~= backup then os.remove(rollback) end
    recovered_paths[path] = nil
    return true, path
end

return Store
