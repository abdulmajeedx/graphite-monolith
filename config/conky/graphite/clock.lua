--[[ Graphite Monolith — لوحة سطح المكتب، مرسومة بالكامل بـ cairo ]]
require 'cairo'
require 'cairo_xlib'

local W, H   = 300, 612
local PAD    = 26
local LEFT   = PAD
local RIGHT  = W - PAD

local BG   = { 0x16/255, 0x19/255, 0x1D/255 }
local LINE = { 0x2D/255, 0x30/255, 0x35/255 }
local TEXT = { 0xE8/255, 0xE8/255, 0xE6/255 }
local DIM  = { 0x8B/255, 0x90/255, 0x98/255 }
local ACC  = { 0xE0/255, 0xA0/255, 0x3A/255 }
local WARN = 85   -- العنبر في المقاييس تنبيه لا زينة: يظهر من هذه النسبة فصاعداً

local F_NUM   = 'Noto Sans Light'
local F_UI    = 'Noto Sans'

local function col(cr, c, a) cairo_set_source_rgba(cr, c[1], c[2], c[3], a or 1) end

local function face(cr, family, bold, size)
    cairo_select_font_face(cr, family, CAIRO_FONT_SLANT_NORMAL,
        bold and CAIRO_FONT_WEIGHT_BOLD or CAIRO_FONT_WEIGHT_NORMAL)
    cairo_set_font_size(cr, size)
end

local function adv(cr, s)
    local e = cairo_text_extents_t:create()
    tolua.takeownership(e)
    cairo_text_extents(cr, s, e)
    local w = e.x_advance
    e = nil
    return w
end

-- نص عادي: 0 = يسار، 1 = يمين، 2 = وسط
local function text(cr, s, x, y, align)
    local w = adv(cr, s)
    if align == 1 then x = x - w elseif align == 2 then x = x - w/2 end
    cairo_move_to(cr, x, y)
    cairo_show_text(cr, s)
    cairo_new_path(cr)
end

-- سهم مرسوم: Noto Sans لا يحوي ↑ ↓، وcairo لا يستبدل الخط تلقائياً
local function arrow(cr, x, y, up)
    local top, bot = y - 8, y - 0.5
    local tip, back = up and top or bot, up and top + 3 or bot - 3
    cairo_set_line_width(cr, 1.1)
    cairo_move_to(cr, x, top); cairo_line_to(cr, x, bot)
    cairo_move_to(cr, x - 2.6, back); cairo_line_to(cr, x, tip); cairo_line_to(cr, x + 2.6, back)
    cairo_stroke(cr)
end

-- نص بتباعد حروف مقصود (لا يوفّره Xft داخل conky) — يمرّ على محارف UTF-8 لا البايتات
local function chars(s)
    local t = {}
    for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do t[#t+1] = ch end
    return t
end

local function tracked(cr, s, x, y, track, align)
    local t = chars(s)
    local total = -track
    for i = 1, #t do total = total + adv(cr, t[i]) + track end
    if align == 1 then x = x - total elseif align == 2 then x = x - total/2 end
    for i = 1, #t do
        cairo_move_to(cr, x, y)
        cairo_show_text(cr, t[i])
        cairo_new_path(cr)
        x = x + adv(cr, t[i]) + track
    end
end

local function rrect(cr, x, y, w, h, r)
    cairo_new_sub_path(cr)
    cairo_arc(cr, x+w-r, y+r,   r, -math.pi/2, 0)
    cairo_arc(cr, x+w-r, y+h-r, r, 0,  math.pi/2)
    cairo_arc(cr, x+r,   y+h-r, r,  math.pi/2, math.pi)
    cairo_arc(cr, x+r,   y+r,   r,  math.pi, 3*math.pi/2)
    cairo_close_path(cr)
end

-- مقياس مقسّم إلى 28 خانة
local function meter(cr, x, y, w, pct)
    local n, gap = 28, 3
    local sw = (w - (n-1)*gap) / n
    local on = math.floor(pct/100 * n + 0.5)
    for i = 0, n-1 do
        if i >= on then col(cr, LINE, 1)
        elseif pct >= WARN then col(cr, ACC, 1)
        else col(cr, DIM, 0.9) end
        cairo_rectangle(cr, x + i*(sw+gap), y, sw, 3)
        cairo_fill(cr)
    end
end

-- خط القمة: ظل الكتلة في الخلفية. الجزء العنبري = ما مضى من اليوم.
local RIDGE = { {26,170}, {88,170}, {119,101}, {127,95}, {141,62}, {174,40},
                {191,104}, {194,110}, {211,170}, {274,170} }

local function ridge(cr, frac)
    local seg, total = {}, 0
    for i = 2, #RIDGE do
        local dx, dy = RIDGE[i][1]-RIDGE[i-1][1], RIDGE[i][2]-RIDGE[i-1][2]
        seg[i] = math.sqrt(dx*dx + dy*dy); total = total + seg[i]
    end
    cairo_set_line_join(cr, CAIRO_LINE_JOIN_ROUND)
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND)

    cairo_move_to(cr, RIDGE[1][1], RIDGE[1][2])
    for i = 2, #RIDGE do cairo_line_to(cr, RIDGE[i][1], RIDGE[i][2]) end
    col(cr, DIM, 0.45); cairo_set_line_width(cr, 1.2); cairo_stroke(cr)

    local left = total * frac
    local x, y = RIDGE[1][1], RIDGE[1][2]
    cairo_move_to(cr, x, y)
    for i = 2, #RIDGE do
        local k = math.min(1, left / seg[i])
        x = RIDGE[i-1][1] + (RIDGE[i][1]-RIDGE[i-1][1])*k
        y = RIDGE[i-1][2] + (RIDGE[i][2]-RIDGE[i-1][2])*k
        cairo_line_to(cr, x, y)
        left = left - seg[i]
        if left <= 0 then break end
    end
    col(cr, ACC, 1); cairo_set_line_width(cr, 2); cairo_stroke(cr)
    cairo_arc(cr, x, y, 3.5, 0, 2*math.pi); cairo_fill(cr)
