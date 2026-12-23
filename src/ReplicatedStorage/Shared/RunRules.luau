--!strict
local Rules = {}
export type Member = { id: number, name: string }
function Rules.ready(list: { Member }, states: { [number]: boolean }, minimum: number): boolean
	if #list < minimum or #list == 0 then
		return false
	end
	local seen: { [number]: boolean } = {}
	for _, m in list do
		if seen[m.id] or not states[m.id] then
			return false
		end
		seen[m.id] = true
	end
	return true
end
function Rules.ticket(data: any, record: any, userId: number, maximum: number): boolean
	if
		type(data) ~= "table"
		or type(record) ~= "table"
		or type(data.roster) ~= "table"
		or type(record.roster) ~= "table"
	then
		return false
	end
	if
		data.size ~= #record.roster
		or #data.roster ~= data.size
		or data.size > maximum
		or data.size < 1
	then
		return false
	end
	if
		data.seed ~= record.seed
		or data.language ~= record.language
		or data.difficulty ~= record.difficulty
	then
		return false
	end
	local found = false
	local seen: { [number]: boolean } = {}
	for i, m in record.roster do
		if data.roster[i] ~= m.id or seen[m.id] then
			return false
		end
		seen[m.id] = true
		if m.id == userId then
			found = true
		end
	end
	return found
end
function Rules.ending(total: number, living: number, secret: boolean): string
	if living <= 0 then
		return "Lost"
	end
	if secret then
		return "Secret"
	end
	return if total == living then "Deeper" else "Echo"
end
function Rules.grant(profile: any, purchaseId: string): boolean
	if profile.receipts[purchaseId] then
		return false
	end
	profile.receipts[purchaseId] = true
	profile.tokens += 1
	return true
end
function Rules.canRevive(
	running: boolean,
	locked: boolean,
	living: number,
	spent: number,
	cap: number
): boolean
	return running and not locked and living > 0 and spent < cap
end
return Rules
