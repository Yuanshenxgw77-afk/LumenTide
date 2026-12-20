from test import *
import numpy as np,math,ctypes
from PIL import Image
w=init()
profile=sys.argv[1] if len(sys.argv)>1 else 'TIDE'
res={'TIDE':1536,'BREEZE':1024,'CINEMA':3072}[profile]
sFar={'TIDE':96,'BREEZE':64,'CINEMA':128}[profile]
W,H=800,448
vao=glGenVertexArrays(1)
glBindVertexArray(vao)
vbo=glGenBuffers(1)
glBindBuffer(GL_ARRAY_BUFFER,vbo)
fbo=glGenFramebuffers(1)
glBindFramebuffer(GL_FRAMEBUFFER,fbo)
ids={}
def alloc(name,width=W,height=H,depth=False,buf=None,wrap=False):
    i=glGenTextures(1)
    ids[name]=i
    glActiveTexture(GL_TEXTURE0+15)
    glBindTexture(GL_TEXTURE_2D,i)
    glTexImage2D(GL_TEXTURE_2D,0,GL_DEPTH_COMPONENT32F if depth else GL_RGBA16F,width,height,0,GL_DEPTH_COMPONENT if depth else GL_RGBA,GL_FLOAT,buf)
    for f in [GL_TEXTURE_MIN_FILTER,GL_TEXTURE_MAG_FILTER]:glTexParameteri(GL_TEXTURE_2D,f,GL_NEAREST if depth else GL_LINEAR)
    for f in [GL_TEXTURE_WRAP_S,GL_TEXTURE_WRAP_T]:glTexParameteri(GL_TEXTURE_2D,f,GL_REPEAT if wrap else GL_CLAMP_TO_EDGE)
    if name=='shadowtex0':glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_COMPARE_MODE,GL_COMPARE_REF_TO_TEXTURE)
