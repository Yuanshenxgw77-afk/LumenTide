#include "/lib/base.glsl"
#include "/lib/sky.glsl"
in vec2 uv;
uniform sampler2D colortex0;
uniform sampler2D depthtex0;
#ifdef OVERWORLD
uniform sampler2D colortex3;
#endif
/* DRAWBUFFERS:0 */
out vec4 outColor0;
void main(){
    vec4 color=texture(colortex0,uv);
    float z=texture(depthtex0,uv).r;
    vec3 r=unit(toWorld(toView(uv,1.0)));
    if(z>=1.0)color=vec4(skyDetail(r)*(1.0-sat(color.a))+color.rgb,1.0);
#ifdef OVERWORLD
    float hitY=cameraPosition.y+toWorld(toView(uv,z)).y;
    if(z>=1.0||(max(hitY,cameraPosition.y)>CLOUD_HEIGHT&&min(hitY,cameraPosition.y)<CLOUD_HEIGHT+47.0)){
        vec4 cloud=texture(colortex3,uv);
        color.rgb=color.rgb*(1.0-cloud.a)+cloud.rgb;
    }
#endif
    outColor0=vec4(color.rgb,1);
}
