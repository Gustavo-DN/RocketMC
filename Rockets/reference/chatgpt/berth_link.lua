-- Lua 5.1 reference module for two cooperating Minecraft computers.
-- Uses CC:Tweaked built-ins. Call its functions from the existing game loop.
--
-- Integration assumptions
-- * Both computers use the same server UTC clock, os.epoch("utc").
-- * own_id/peer_id are configured CC computer IDs. Channels/IDs identify peers
--   but do not authenticate them against another player who can transmit.
-- * boot is a positive integer durably incremented BEFORE each program start.
--   Keep that counter with this computer when a dock operation resets it.
-- * The game adapter supplies a fresh berth observation and shared simulation
--   tick. UTC milliseconds describe message age. Simulation ticks describe a
--   declared hold, and may stop advancing while the server is paused.
-- * joined is an independently observed game state. Record a reboot separately.
--   trip_id lets an external game logger correlate observations.
-- * Hold revisions increase whenever the declaration changes. Each packet
--   contains the complete current declaration, including active=false.
-- * A new receiver starts with an empty cache. To retain duplicate suppression
--   across its restart, durably save L.watermark(link) after each accepted
--   packet, before consuming the status. Restore it as peer_watermark in new.
--
-- Example integration in the existing game event loop
--   local L = dofile("berth_link.lua")
--   local link = L.new(modem, own_id, peer_id, dimension, persisted_boot)
--   L.send(link, observed_status)             -- call on each available tick
--   L.receive(link, channel, message)         -- on modem_message
--   local status, age_ms, reason = L.status(link)
-- observed_status has the following complete shape
--   {sampled_ms=os.epoch("utc"), tick=shared_tick, berth="available",
--    joined=false, trip_id="trip-17",
--    hold={revision=1, active=true, until_tick=declared_hold_end_tick}}
-- Read shared_tick from the game adapter. It is not os.clock().
-- Set declared_hold_end_tick when declaring a hold, and retain it until the
-- revision changes. L.hold_valid(link, shared_tick) checks the latest status.

local C = {
    VERSION = 1,
    CHANNEL = 41827,
    SEND_PERIOD_MS = 50,
    MAX_AGE_MS = 350,
    MAX_TEXT_LENGTH = 96,
    MAX_COUNTER = 9007199254740991
}

local L = {C = C}

local function integer(value, minimum)
    return type(value) == "number" and value == value
        and value >= minimum and value <= C.MAX_COUNTER
        and value == math.floor(value)
end

local function short_text(value)
    return type(value) == "string" and #value <= C.MAX_TEXT_LENGTH
end

local function valid_status(value)
    if type(value) ~= "table" then return false end
    local hold = value.hold
    return integer(value.sampled_ms, 0) and integer(value.tick, 0)
        and (value.berth == "available" or value.berth == "occupied"
            or value.berth == "unavailable")
        and type(value.joined) == "boolean" and short_text(value.trip_id)
        and type(hold) == "table" and integer(hold.revision, 0)
        and type(hold.active) == "boolean" and integer(hold.until_tick, 0)
end

local function copy_status(value)
    return {
        sampled_ms = value.sampled_ms,
        tick = value.tick,
        berth = value.berth,
        joined = value.joined,
        trip_id = value.trip_id,
        hold = {
            revision = value.hold.revision,
            active = value.hold.active,
            until_tick = value.hold.until_tick
        }
    }
end

local function now_or(value)
    if value == nil then return os.epoch("utc") end
    return value
end

local function age_reason(sampled_ms, now_ms)
    if not integer(now_ms, 0) then return "invalid_clock" end
    if sampled_ms > now_ms then return "future_timestamp" end
    if now_ms - sampled_ms > C.MAX_AGE_MS then return "stale" end
    return nil
end

