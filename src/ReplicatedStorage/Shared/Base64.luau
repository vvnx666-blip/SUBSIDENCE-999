local Base64 = {}

local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local lookup = {}
for i = 1, #alphabet do
	lookup[string.byte(alphabet, i)] = i - 1
end

function Base64.decode(text: string): buffer
	local clean = string.gsub(text, "[^%w%+%/=]", "")
	local len = #clean
	local outLen = math.floor(len * 3 / 4)
	if string.sub(clean, -2) == "==" then
		outLen -= 2
	elseif string.sub(clean, -1) == "=" then
		outLen -= 1
	end
	local buf = buffer.create(outLen)
	local out = 0
	for i = 1, len, 4 do
		local a = lookup[string.byte(clean, i)] or 0
		local b = lookup[string.byte(clean, i + 1)] or 0
		local c = lookup[string.byte(clean, i + 2)] or 0
		local d = lookup[string.byte(clean, i + 3)] or 0
		local n = bit32.lshift(a, 18) + bit32.lshift(b, 12) + bit32.lshift(c, 6) + d
		if out < outLen then
			buffer.writeu8(buf, out, bit32.rshift(n, 16))
			out += 1
		end
		if out < outLen then
			buffer.writeu8(buf, out, bit32.band(bit32.rshift(n, 8), 255))
			out += 1
		end
		if out < outLen then
			buffer.writeu8(buf, out, bit32.band(n, 255))
			out += 1
		end
	end
	return buf
end

return Base64
