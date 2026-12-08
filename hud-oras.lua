local tinymt_state_addr = 0x8c59e04
local mt_addr = 0x8c59e48
local mt_index_addr = 0x8c59e44
local party_addr = 0x8cfb26c
local party_pkmn_total_size = 484
local party_pkmn_stored_size = 0xE8
local block_size=0x38

local nature = {
    'Hardy',
    'Lonely',
    'Brave',
    'Adamant',
    'Naughty',
    'Bold',
    'Docile',
    'Relaxed',
    'Impish',
    'Lax',
    'Timid',
    'Hasty',
    'Serious',
    'Jolly',
    'Naive',
    'Modest',
    'Mild',
    'Quiet',
    'Bashful',
    'Rash',
    'Calm',
    'Gentle',
    'Sassy',
    'Careful',
    'Quirky'
}

local perm = {
    0, 1, 2, 3,
    0, 1, 3, 2,
    0, 2, 1, 3,
    0, 3, 1, 2,
    0, 2, 3, 1,
    0, 3, 2, 1,
    1, 0, 2, 3,
    1, 0, 3, 2,
    2, 0, 1, 3,
    3, 0, 1, 2,
    2, 0, 3, 1,
    3, 0, 2, 1,
    1, 2, 0, 3,
    1, 3, 0, 2,
    2, 1, 0, 3,
    3, 1, 0, 2,
    2, 3, 0, 1,
    3, 2, 0, 1,
    1, 2, 3, 0,
    1, 3, 2, 0,
    2, 1, 3, 0,
    3, 1, 2, 0,
    2, 3, 1, 0,
    3, 2, 1, 0
}

local signs= {
    [-1]='-',
    [0]='',
    [1]='+'
}

function mult32(a, b)
    local a1 = (a >> 16)
    local a0 = (a & 0xFFFF)
    local b1 = (b >> 16)
    local b0 = (b & 0xFFFF)

    local c0 = a0*b0
    local c1 = a1*b0 + a0*b1
    local c2 = a1*b1

    local aux = ((c1 & 0xFFFF) << 16) + c0
    local lo = aux & 0xffffffff
    local cy = (aux >> 32)
    local hi = (c1 >> 16) + c2 + cy

    return lo
end

function next_seed(seed)
    seed = (mult32(0x41c64e6d, seed) + 0x6073) & 0xffffffff
    return seed
end

function read8(arr, offset)
    return string.byte(string.sub(arr, offset+1, offset+1))
end

function read16(arr, offset)
    return read8(arr, offset+1)*256 + read8(arr, offset)
end

function read32(arr, offset)
    return read16(arr, offset+2)*65536 + read16(arr, offset)
end

function is_encrypted(arr)
    return read16(arr, 0xc8) ~= 0 or read16(arr, 0x58) ~= 0
end

function PrintHex(data)
    for i = 1, #data do
    char = string.sub(data, i, i)
    io.write(string.format("%02x", string.byte(char)) .. " ")
    end
end


function rng_string()
    local state = ''
    for i=0,3 do
        local val = memory.read_u32_le(tinymt_state_addr+4*i, "Game Memory")
        if i == 0 then
            val = (val & 0x7fffffff)
        end
        state = state .. string.format('%08x', val)
    end
    return state
end

function mt_index()
    return memory.read_u32_le(mt_index_addr, "Game Memory")
end

function get_party_pkmn_data(slot)
    local arr = core.read_virtual(party_addr+slot*party_pkmn_total_size, party_pkmn_stored_size)
    return arr
end

function xor_hash(arr, seed)
    local ans = string.sub(arr, 1, 8)
    for i=0,111 do
        seed = next_seed(seed)
        ans = ans .. string.char(read8(arr,8+2*i) ~ ((seed >> 16) & 0xff))
        ans = ans .. string.char(read8(arr,8+2*i+1) ~ ((seed >> 24) & 0xff))
    end
    return ans
end

function shuffle(arr, idx)
    local ans = string.sub(arr, 1, 8)
    for i=0,3 do
        local b = perm[4*idx + i + 1]
        ans = ans .. string.sub(arr, 8 + b*block_size + 1, 8 + (b+1)*block_size)
    end
    return ans
end

function decrypt(arr)
    if is_encrypted(arr) then
        local seed = read32(arr, 0)
        local perm_idx = ((seed >> 13) & 31) % 24
        local after_xor = xor_hash(arr, seed)
        local after_shuf = shuffle(after_xor, perm_idx)
        return after_shuf
    else
        return arr
    end
end

function log()
    if input.get()['Slash'] ~= nil then
        local file = io.open('pkmn.txt', 'w')
        file:write(string.format('%d\n', memory.read_u32_le(mt_index_addr, "Game Memory")))
        for i=0,623 do
            file:write(string.format('%08x\n', memory.read_u32_le(mt_addr+4*i, "Game Memory")))
        end
        file:close()
    end
end

function hud()
    log()
    local data = decrypt(get_party_pkmn_data(0))
    local nat = read8(data, 0x1c)
    local statmod = {0, 0, 0, 0, 0}
    local incstat = (nat // 5) + 1
    local decstat = (nat % 5) + 1
    statmod[incstat] = statmod[incstat] + 1
    statmod[decstat] = statmod[decstat] - 1
    local ivnum = read32(data, 0x74)
    local hpiv = ivnum & 31
    local atkiv = tostring((ivnum >> 5) & 31) .. signs[statmod[1]]
    local defiv = tostring((ivnum >> 10) & 31) .. signs[statmod[2]]
    local spdiv = tostring((ivnum >> 15) & 31) .. signs[statmod[3]]
    local spatkiv = tostring((ivnum >> 20) & 31) .. signs[statmod[4]]
    local spdefiv = tostring((ivnum >> 25) & 31) .. signs[statmod[5]]
    --gui.text(10, 50, string.format('Nature: %s\nHP: %d\nAtk: %s\nDef: %s\nSp. Atk: %s\nSp.Def: %s\nSpeed: %s\n',
    --                               nature[nat+1], hpiv, atkiv, defiv, spatkiv, spdefiv, spdiv))
    local rng = rng_string()
    gui.text(10, 50, string.format('RNG: %s', mt_index()))
end

for i=0,623 do
    memory.write_u32_le(mt_addr+4*i, 0, "Game Memory")
end

event.onframestart(log)
event.onframeend(hud)
