"""Read constant-pool references without loading the target mod."""
import struct


def pool(data):
    assert data[:4] == b'\xca\xfe\xba\xbe'
    count = struct.unpack_from('>H', data, 8)[0]
    result = [None] * count
    pos, index = 10, 1
    while index < count:
        tag = data[pos]
        pos += 1
        if tag == 1:
            size = struct.unpack_from('>H', data, pos)[0]
            pos += 2
            value = data[pos:pos+size]
            pos += size
        else:
            size = {3:4, 4:4, 5:8, 6:8, 7:2, 8:2, 9:4, 10:4,
                    11:4, 12:4, 15:3, 16:2, 17:4, 18:4, 19:2, 20:2}[tag]
            value = data[pos:pos+size]
            pos += size
        result[index] = (tag, value)
        index += 2 if tag in (5, 6) else 1
    return result, pos


def references(data):
    entries, _ = pool(data)
    def utf(index):
        return entries[index][1].decode('utf-8', errors='replace')
    calls, strings = set(), set()
    for entry in entries:
        if not entry:
            continue
        tag, raw = entry
        if tag == 8:
            strings.add(utf(struct.unpack('>H', raw)[0]))
        if tag in (10, 11):
            owner, name_type = struct.unpack('>HH', raw)
            owner = utf(struct.unpack('>H', entries[owner][1])[0])
            name, descriptor = struct.unpack('>HH', entries[name_type][1])
            calls.add((owner, utf(name), utf(descriptor)))
    return calls, strings


def relocate(data, old, new):
    entries, tail = pool(data)
    out = bytearray(data[:10])
    for entry in entries[1:]:
        if not entry:
            continue
        tag, value = entry
        out.append(tag)
        if tag == 1:
            value = value.replace(old.encode(), new.encode())
            value = value.replace(old.replace('/', '.').encode(), new.replace('/', '.').encode())
            out.extend(struct.pack('>H', len(value)))
        out.extend(value)
    out.extend(data[tail:])
    return bytes(out)
