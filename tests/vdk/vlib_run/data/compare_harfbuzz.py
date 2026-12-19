import ctypes, sys, subprocess, struct
hb = ctypes.CDLL('libharfbuzz.so.0')
hb.hb_blob_create_from_file.restype=ctypes.c_void_p; hb.hb_blob_create_from_file.argtypes=[ctypes.c_char_p]
hb.hb_face_create.restype=ctypes.c_void_p; hb.hb_face_create.argtypes=[ctypes.c_void_p,ctypes.c_uint]
hb.hb_font_create.restype=ctypes.c_void_p; hb.hb_font_create.argtypes=[ctypes.c_void_p]
hb.hb_buffer_create.restype=ctypes.c_void_p
hb.hb_buffer_add_utf8.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_int,ctypes.c_uint,ctypes.c_int]
hb.hb_buffer_guess_segment_properties.argtypes=[ctypes.c_void_p]
hb.hb_shape.argtypes=[ctypes.c_void_p,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_uint]
hb.hb_buffer_get_length.argtypes=[ctypes.c_void_p]; hb.hb_buffer_get_length.restype=ctypes.c_uint
class Pos(ctypes.Structure): _fields_=[('x_advance',ctypes.c_int),('y_advance',ctypes.c_int),('x_offset',ctypes.c_int),('y_offset',ctypes.c_int),('var',ctypes.c_uint)]
hb.hb_buffer_get_glyph_positions.restype=ctypes.POINTER(Pos); hb.hb_buffer_get_glyph_positions.argtypes=[ctypes.c_void_p,ctypes.c_void_p]
hb.hb_font_set_scale.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int]
def width(path, text, size):
    blob=hb.hb_blob_create_from_file(path.encode()); face=hb.hb_face_create(blob,0); font=hb.hb_font_create(face)
    upem=2048
    hb.hb_font_set_scale(font, size*64, size*64)  # advances in 1/64 pixel for em = size
    buf=hb.hb_buffer_create(); b=text.encode()
    hb.hb_buffer_add_utf8(buf,b,len(b),0,len(b)); hb.hb_buffer_guess_segment_properties(buf)
    hb.hb_shape(font,buf,None,0)
    n=hb.hb_buffer_get_length(buf); pos=hb.hb_buffer_get_glyph_positions(buf,None)
    return sum(pos[i].x_advance for i in range(n))/64.0
if __name__=='__main__':
    rast,path=sys.argv[1:3]
    for text,size in [('AVAT',24),('Hello',24),('To fix fi fl',20),('We Ty Pa',16),('Quick brown',14)]:
        subprocess.run([rast,path,text,str(size),'/root/.tmp/claude-0/s/883839396321/scratchpad/ref/o2.bin'],check=True)
        d=open('/root/.tmp/claude-0/s/883839396321/scratchpad/ref/o2.bin','rb').read()
        mine=struct.unpack('<I',d[4608:4612])[0]/64.0
        print(f'{text!r} {size}px: HarfBuzz {width(path,text,size):.4f}  mine {mine:.4f}')