for n in ['scene','opaque','post','colortex2','out']:alloc(n)
for n in ['depthtex0','depthtex1']:alloc(n,depth=True)
alloc('colortex3',W//2,H//2)
alloc('colortex1',W//4,H//4)
alloc('shadowtex0',res,res,True)
alloc('shadowColor',res,res)
alloc('noisetex',256,256,False,np.random.default_rng(7).random((256,256,4),dtype=np.float32),True)
alloc('gtexture',2,2,False,np.ones((2,2,4),np.float32))
def target(name,second=False,depth=None,k=1):
    for a,i in [(GL_COLOR_ATTACHMENT0,ids[name]),(GL_COLOR_ATTACHMENT1,ids['colortex2'] if second else 0),(GL_DEPTH_ATTACHMENT,ids[depth] if depth else 0)]:
        glFramebufferTexture2D(GL_FRAMEBUFFER,a,GL_TEXTURE_2D,i,0)
    glDrawBuffers([GL_COLOR_ATTACHMENT0,GL_COLOR_ATTACHMENT1] if second else [GL_COLOR_ATTACHMENT0])
    assert glCheckFramebufferStatus(GL_FRAMEBUFFER)==GL_FRAMEBUFFER_COMPLETE
    glViewport(0,0,W//k,H//k)
near=.05
far=240.
g=1.48
proj=np.array([[g*H/W,0,0,0],[0,g,0,0],[0,0,-(far+near)/(far-near),-2*near*far/(far-near)],[0,0,-1,0]],np.float32)
I=np.eye(4,dtype=np.float32)
cache={}
def draw(name,src,arr=None):
    key=(dim,name)
    if key not in cache:cache[key]=program(pack/dim/name,profile)
    p=cache[key]
    glUseProgram(p)
    def loc(s):return glGetUniformLocation(p,s)
    for key,val in [('modelViewMatrix',I),('projectionMatrix',proj),('gbufferProjection',proj),('gbufferProjectionInverse',np.linalg.inv(proj)),('gbufferModelView',I),('gbufferModelViewInverse',I),('textureMatrix',I),('shadowProjection',I*.006),('shadowModelView',I)]:
        glUniformMatrix4fv(loc(key),1,GL_TRUE,val)
    if not dim:
        for key,val in [('shadowModelView',lightV),('shadowProjection',lightP),('shadowModelViewInverse',lightV.T)]:
            glUniformMatrix4fv(loc(key),1,GL_TRUE,val)
        if name=='shadow':
            glUniformMatrix4fv(loc('modelViewMatrix'),1,GL_TRUE,lightV)
            glUniformMatrix4fv(loc('projectionMatrix'),1,GL_TRUE,lightP)
    glUniformMatrix3fv(loc('normalMatrix'),1,GL_TRUE,np.eye(3,dtype=np.float32))
    glUniform2i(loc('eyeBrightnessSmooth'),0,240)
    glUniform1i(loc('isEyeInWater'),water)
    glUniform3f(loc('sunPosition'),*sun)
    glUniform3f(loc('shadowLightPosition'),*(sun if sun[1]>0 else -sun))
    glUniform3f(loc('cameraPosition'),34,65,15)
    glUniform3f(loc('fogColor'),.42,.147,.085)
    for key,val in [('viewWidth',W),('viewHeight',H),('near',near),('far',far),('frameTimeCounter',2.56),('rainStrength',rain),('wetness',rain),('rainyBiome',1)]:
        glUniform1f(loc(key),val)
    for i,n in enumerate(['gtexture','shadowtex0','depthtex0','depthtex1','noisetex','colortex0','colortex1','colortex2','colortex3']):
        glActiveTexture(GL_TEXTURE0+i)
        glBindTexture(GL_TEXTURE_2D,ids[src if n=='colortex0' else n])
        glUniform1i(loc(n),i)
    enabled=[]
    def attr(name,count,stride=0,off=0):
        idx=glGetAttribLocation(p,name)
        if idx>=0:
            enabled.append(idx)
            glEnableVertexAttribArray(idx)
            glVertexAttribPointer(idx,count,GL_FLOAT,False,stride*4,ctypes.c_void_p(off*4))
    if arr is None:
        arr=np.array([[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]],np.float32)
        glBufferData(GL_ARRAY_BUFFER,arr.nbytes,arr,GL_STATIC_DRAW)
        attr('vaUV0',2)
    else:
        glBufferData(GL_ARRAY_BUFFER,arr.nbytes,arr,GL_STATIC_DRAW)
        attr('vaPosition',3,13)
        attr('vaNormal',3,13,3)
        attr('vaColor',4,13,6)
        attr('mc_Entity',3,13,10)
        at=glGetAttribLocation(p,'vaUV2')
        if at>=0:glVertexAttribI2i(at,0,240)
    glDrawArrays(GL_TRIANGLES,0,len(arr))
    for i in enabled:glDisableVertexAttribArray(i)
def face(origin,a,b,normal,color,block=0):
    return [[*(np.array(origin)+i*np.array(a)+j*np.array(b)),*normal,*color,1,block,0,0] for i,j in ((0,0),(1,0),(0,1),(0,1),(1,0),(1,1))]
def terrain():
    geo=face((-100,-2 if rain else -6,-150),(200,0,0),(0,0,160),(0,1,0),(.48,.48,.46))
    def box(x,y,z,d,h,c,block=0):
        geo.extend(face((x,y,z),(d,0,0),(0,h,0),(0,0,1),c,block))
        geo.extend(face((x,y+h,z),(d,0,0),(0,0,-d),(0,1,0),c,block))
        for j in [0,1]:geo.extend(face((x+d*j,y,z),(0,0,-d),(0,h,0),(2*j-1,0,0),c,block))
    rng=np.random.default_rng(71)
    for i in range(98):
        x=i*2-98
        z=-56+math.sin(x*.13)*5
        h=round((math.sin(i*.38)+1)*3+(math.cos(i*.08)+1)*4+rng.uniform(0,2))
        box(x,-6,z,2,5+h,(.31,.41,.46))
    for x,z,h in [(-12,-17,5),(-9,-16,4),(7,-14,5),(10,-16,4),(13,-18,6),(-8,-21,5),(15,-25,7)]:
        box(x,-6,z,3,h,(.43,.39,.35))
        box(x,-6+h,z,3,.55,(.32,.52,.24))
        box(x+1,-6+h,z-1,.8,3.5,(.42,.28,.19))
        for k in range(3):box(x+k*.5,-4+h+k,z-k*.5,3.-k,1.5,(.21,.42,.28),10002)
    for x,z in [(-3,-7),(3,-12),(-5,-15),(5,-24)]:
        box(x,-6,z,.4,5.3,(.38,.27,.17))
        box(x-.1,-.7,z+.1,.6,.72,(1,.72,.35),10005)
    return np.array(geo,np.float32)
def frame(label,realm,vec,r=0,wtr=0,geo=None,trans=None,save=True):
    global dim,sun,rain,water,lightV,lightP
    dim=realm
    sun=np.array(vec)
    rain=r
    water=wtr
    if geo is None:geo=terrain()
    if not dim:
        direction=sun/np.linalg.norm(sun)*np.sign(sun[1])
        side=np.cross([0,1,0],direction)
        side/=np.linalg.norm(side)
        lightV=I.copy()
        lightV[:3,:3]=[side,np.cross(direction,side),direction]
        lightP=np.diag([1/sFar,1/sFar,-1/240,1]).astype(np.float32)
        target('shadowColor',False,'shadowtex0')
        glViewport(0,0,res,res)
        glEnable(GL_DEPTH_TEST)
        glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT)
        draw('shadow','post',geo)
        dep=glReadPixels(0,0,res,res,GL_DEPTH_COMPONENT,GL_FLOAT)
        assert np.min(np.frombuffer(dep,np.float32))<.99
    target('scene',True,'depthtex0')
    glClearColor(0,0,0,0)
    glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT)
    glEnable(GL_DEPTH_TEST)
    draw('gbuffers_terrain','post',geo)
    glActiveTexture(GL_TEXTURE0+15)
    glBindTexture(GL_TEXTURE_2D,ids['depthtex1'])
    glCopyTexSubImage2D(GL_TEXTURE_2D,0,0,0,0,0,W,H)
    glDisable(GL_DEPTH_TEST)
    if not dim:
        target('colortex3',k=2)
        draw('deferred','scene')
    target('opaque')
    draw('deferred' if dim else 'deferred1','scene')
    if trans is None and not r and not dim and not water:
        trans=np.array(face((-100,-1.6,-130),(200,0,0),(0,0,135),(0,1,0),(.2,.4,.9),10001),np.float32)
    if trans is not None and len(trans):
        target('opaque',True,'depthtex0')
        glEnable(GL_DEPTH_TEST)
        glEnable(GL_BLEND)
        glBlendFunc(GL_SRC_ALPHA,GL_ONE_MINUS_SRC_ALPHA)
        draw('gbuffers_water','scene',trans)
        glDisable(GL_BLEND)
        glDisable(GL_DEPTH_TEST)
    if not dim:
        target('colortex1',k=4)
        draw('composite','opaque')
    for name,o,source,k in [('composite' if dim else 'composite1','post','opaque',1),('composite1' if dim else 'composite2','colortex1','post',4),('final','out','post',1)]:
        target(o,k=k)
        draw(name,source)
        v=glReadPixels(0,0,W//k,H//k,GL_RGB,GL_FLOAT)
        assert np.isfinite(np.frombuffer(v,np.float32)).all()
    im=np.frombuffer(v,np.float32).reshape(H,W,3)[::-1]
    print(label,im.min(),im.mean(),im.max(),flush=True)
    assert im.std()>.005
    if save: Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(root/'build'/(profile+'-'+label+'.png'))
    return im
if __name__=='__main__':
    frame('day','',(.35,.55,-1.))
    frame('dusk','',(.29,.112,-1.))
    frame('night','',(-.36,-.34,1.))
    frame('rain','',(.24,.31,-1.),1)
    frame('under','',(.24,.31,-1.),0,1)
    frame('nether','world-1',(0,0,0))
    frame('end','world1',(0,0,0))
    glfw.terminate()
