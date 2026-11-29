local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 1234 -> "1.23K", 5600000 -> "5.6M"
function Format.Number(n: number): string
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local index = 1
	local value = n
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	local text
	if value < 10 then
		text = string.format("%.2f", math.floor(value * 100) / 100)
	elseif value < 100 then
		text = string.format("%.1f", math.floor(value * 10) / 10)
	else
		text = tostring(math.floor(value))
	end
	if string.find(text, ".", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text .. SUFFIXES[index]
end

return Format
