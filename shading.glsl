#ifdef OVERWORLD
#include "/lib/wind.glsl"
uniform sampler2DShadow shadowtex0;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
const bool shadowHardwareFiltering = true;
const float shadowDistanceRenderMul = 1.0;
vec3 shadowCoord(vec3 rel){
    vec4 s=shadowProjection*(shadowModelView*vec4(rel,1.0));
    return warpShadow(s.xyz)*.5+.5;
}
float shadeAt(vec3 pos,vec3 n,float light){
    float fade=smoothstep(shadowDistance*.78,shadowDistance,length(pos));
    float open=smoothstep(.78,.97,light);
    if(fade>.999)return open;
    float bias=(.22+length(pos)/shadowDistance)*shadowDistance/float(shadowMapResolution);
    vec3 p=shadowCoord(pos+n*(bias*2.2+.009));
    if(any(greaterThan(abs(p-.5),vec3(.496))))return open;
    p.z-=.000065;
    float s=texture(shadowtex0,p);
#if SHADOW_TAPS > 1
    vec2 d=vec2(.92,.38)/float(shadowMapResolution);
    for(int i=1;i<SHADOW_TAPS;i++){
        s+=texture(shadowtex0,vec3(p.xy+d,p.z));
        d=vec2(-d.y,d.x);
        if(i==4)d=vec2(1.18,-1.63)/float(shadowMapResolution);
    }
    s/=float(SHADOW_TAPS);
#endif
    return mix(s,open,fade);
}
#endif
