#include "/lib/base.glsl"
#include "/lib/sky.glsl"
in vec2 uv;
uniform sampler2D depthtex0;
/* DRAWBUFFERS:3 */
out vec4 outColor0;
float mass(vec3 p,float h){
    float shape=smoothstep(.0,.18,h)*(1.0-smoothstep(.56,1.0,h));
    float bulk=field3(p);
    float n=.61*bulk+.27*field3(p*2.23+31.4)+.12*field3(p*5.1+7.3);
    float threshold=.565-(CLOUD_COVER-.53)-rainStrength*.134;
    return sat((n-threshold+.12-(1.0-shape)*.36)*6.0)*shape;
}
void main(){
    outColor0=vec4(0);
    vec3 r=unit(toWorld(toView(uv,1.0)));
    float base=CLOUD_HEIGHT-cameraPosition.y;
    float ry=(r.y<.0?-1.0:1.0)*max(.001,abs(r.y));
    vec2 limits=vec2(base,base+47.0)/ry;
    float start=max(0.0,min(limits.x,limits.y));
    float stop=min(1650.0,max(limits.x,limits.y));
    if(stop<=start)return;
    float z=texture(depthtex0,uv).r;
    if(z<1.0){
        float terrain=length(toView(uv,z));
        if(terrain<start){
            vec2 t=2.0/vec2(viewWidth,viewHeight);
            float edge=max(max(texture(depthtex0,uv+t).r,texture(depthtex0,uv-t).r),
                           max(texture(depthtex0,uv+vec2(t.x,-t.y)).r,texture(depthtex0,uv-vec2(t.x,-t.y)).r));
            if(edge<1.0)return;
        }else stop=min(stop,terrain);
    }
    vec3 sun=sunDir(), l=sun.y>-.035?sun:-sun;
    float d=dayAt(sun.y);
    float stride=min(39.0,(stop-start)/float(CLOUD_STEPS));
    float t=start+stride*(.18+.64*random2(gl_FragCoord.xy));
    vec3 origin=vec3(cameraPosition.x,cameraPosition.y-CLOUD_HEIGHT,cameraPosition.z)+vec3(-1.86,0,.47)*frameTimeCounter;
    vec3 low=mix(vec3(.044,.065,.135),vec3(.27,.38,.56),d)*(1.0-.51*rainStrength);
    low+=duskAt(sun.y)*vec3(.175,.018,.006);
    vec3 lit=sunlight(sun.y)*(.65+.95*pow(sat(dot(l,r)),8.0));
    float storm=smoothstep(.16,.88,rainStrength)*(1.0-smoothstep(.0,.29,sun.y));
    low=mix(low,vec3(.72,.96,1.36)*lum(low),storm);
    lit=mix(lit,vec3(.75,.99,1.28)*lum(lit),storm);
    vec3 fog=air(r);
    vec3 sum=vec3(0);
    float tr=1.0;
    for(int i=0;i<CLOUD_STEPS;i++){
        float h=(t*r.y-base)/47.0;
        vec3 p=(origin+t*r)*vec3(.010,.019,.010);
        float a=mass(p,h);
        if(a>.004){
            float cover=mass(p+l*vec3(.155,.294,.155),h+l.y*.33);
            float illum=exp(-cover*2.95-a*.51);
            vec3 c=low*(.66+h*.8)+lit*(.10+illum*.94);
            c=mix(c,fog,1.0-exp(-t*.00112));
            float opacity=(1.0-exp(-a*stride*.124))*(1.0-smoothstep(950.0,1650.0,t));
            sum+=c*(tr*opacity);
            tr*=1.0-opacity;
            if(tr<.025)break;
        }
        t+=stride;
    }
    outColor0=vec4(sum,1.0-tr);
}
