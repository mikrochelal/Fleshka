--!strict
-- Pure room-graph routing used when the engine navmesh cannot traverse the station.

export type Edge = {
	id: string,
	roomA: string,
	roomB: string,
}

export type Step = {
	edgeId: string,
	fromRoom: string,
	toRoom: string,
}

local RoomGraph = {}

-- Returns a deterministic route with the fewest room transitions, or nil if disconnected.
function RoomGraph.shortestRoute(startRoom: string, targetRoom: string, edges: { Edge }): { Step }?
	if startRoom == targetRoom then
		return {}
	end

	local adjacency: { [string]: { Step } } = {}
	for _, edge in edges do
		local fromA = adjacency[edge.roomA]
		if not fromA then
			fromA = {}
			adjacency[edge.roomA] = fromA
		end
		table.insert(fromA, { edgeId = edge.id, fromRoom = edge.roomA, toRoom = edge.roomB })

		local fromB = adjacency[edge.roomB]
		if not fromB then
			fromB = {}
			adjacency[edge.roomB] = fromB
		end
		table.insert(fromB, { edgeId = edge.id, fromRoom = edge.roomB, toRoom = edge.roomA })
	end

	for _, steps in adjacency do
		table.sort(steps, function(a, b)
			if a.toRoom == b.toRoom then
				return a.edgeId < b.edgeId
			end
			return a.toRoom < b.toRoom
		end)
	end

	local queue = { startRoom }
	local queueHead = 1
	local visited: { [string]: boolean } = { [startRoom] = true }
	local previous: { [string]: Step } = {}

	while queueHead <= #queue do
		local room = queue[queueHead]
		queueHead += 1

		local neighbors = adjacency[room]
		if neighbors then
			for _, step in neighbors do
				if not visited[step.toRoom] then
					visited[step.toRoom] = true
					previous[step.toRoom] = step
					if step.toRoom == targetRoom then
						local reversed: { Step } = {}
						local current = targetRoom
						while current ~= startRoom do
							local previousStep = previous[current]
							table.insert(reversed, previousStep)
							current = previousStep.fromRoom
						end

						local route: { Step } = {}
						for index = #reversed, 1, -1 do
							table.insert(route, reversed[index])
						end
						return route
					end
					table.insert(queue, step.toRoom)
				end
			end
		end
	end

	return nil
end

return table.freeze(RoomGraph)
