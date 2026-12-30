"""Build a minimal x64 Windows GUI launcher with GNU as/objcopy and Python 3.
The launcher uses official Win32 APIs and starts Windows PowerShell/WPF
from the package directory. No third-party runtime, no shell command injection.
"""
from pathlib import Path
import struct as s, subprocess, sys
ROOT=Path(__file__).resolve().parent
out=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'POCO-Diagnostics.exe'
obj=out.with_suffix('.o'); flat=out.with_suffix('.bin')
subprocess.run(['as','--64',str(ROOT/'launcher.S'),'-o',str(obj)],check=True)
subprocess.run(['objcopy','-O','binary','-j','.text',str(obj),str(flat)],check=True)
b=bytearray(flat.read_bytes())
# Section offset corresponds to RVA 0x1000+offset.
def rva(o):return 0x1000+o
def set_at(o,fmt,*v):s.pack_into('<'+fmt,b,o,*v)
cursor=0x1180
def store(v):
 global cursor
 p=cursor; b[p:p+len(v)]=v;cursor=(p+len(v)+7)&~7;return p
dlls=[('KERNEL32.dll',['GetModuleFileNameW','GetSystemDirectoryW','ExitProcess'],0x1000),('SHELL32.dll',['ShellExecuteW'],0x1020),('USER32.dll',['MessageBoxW'],0x1030)]
for i,(dll,names,iat) in enumerate(dlls):
 name=store(dll.encode()+b'\0')
 hints=[store(b'\0\0'+n.encode()+b'\0') for n in names]
 ilt=store(s.pack('<'+'Q'*(len(hints)+1),*[rva(n) for n in hints],0))
 for j,n in enumerate(hints):set_at(iat+j*8,'Q',rva(n))
 set_at(0x1100+i*20,'IIIII',rva(ilt),0,0,rva(name),rva(iat))
assert cursor<0x1400
fa=0x200; sa=0x1000; align=lambda n,a:(n+a-1)//a*a
text=b[:0x1000]; data=b[0x1000:]; data_raw=align(len(data),fa)
headers=bytearray(0x200);headers[:2]=b'MZ';s.pack_into('<I',headers,0x3c,0x80);headers[0x80:0x84]=b'PE\0\0'
s.pack_into('<HHIIIHH',headers,0x84,0x8664,2,0,0,0,0xf0,0x22)
o=0x98
s.pack_into('<HBBIIIIIQIIHHHHHHIIIIHHQQQQII',headers,o,
 0x20b,1,0,len(text),data_raw,0,0x1000,0x1000,0x140000000,sa,fa,6,0,0,0,6,0,0,align(0x2000+len(data),sa),0x200,0,2,0x8100,0x100000,0x1000,0x100000,0x1000,0,16)
# Import directory and IAT directory.
s.pack_into('<II',headers,o+112+8,0x2100,80)
s.pack_into('<II',headers,o+112+12*8,0x2000,64)
sec=o+0xf0
def sh(off,name,vs,va,rs,rp,flags):
 s.pack_into('<8sIIIIIIHHI',headers,off,name,vs,va,rs,rp,0,0,0,0,flags)
sh(sec,b'.text',len(text),0x1000,len(text),0x200,0x60000020)
sh(sec+40,b'.data',len(data),0x2000,data_raw,0x1200,0xc0000040)
out.write_bytes(headers+text+data+b'\0'*(data_raw-len(data)))
obj.unlink();flat.unlink()
print(out)
