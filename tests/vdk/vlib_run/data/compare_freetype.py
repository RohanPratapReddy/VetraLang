import ctypes, sys, struct, subprocess
# compares the rasterizer of disp with FreeType (system libfreetype, no hinting): coverage of text black on white at pen (4, 32)
ft = ctypes.CDLL('libfreetype.so.6')
lib = ctypes.c_void_p(); face = ctypes.c_void_p()
assert ft.FT_Init_FreeType(ctypes.byref(lib)) == 0
class GlyphMetrics(ctypes.Structure): _fields_=[(n,ctypes.c_long) for n in 'width height horiBearingX horiBearingY horiAdvance vertBearingX vertBearingY vertAdvance'.split()]
class Bitmap(ctypes.Structure): _fields_=[('rows',ctypes.c_uint),('width',ctypes.c_uint),('pitch',ctypes.c_int),('buffer',ctypes.POINTER(ctypes.c_ubyte)),('num_grays',ctypes.c_ushort),('pixel_mode',ctypes.c_ubyte),('palette_mode',ctypes.c_ubyte),('palette',ctypes.c_void_p)]
class Vec(ctypes.Structure): _fields_=[('x',ctypes.c_long),('y',ctypes.c_long)]
class Outline(ctypes.Structure): _fields_=[('n_contours',ctypes.c_short),('n_points',ctypes.c_short),('points',ctypes.c_void_p),('tags',ctypes.c_void_p),('contours',ctypes.c_void_p),('flags',ctypes.c_int)]
class GlyphSlot(ctypes.Structure): _fields_=[('library',ctypes.c_void_p),('face',ctypes.c_void_p),('next',ctypes.c_void_p),('glyph_index',ctypes.c_uint),('generic',ctypes.c_void_p*2),('metrics',GlyphMetrics),('linearHoriAdvance',ctypes.c_long),('linearVertAdvance',ctypes.c_long),('advance',Vec),('format',ctypes.c_int),('bitmap',Bitmap),('bitmap_left',ctypes.c_int),('bitmap_top',ctypes.c_int),('outline',Outline)]
class Face(ctypes.Structure): _fields_=[('num_faces',ctypes.c_long),('face_index',ctypes.c_long),('face_flags',ctypes.c_long),('style_flags',ctypes.c_long),('num_glyphs',ctypes.c_long),('family_name',ctypes.c_char_p),('style_name',ctypes.c_char_p),('num_fixed_sizes',ctypes.c_int),('available_sizes',ctypes.c_void_p),('num_charmaps',ctypes.c_int),('charmaps',ctypes.c_void_p),('generic',ctypes.c_void_p*2),('bbox',ctypes.c_long*4),('units_per_EM',ctypes.c_ushort),('ascender',ctypes.c_short),('descender',ctypes.c_short),('height',ctypes.c_short),('max_advance_width',ctypes.c_short),('max_advance_height',ctypes.c_short),('underline_position',ctypes.c_short),('underline_thickness',ctypes.c_short),('glyph',ctypes.POINTER(GlyphSlot))]
ft.FT_Get_Char_Index.restype=ctypes.c_uint
def reference(fontpath, text, size):
    f = ctypes.POINTER(Face)()
    assert ft.FT_New_Face(lib, fontpath.encode(), 0, ctypes.byref(f)) == 0
    assert ft.FT_Set_Pixel_Sizes(f, 0, size) == 0
    img = [[255]*96 for _ in range(48)]
    pen = 4.0
    for ch in text:
        gi = ft.FT_Get_Char_Index(f, ord(ch))
        # FT_LOAD_NO_HINTING (2) | FT_LOAD_NO_AUTOHINT (32768) | FT_LOAD_RENDER (4); the pen is placed on whole pixels
        assert ft.FT_Load_Glyph(f, gi, 2|32768|8) == 0   # 8 = FT_LOAD_NO_BITMAP, outline only
        g = f.contents.glyph.contents
        frac = int(round((pen - int(pen))*64))
        ft.FT_Outline_Translate(ctypes.byref(g.outline), frac, 0)
        assert ft.FT_Render_Glyph(f.contents.glyph, 0) == 0
        g = f.contents.glyph.contents
        b = g.bitmap
        for r in range(b.rows):
            for c in range(b.width):
                v = b.buffer[r*b.pitch + c]
                x = int(pen) + g.bitmap_left + c; y = 32 - g.bitmap_top + r
                if 0 <= x < 96 and 0 <= y < 48: img[y][x] = min(img[y][x], 255 - v)
        pen += g.advance.x / 64.0
    return img
def mine(rast, fontpath, text, size, out):
    r = subprocess.run([rast, fontpath, text, str(size), out], capture_output=True)
    assert r.returncode == 0, r.returncode
    d = open(out,'rb').read()
    return [list(d[y*96:(y+1)*96]) for y in range(48)], struct.unpack('<I', d[4608:4612])[0]/64.0
if __name__ == '__main__':
    rast, fontpath, text, size, out = sys.argv[1:6]
    size=int(size)
    ref = reference(fontpath, text, size)
    got, adv = mine(rast, fontpath, text, size, out)
    diffs = [abs(ref[y][x]-got[y][x]) for y in range(48) for x in range(96)]
    ink = sum(1 for y in range(48) for x in range(96) if ref[y][x] < 255)
    mean = sum(diffs)/len(diffs)
    big = sum(1 for d in diffs if d > 64)
    total_ref = sum(255-ref[y][x] for y in range(48) for x in range(96)); total_got = sum(255-got[y][x] for y in range(48) for x in range(96))
    print(f"{text!r} {size}px: ink pixels {ink}, mean abs diff {mean:.3f}, pixels differing by >64: {big}, coverage sum ref {total_ref} mine {total_got} ({100*total_got/max(total_ref,1):.1f}%), advance {adv}")
