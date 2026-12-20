#include "/lib/base.glsl"
#include "/lib/wind.glsl"
in vec3 vaPosition;
in vec4 vaColor;
in vec2 vaUV0;
in ivec2 vaUV2;
in vec3 vaNormal;
#ifdef BLOCKS
in vec3 mc_Entity;
in vec2 mc_midTexCoord;
#endif
uniform vec3 modelOffset;
uniform mat4 modelViewMatrix, projectionMatrix, textureMatrix;
uniform mat3 normalMatrix;
#ifdef SHADOW_PASS
uniform mat4 shadowModelViewInverse;
#endif
out vec2 uv, lm;
out vec4 tint;
out vec3 pos, norm;
flat out float id;
void main(){
    uv=(textureMatrix*vec4(vaUV0,0.0,1.0)).xy;
    tint=vaColor;
    lm=clamp(vec2(vaUV2)/240.0,0.0,1.0);
    id=0.0;
    vec3 p=vaPosition;
#ifdef BLOCKS
    p+=modelOffset;
    id=mc_Entity.x;
#endif
    vec4 v=modelViewMatrix*vec4(p,1);
#ifdef SHADOW_PASS
    vec3 world=(shadowModelViewInverse*v).xyz+cameraPosition;
    vec3 wind=flutter(world,id,step(mc_midTexCoord.y,vaUV0.y)==1.0?0.0:1.0,lm.y);
    v.xyz+=mat3(modelViewMatrix)*wind;
    gl_Position=projectionMatrix*v;
    gl_Position.xyz=warpShadow(gl_Position.xyz);
    pos=world-cameraPosition;
#else
    pos=(gbufferModelViewInverse*v).xyz;
#ifdef BLOCKS
    vec3 wind=flutter(pos+cameraPosition,id,1.0-step(mc_midTexCoord.y,vaUV0.y),lm.y);
    pos+=wind;
    v.xyz+=mat3(gbufferModelView)*wind;
#endif
    gl_Position=projectionMatrix*v;
#ifdef OUTLINE
    vec4 b=projectionMatrix*(v+vec4(mat3(modelViewMatrix)*vaNormal,0));
    vec2 screenSize=vec2(viewWidth,viewHeight);
    vec2 delta=(b.xy/max(b.w,.001)-gl_Position.xy/max(gl_Position.w,.001))*screenSize;
    vec2 normal=vec2(-delta.y,delta.x)/max(length(delta),.0001);
    if(normal.x<0.0)normal=-normal;
    gl_Position.xy+=normal*((gl_VertexID%2==0)?1.0:-1.0)*max(2.0,viewWidth/960.0)/screenSize*gl_Position.w;
    gl_Position.z-=.00005*gl_Position.w;
#endif
#endif
    norm=toWorld(normalMatrix*vaNormal);
}