end

local function q(v) return conky_parse(v) end

-- الحساسات تُعرف بأسمائها لا بأرقامها، لأن ترقيم hwmon قد يتغيّر بين الإقلاعات
local function slurp(p)
    local f = io.open(p); if not f then return nil end
    local s = f:read('*l'); f:close(); return s
end

local function sensor(...)
    for _, want in ipairs({...}) do
        for i = 0, 15 do
            local d = '/sys/class/hwmon/hwmon' .. i
            if slurp(d .. '/name') == want then
                for n = 1, 8 do
                    local p = d .. '/temp' .. n .. '_input'
                    if slurp(p) then return p end
                end
            end
        end
    end
end

local CPU_T = sensor('coretemp', 'k10temp', 'zenpower')
local GPU_T = sensor('radeon', 'amdgpu', 'nouveau')

local function temp(p)
    local v = p and tonumber(slurp(p) or '')
    return v and string.format('%d°', math.floor(v/1000 + 0.5)) or '--'
end

-- الواجهة صاحبة المسار الافتراضي الأقل كلفة: سلكية كانت أو لاسلكية
local function iface()
    local f = io.open('/proc/net/route'); if not f then return nil end
    local best, metric
    for l in f:lines() do
        local i, dst, m = l:match('^(%S+)%s+(%x+)%s+%x+%s+%x+%s+%d+%s+%d+%s+(%d+)')
        if i and dst == '00000000' and (not metric or tonumber(m) < metric) then
            best, metric = i, tonumber(m)
        end
    end
    f:close(); return best
end

function conky_clock()
    if conky_window == nil then return end
    local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable,
                                         conky_window.visual, conky_window.width, conky_window.height)
    local cr = cairo_create(cs)
    cairo_set_antialias(cr, CAIRO_ANTIALIAS_BEST)

    ---------------------------------------------------------------- البطاقة
    rrect(cr, 6, 6, W-12, H-12, 22)
    col(cr, BG, 0.45); cairo_fill(cr)

    ------------------------------------------------------------------ الساعة
    local h = tonumber(os.date('%H'))
    local m = tonumber(os.date('%M'))
    ridge(cr, (h*60 + m) / 1440)

    face(cr, F_NUM, false, 52)
    col(cr, TEXT, 1)
    text(cr, os.date('%H:%M'), W/2, 236, 2)

    face(cr, F_UI, false, 9.5)
    col(cr, DIM, 1)
    tracked(cr, os.date('%A · %d %B'):upper(), W/2, 260, 2.2, 2)

    ------------------------------------------------------------------ الموارد
    col(cr, LINE, 1); cairo_set_line_width(cr, 1)
    cairo_move_to(cr, LEFT, 286.5); cairo_line_to(cr, RIGHT, 286.5); cairo_stroke(cr)

    local rows = {
        { 'PROCESSOR', q('${cpu cpu0}') .. '%',                       tonumber(q('${cpu cpu0}')) },
        { 'MEMORY',    q('${mem}') .. ' / ' .. q('${memmax}'),        tonumber(q('${memperc}')) },
        { 'ROOT',      q('${fs_used /}') .. ' / ' .. q('${fs_size /}'),         tonumber(q('${fs_used_perc /}')) },
        { 'HOME',      q('${fs_used /home}') .. ' / ' .. q('${fs_size /home}'), tonumber(q('${fs_used_perc /home}')) },
    }
    local y = 318
    for _, r in ipairs(rows) do
        face(cr, F_UI, false, 9); col(cr, DIM, 1)
        tracked(cr, r[1], LEFT, y, 1.6, 0)
        face(cr, F_UI, false, 10.5); col(cr, TEXT, 1)
        text(cr, r[2], RIGHT, y, 1)
        meter(cr, LEFT, y + 9, RIGHT - LEFT, r[3] or 0)
        y = y + 42
    end

    ------------------------------------------------------------------- الحالة
    y = y - 42 + 34
    col(cr, LINE, 1); cairo_set_line_width(cr, 1)
    cairo_move_to(cr, LEFT, y + 0.5); cairo_line_to(cr, RIGHT, y + 0.5); cairo_stroke(cr)

    local net = iface()
    local stat = {
        { 'NETWORK', net and q('${upspeed ' .. net .. '}') or 'OFFLINE', net and q('${downspeed ' .. net .. '}') },
        { 'THERMAL', temp(CPU_T) .. '  CPU     ' .. temp(GPU_T) .. '  GPU' },
        { 'UPTIME',  q('${uptime_short}') },
        { 'UPDATES', q('${texeci 1800 checkupdates 2>/dev/null | wc -l}') },
    }
    y = y + 30
    for _, r in ipairs(stat) do
        face(cr, F_UI, false, 9); col(cr, DIM, 1)
        tracked(cr, r[1], LEFT, y, 1.6, 0)
        face(cr, F_UI, false, 10); col(cr, TEXT, 1)
        if r[3] then
            arrow(cr, RIGHT - 3, y, true); text(cr, r[2], RIGHT - 11, y, 1)
            local x = RIGHT - 11 - adv(cr, r[2]) - 14
            arrow(cr, x, y, false); text(cr, r[3], x - 8, y, 1)
        else text(cr, r[2], RIGHT, y, 1) end
        y = y + 25
    end

    cairo_destroy(cr)
    cairo_surface_destroy(cs)
end