function L.new(modem, own_id, peer_id, dimension, boot, peer_watermark)
    assert(integer(own_id, 0) and integer(peer_id, 0) and own_id ~= peer_id,
        "configure distinct computer IDs")
    assert(short_text(dimension) and #dimension > 0, "configure dimension")
    assert(integer(boot, 1), "supply a durably incremented boot counter")
    peer_watermark = peer_watermark or {boot = 0, seq = 0}
    assert(type(peer_watermark) == "table" and integer(peer_watermark.boot, 0)
        and integer(peer_watermark.seq, 0)
        and (peer_watermark.boot > 0 or peer_watermark.seq == 0),
        "invalid peer watermark")
    modem.open(C.CHANNEL)
    return {
        modem = modem, own_id = own_id, peer_id = peer_id,
        dimension = dimension, boot = boot, seq = 0,
        last_send_ms = nil, peer_boot = peer_watermark.boot,
        peer_seq = peer_watermark.seq,
        last = nil
    }
end

-- Return true on transmission, or false plus a reason. Repeated calls during
-- a tick cannot create a catch-up burst after a pause. Sequence space never wraps.
function L.send(link, observation, now_ms)
    now_ms = now_or(now_ms)
    if not valid_status(observation) then return false, "invalid_status" end
    local reason = age_reason(observation.sampled_ms, now_ms)
    if reason then return false, reason end
    if link.last_send_ms and now_ms < link.last_send_ms then
        return false, "clock_reversed"
    end
    if link.last_send_ms and now_ms - link.last_send_ms < C.SEND_PERIOD_MS then
        return false, "rate_limited"
    end
    if link.seq >= C.MAX_COUNTER then return false, "sequence_exhausted" end
    local message = copy_status(observation)
    message.version = C.VERSION
    message.kind = "cargo_berth_status"
    message.sender = link.own_id
    message.recipient = link.peer_id
    message.dimension = link.dimension
    message.boot = link.boot
    message.seq = link.seq + 1
    message.sent_ms = now_ms
    link.modem.transmit(C.CHANNEL, C.CHANNEL, message)
    link.seq = message.seq
    link.last_send_ms = now_ms
    return true
end

-- modem_message supplies channel as its third result and message as its fifth.
-- Neither distance nor reply channel is needed. A delayed old boot cannot
-- replace a new boot even when its sequence number happens to be larger.
function L.receive(link, channel, message, now_ms)
    if channel ~= C.CHANNEL or type(message) ~= "table" then
        return false, "unrelated"
    end
    if message.version ~= C.VERSION or message.kind ~= "cargo_berth_status"
        or message.sender ~= link.peer_id or message.recipient ~= link.own_id
        or message.dimension ~= link.dimension then
        return false, "wrong_peer_or_schema"
    end
    if not valid_status(message) or not integer(message.boot, 1)
        or not integer(message.seq, 1) or not integer(message.sent_ms, 0)
        or message.sent_ms < message.sampled_ms then
        return false, "invalid_message"
    end
    now_ms = now_or(now_ms)
    local reason = age_reason(message.sampled_ms, now_ms)
    if reason then return false, reason end
    if message.sent_ms > now_ms then return false, "future_timestamp" end
    if message.boot < link.peer_boot
        or (message.boot == link.peer_boot and message.seq <= link.peer_seq) then
        return false, "out_of_order"
    end
    if link.last and message.boot == link.peer_boot then
        if message.sampled_ms < link.last.sampled_ms
            or message.tick < link.last.tick
            or message.hold.revision < link.last.hold.revision then
            return false, "source_regressed"
        end
        local old_hold = link.last.hold
        if message.hold.revision == old_hold.revision
            and (message.hold.active ~= old_hold.active
                or message.hold.until_tick ~= old_hold.until_tick) then
            return false, "hold_revision_reused"
        end
    end
    link.last = copy_status(message)
    link.peer_boot = message.boot
    link.peer_seq = message.seq
    return true
end

-- Freshness is checked whenever status is read, including after a local pause.
-- The returned table is a copy, so caller edits cannot corrupt the cache.
function L.status(link, now_ms)
    if not link.last then return nil, nil, "missing" end
    now_ms = now_or(now_ms)
    local reason = age_reason(link.last.sampled_ms, now_ms)
    if reason then return nil, nil, reason end
    return copy_status(link.last), now_ms - link.last.sampled_ms, nil
end

function L.watermark(link)
    return {boot = link.peer_boot, seq = link.peer_seq}
end

function L.hold_valid(link, current_tick, now_ms)
    local status = L.status(link, now_ms)
    return status ~= nil and integer(current_tick, 0)
        and current_tick >= status.tick and status.hold.active
        and current_tick <= status.hold.until_tick
end

return L
