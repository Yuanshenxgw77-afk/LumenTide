#include "/lib/settings.glsl"
uniform mat4 gbufferModelView, gbufferModelViewInverse;
uniform mat4 gbufferProjection, gbufferProjectionInverse;
uniform vec3 cameraPosition, sunPosition, shadowLightPosition, fogColor;
uniform float frameTimeCounter, rainStrength, wetness, far, near;
uniform float viewWidth, viewHeight, nightVision, blindness, darknessFactor;
uniform int isEyeInWater, moonPhase;
uniform ivec2 eyeBrightnessSmooth;
uniform sampler2D noisetex;
float sat(float a){return clamp(a,0.0,1.0);}
float sq(float a){return a*a;}
float lum(vec3 v){return dot(v,vec3(.2126,.7152,.0722));}
vec3 unit(vec3 a){return a*inversesqrt(max(dot(a,a),1e-12));}
float random2(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float field2(vec2 p){
    vec2 f=fract(p);
    return textureLod(noisetex,(floor(p)+f*f*(3.0-2.0*f)+.5)/256.0,0.0).r;
}
float field3(vec3 p){
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.0-2.0*f);
    vec2 uv=i.xz+f.xz+i.y*vec2(37,17)+.5;
    return mix(textureLod(noisetex,uv/256.0,0.0).r,textureLod(noisetex,(uv+vec2(37,17))/256.0,0.0).r,f.y);
}
vec3 toView(vec2 uv,float z){
    vec4 p=gbufferProjectionInverse*vec4(uv*2.0-1.0,z*2.0-1.0,1.0);
    return p.xyz/max(p.w,.000001);
}
vec3 toWorld(vec3 v){return mat3(gbufferModelViewInverse)*v;}
vec3 sunDir(){return unit(toWorld(sunPosition));}
float dayAt(float y){return smoothstep(-.13,.18,y);}
float duskAt(float y){
    return (1.0-smoothstep(.015,.32,abs(y)))*(1.0-smoothstep(.03,.82,rainStrength));
}
vec3 sunlight(float y){
    vec3 c=mix(vec3(1.95,.57,.20),vec3(1.65,1.49,1.23),smoothstep(.0,.55,y));
    c=mix(c,vec3(.86,1.0,1.18)*lum(c),smoothstep(.05,.88,rainStrength));
    return mix(vec3(.085,.14,.26)*NIGHT_FILL,c,dayAt(y))*(1.0-.8*rainStrength);
}
vec2 signs(vec2 v){return step(vec2(0),v)*2.0-1.0;}
vec2 encodeN(vec3 n){
    n/=max(dot(abs(n),vec3(1)),.00001);
    return (n.z>=0.0?n.xy:(1.0-abs(n.yx))*signs(n.xy))*.5+.5;
}
vec3 decodeN(vec2 p){
    vec3 n=vec3(p*2.0-1.0,1.0-abs(p.x*2.0-1.0)-abs(p.y*2.0-1.0));
    if(n.z<0.0)n.xy=(1.0-abs(n.yx))*signs(n.xy);
    return unit(n);
}
