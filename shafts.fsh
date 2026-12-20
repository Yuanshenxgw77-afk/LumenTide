#include "/lib/base.glsl"
#include "/lib/shading.glsl"
in vec2 uv;
uniform sampler2D depthtex0;
/* DRAWBUFFERS:1 */
out vec4 outColor0;
void main(){
    outColor0=vec4(0);
#if SHAFT_STEPS > 0
    if(isEyeInWater!=0||eyeBrightnessSmooth.y<9||sunDir().y<-.1)return;
    vec3 rel=toWorld(toView(uv,texture(depthtex0,uv).r));
    float len=min(length(rel),shadowDistance*.78);
    vec3 segment=unit(rel)*len;
    float light=0.0;
    float jitter=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));
    for(int i=0;i<SHAFT_STEPS;i++){
        vec3 q=shadowCoord(segment*((float(i)+jitter)/float(SHAFT_STEPS)));
        if(all(lessThan(abs(q-.5),vec3(.498))))light+=texture(shadowtex0,q);
    }
    outColor0=vec4(light/float(SHAFT_STEPS),len,0,1);
#endif
}
