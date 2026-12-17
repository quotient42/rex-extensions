-- How many terminal columns text takes: Hangul, CJK, kana and emoji take
-- two, combining marks none, the rest one. Shared by rex-sidecar and
-- rex-crab-pond.

local M = {}

--- Code points that take two columns: East Asian wide and fullwidth
--- characters (Hangul, CJK, kana, fullwidth forms) and emoji.
local wide = {
	{ 0x1100, 0x115F }, { 0x231A, 0x231B }, { 0x2329, 0x232A }, { 0x23E9, 0x23EC },
	{ 0x23F0, 0x23F0 }, { 0x23F3, 0x23F3 }, { 0x25FD, 0x25FE }, { 0x2614, 0x2615 },
	{ 0x2648, 0x2653 }, { 0x267F, 0x267F }, { 0x2693, 0x2693 }, { 0x26A1, 0x26A1 },
	{ 0x26AA, 0x26AB }, { 0x26BD, 0x26BE }, { 0x26C4, 0x26C5 }, { 0x26CE, 0x26CE },
	{ 0x26D4, 0x26D4 }, { 0x26EA, 0x26EA }, { 0x26F2, 0x26F3 }, { 0x26F5, 0x26F5 },
	{ 0x26FA, 0x26FA }, { 0x26FD, 0x26FD }, { 0x2705, 0x2705 }, { 0x270A, 0x270B },
	{ 0x2728, 0x2728 }, { 0x274C, 0x274C }, { 0x274E, 0x274E }, { 0x2753, 0x2755 },
	{ 0x2757, 0x2757 }, { 0x2795, 0x2797 }, { 0x27B0, 0x27B0 }, { 0x27BF, 0x27BF },
	{ 0x2B1B, 0x2B1C }, { 0x2B50, 0x2B50 }, { 0x2B55, 0x2B55 }, { 0x2E80, 0x303E },
	{ 0x3041, 0x33FF }, { 0x3400, 0x4DBF }, { 0x4E00, 0x9FFF }, { 0xA000, 0xA4CF },
	{ 0xA960, 0xA97F }, { 0xAC00, 0xD7A3 }, { 0xF900, 0xFAFF }, { 0xFE10, 0xFE19 },
	{ 0xFE30, 0xFE6F }, { 0xFF00, 0xFF60 }, { 0xFFE0, 0xFFE6 }, { 0x1F004, 0x1F004 },
	{ 0x1F0CF, 0x1F0CF }, { 0x1F18E, 0x1F18E }, { 0x1F191, 0x1F19A }, { 0x1F200, 0x1F251 },
	{ 0x1F300, 0x1F64F }, { 0x1F680, 0x1F6FF }, { 0x1F7E0, 0x1F7EB }, { 0x1F90C, 0x1F9FF },
	{ 0x1FA70, 0x1FAFF }, { 0x20000, 0x3FFFD },
}

--- Code points that take no column: combining marks, Hangul medial and final
--- jamo (macOS keeps file names decomposed), zero-width spaces and joiners,
--- variation selectors and emoji skin tones.
local zero = {
	{ 0x0300, 0x036F }, { 0x0483, 0x0489 }, { 0x0591, 0x05BD }, { 0x0610, 0x061A },
	{ 0x064B, 0x065F }, { 0x1160, 0x11FF }, { 0x1AB0, 0x1AFF }, { 0x1DC0, 0x1DFF },
	{ 0x200B, 0x200F }, { 0x2028, 0x202E }, { 0x2060, 0x2064 }, { 0x20D0, 0x20FF },
	{ 0x302A, 0x302F }, { 0x3099, 0x309A }, { 0xD7B0, 0xD7FF }, { 0xFE00, 0xFE0F },
	{ 0xFE20, 0xFE2F }, { 0xFEFF, 0xFEFF }, { 0x1F3FB, 0x1F3FF }, { 0xE0000, 0xE01EF },
}

local function in_ranges(cp, ranges)
	local lo, hi = 1, #ranges
	while lo <= hi do
		local mid = math.floor((lo + hi) / 2)
		local r = ranges[mid]
		if cp < r[1] then
			hi = mid - 1
		elseif cp > r[2] then
			lo = mid + 1
		else
			return true
		end
	end
	return false
end

--- The code point of one UTF-8 character; a stray byte reads as U+FFFD.
local function codepoint(c)
	local b1, b2, b3, b4 = c:byte(1, 4)
	b2, b3, b4 = (b2 or 128) % 64, (b3 or 128) % 64, (b4 or 128) % 64
	if b1 < 0x80 then
		return b1
	elseif b1 >= 0xF0 then
		return (b1 % 8) * 0x40000 + b2 * 0x1000 + b3 * 0x40 + b4
	elseif b1 >= 0xE0 then
		return (b1 % 16) * 0x1000 + b2 * 0x40 + b3
	elseif b1 >= 0xC0 then
		return (b1 % 32) * 0x40 + b2
	end
	return 0xFFFD
end

--- The columns one UTF-8 character takes on screen: 2, 1 or 0.
function M.char_width(c)
	local cp = codepoint(c)
	if cp < 0x0300 then
		return 1
	elseif in_ranges(cp, zero) then
		return 0
	elseif in_ranges(cp, wide) then
		return 2
	end
	return 1
end

--- Display width of text without colour codes.
function M.width(s)
	-- Below U+0300 (lead byte \204) every character takes one column.
	if not s:find("[\204-\255]") then
		local _, n = s:gsub("[^\128-\191]", "")
		return n
	end
	local n = 0
	for c in s:gmatch("[%z\1-\127\192-\255][\128-\191]*") do
		n = n + M.char_width(c)
	end
	return n
end

return M
