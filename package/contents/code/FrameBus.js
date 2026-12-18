.pragma library

// All views reading a feeder share the fastest visible reader. A private
// runtime is keyed by the view itself, even when two hosts use the same path.
const groups = new Map();

function elect(members) {
    let reader = null;
    let monitor = null;
    for (const item of members) {
        if (!item.active || !item.plasmoidVisible)
            continue;
        monitor = monitor || item;
        if (!item.backendFailed && (!reader || item.pollInterval < reader.pollInterval))
            reader = item;
    }
    for (const item of members) {
        item.framePeers = item === reader ? members.filter(peer => peer.active && peer.plasmoidVisible && !peer.backendFailed) : [];
        item.isFrameReader = item === reader;
        item.monitorsFeeder = item === (reader || monitor);
    }
}

function update(item) {
    const key = item.resolvedFramePath && (item.stopWhenInactive ? item : item.resolvedFramePath);
    if (item.registeredFeeder !== key)
        leave(item);
    if (!key)
        return;
    const members = groups.get(key) || [];
    if (!members.includes(item)) {
        members.push(item);
        groups.set(key, members);
        item.registeredFeeder = key;
    }
    elect(members);
}

function leave(item) {
    const key = item.registeredFeeder;
    const members = groups.get(key);
    if (!members)
        return false;
    members.splice(members.indexOf(item), 1);
    item.registeredFeeder = null;
    item.framePeers = [];
    item.isFrameReader = false;
    item.monitorsFeeder = false;
    if (members.length)
        elect(members);
    else
        groups.delete(key);
    return !members.length;
}
