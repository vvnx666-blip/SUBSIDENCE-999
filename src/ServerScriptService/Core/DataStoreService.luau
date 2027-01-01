-- Checkpoint saves are designed, not enabled. Today's demo is session-only.
local DataStoreService = {}

function DataStoreService.enabled(): boolean
	return false
end

function DataStoreService.load(_player: Player)
	return nil
end

function DataStoreService.save(_player: Player, _payload: any): boolean
	return false
end

return DataStoreService
