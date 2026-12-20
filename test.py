from pathlib import Path
import re,sys,os
root=Path(__file__).resolve().parent
import glfw
from OpenGL.GL import *
from OpenGL.GL.shaders import compileShader
pack=root/'build'/'shaders'
if not (pack/'final.fsh').is_file():
    raise RuntimeError("Run python build.py first")
def expand(f):
    s=f.read_text(encoding='utf8')
    return re.sub(r'#include "/(.*?)"',lambda m:expand(pack/m[1]),s)
def configure(s,profile):
    prop=(pack/'shaders.properties').read_text()
    for opt in re.search('profile.'+profile+'=(.*)',prop)[1].split():
        if ':' in opt:
            k,v=opt.split(':')
            s=re.sub(r'(?m)^((?:#define |const (?:int|float) )'+k+r'(?: =)? )[^ ;\n]+',lambda m:m[1]+v,s)
        elif opt.startswith('!'):
            s=s.replace('#define '+opt[1:]+'\n','\n')
    return s
def program(f,profile):
    prog=glCreateProgram()
    for ext,kind in (('.vsh',GL_VERTEX_SHADER),('.fsh',GL_FRAGMENT_SHADER)):
        s=configure(expand(f.with_suffix(ext)),profile)
        try: shader=compileShader(s,kind)
        except Exception as e:
            (root/'qa'/'error.glsl').write_text(s)
            print(f,ext,profile,str(e)[:900])
            raise SystemExit(2)
        glAttachShader(prog,shader)
        glDeleteShader(shader)
    for i in range(2):glBindFragDataLocation(prog,i,'outColor'+str(i))
    glLinkProgram(prog)
    if not glGetProgramiv(prog,GL_LINK_STATUS): raise RuntimeError(str(f)+str(glGetProgramInfoLog(prog)))
    return prog
def init():
    assert glfw.init()
    glfw.window_hint(glfw.VISIBLE,0)
    glfw.window_hint(glfw.CONTEXT_VERSION_MAJOR,3)
    glfw.window_hint(glfw.CONTEXT_VERSION_MINOR,3)
    glfw.window_hint(glfw.OPENGL_PROFILE,glfw.OPENGL_CORE_PROFILE)
    w=glfw.create_window(720,404,'LumenTide QA',None,None)
    assert w
    glfw.make_context_current(w)
    print(glGetString(GL_RENDERER),glGetString(GL_VERSION),flush=True)
    return w
if __name__=='__main__':
    w=init()
    for profile in ['TIDE','BREEZE','CINEMA']:
        count=0
        for f in sorted(pack.rglob('*.vsh')):
            if f.parent.name=='lib':continue
            prog=program(f,profile)
            glDeleteProgram(prog)
            count+=1
        print(profile,count,'linked',flush=True)
    glfw.terminate()
