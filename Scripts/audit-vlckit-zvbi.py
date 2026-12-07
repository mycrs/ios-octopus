"""Read the symbol table of the iOS arm64 MobileVLCKit slice inside the
pinned VLCKit-all.xcframework.zip and report zvbi symbols."""
import hashlib, struct, sys, zipfile

zip_path = sys.argv[1]
SUFFIX = "ios-arm64_armv7_armv7s/MobileVLCKit.framework/MobileVLCKit"

with zipfile.ZipFile(zip_path) as z:
    names = [n for n in z.namelist() if n.endswith(SUFFIX)]
    print("binary in zip:", names)
    data = z.read(names[0])
print("binary size:", len(data), "sha256:", hashlib.sha256(data).hexdigest())

FAT_MAGIC = 0xCAFEBABE
CPU_ARM64 = 0x0100000C
magic = struct.unpack(">I", data[:4])[0]
slices = []
if magic == FAT_MAGIC:
    n = struct.unpack(">I", data[4:8])[0]
    for i in range(n):
        cpu, sub, off, size, align = struct.unpack(">iiIII", data[8 + i * 20: 28 + i * 20])
        slices.append((cpu & 0xFFFFFFFF, off, size))
print("slices:", [(hex(c), o, s) for c, o, s in slices])
off, size = next((o, s) for c, o, s in slices if c == CPU_ARM64)
m = data[off: off + size]

hdr = struct.unpack("<IiiIIIII", m[:32])
assert hdr[0] == 0xFEEDFACF, hex(hdr[0])
ncmds = hdr[4]
p = 32
symoff = nsyms = stroff = strsize = None
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack("<II", m[p: p + 8])
    if cmd == 0x2:  # LC_SYMTAB
        symoff, nsyms, stroff, strsize = struct.unpack("<IIII", m[p + 8: p + 24])
    p += cmdsize
print("nsyms:", nsyms)

strtab = m[stroff: stroff + strsize]
symbols = []
for i in range(nsyms):
    e = symoff + i * 16
    n_strx, n_type, n_sect, n_desc, n_value = struct.unpack("<IBBHQ", m[e: e + 16])
    end = strtab.index(b"\0", n_strx)
    name = strtab[n_strx:end].decode("latin-1")
    defined = (n_type & 0x0E) == 0x0E  # N_SECT
    external = bool(n_type & 0x01)
    symbols.append((name, defined, external, n_value))

def report(title, pred):
    hits = sorted({(s, d, x) for s, d, x, v in symbols if pred(s)})
    print(f"\n## {title}: {len(hits)}")
    for s, d, x in hits[:40]:
        print(f"  {s}  defined={d} external={x}")

report("packet-830.c (GPL-2) functions", lambda s: "vbi_decode_teletext_830" in s)
report("pdc.c / packet.c entry points", lambda s: s in ("_vbi_decode_teletext", "_vbi_decode", "_vbi_decoder_new",
                                                         "_vbi_pil_from_string", "_vbi_fetch_vt_page", "__vbi_decode_teletext"))
report("all vbi_ symbols (count only, first 40)", lambda s: s.startswith(("_vbi_", "__vbi_", "_vbi3_")))
report("VLC zvbi module entry", lambda s: "zvbi" in s.lower())
