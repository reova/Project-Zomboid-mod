"""Read the self-contained Java runtime from a published localization JAR."""
import base64,hashlib,io,re,zipfile
from viewpoint_classfile import references

def runtime_bytes(path):
    with zipfile.ZipFile(path) as outer:
        name='laoyu/javacn/Payload.class'
        if name not in outer.namelist():return path.read_bytes()
        _,constants=references(outer.read(name))
        rows=sorted(value for value in constants if re.fullmatch(r'LYJ1:\d{5}:[A-Za-z0-9+/=]+',value))
        assert rows and [int(row.split(':',2)[1]) for row in rows]==list(range(len(rows)))
        payload=b''.join(base64.b64decode(row.split(':',2)[2],validate=True) for row in rows)
        manifest=outer.read('META-INF/MANIFEST.MF').decode('ascii').replace('\r','')
        expected=re.search(r'^LaoYu-Runtime-SHA256: ([a-f0-9]{64})$',manifest,re.M).group(1)
        assert hashlib.sha256(payload).hexdigest()==expected,'embedded Java runtime checksum mismatch'
        return payload

def runtime_zip(path):
    return zipfile.ZipFile(io.BytesIO(runtime_bytes(path)))
