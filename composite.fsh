#include "/lib/base.glsl"
#include "/lib/sky.glsl"
#include "/lib/waves.glsl"
#include "/lib/shading.glsl"
uniform sampler2D colortex0;
uniform sampler2D colortex2;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
#ifdef OVERWORLD
uniform sampler2D colortex3;
uniform sampler2D colortex1;
float shaftTransmission(vec2 st,float len){
    vec2 px=vec2(3.0)/vec2(viewWidth,viewHeight);
    vec2 sum=vec2(.0);
    for(int i=0;i<4;i++){
        vec2 tap=textureLod(colortex1,st+px,0.0).rg;
        float weight=1.0/(1.0+sq((tap.y-len)*.14));
        sum+=vec2(tap.x,1.0)*weight;
        px.x=-px.x;
        if(i==1)px.y=-px.y;
    }
    return sum.x/max(sum.y,.18);
}
#endif
in vec2 uv;
#include "/lib/optics.glsl"
/* DRAWBUFFERS:0 */
out vec4 outColor0;
void main(){
    float z=texture(depthtex0,uv).r;
    vec3 p=toView(uv,z);
    vec3 rel=toWorld(p);
    vec3 ray=unit(rel);
    float dist=length(rel);
    vec3 color=texture(colortex0,uv).rgb;
    vec4 data=surfaceAt(uv);
    float mat=data.b;
    int tag=int(floor(mat*255.0+.5));
    vec3 n=decodeN(data.rg);
    float seed=random2(gl_FragCoord.xy);
    bool water=tag>=200;
    bool ice=tag==173;
    bool glass=tag==180||tag==188;
    bool solid=tag>=138&&tag<=166;
    bool pool=tag<=128;
#ifdef OVERWORLD
    float daylight=dayAt(sunDir().y);
    float waterLight=mix(.105*clamp(NIGHT_FILL,.8,1.4),1.0,daylight);
    waterLight=mix(waterLight,1.0,sat(nightVision));
#else
    float waterLight=1.0;
#endif
    bool sky=z>=1.0;
    float eye=sat(float(eyeBrightnessSmooth.y)/240.0);
    if(!sky&&!water&&!glass&&tag!=2&&data.a>.49&&dist<65.0){
        color*=occlusion(p,mat3(gbufferModelView)*n,seed);
    }
    if(!sky&&mat>.012){
        // Recover exact face normals after the 8-bit octahedral encoding.
        if((ice||glass||solid)&&max(max(abs(n.x),abs(n.y)),abs(n.z))>.99995)n=round(n);
        if(dot(n,ray)>.0)n=-n;
        float cosI=sat(dot(n,-ray));
        float fres=pow(1.0-cosI,5.0);
        vec3 r=reflect(ray,n);
        vec3 env=ice&&r.y>0.0?skyDetail(r):air(r);
        float rough=0.0, sparkle=1.0;
        float refl=mix(.16,.77,fres);
        vec3 tint=vec3(1.0);
        if(ice){
            refl=mix(clamp(ICE_REFLECTION,.70,1.0),1.0,fres);
            sparkle=.48;
        }else if(solid){
            float f0=.32;
            float peak=.69;
            rough=.36;
            if(tag==138){f0=.048;peak=.19;rough=1.0;}
            if(tag==152){f0=.34;peak=.70;rough=.28;tint=vec3(1.0,.78,.39);}
            if(tag==159){f0=.30;peak=.68;rough=.08;}
            if(tag==162){f0=.31;peak=.68;rough=.17;tint=vec3(.94,.80,1.0);}
            if(tag==166){f0=.37;peak=.72;rough=.43;tint=vec3(.88,.89,1.0);}
            vec3 dye=color/max(.003,max(color.r,max(color.g,color.b)));
            tint*=mix(vec3(1),sqrt(max(dye,vec3(0))),tag==159||tag==162?.47:.23);
            refl=min(.82,BLOCK_REFLECTION*mix(f0,peak,fres));
            sparkle=(tag==138?.32:.66)*BLOCK_REFLECTION;
        }else if(glass){
            refl=min(.92,GLASS_REFLECTION*mix(tag==180?.36:.39,.86,fres));
            sparkle=.95*GLASS_REFLECTION;
        }else if(pool){
            refl=mix(mat*1.02,1.0,fres)*sat(mat*3.0);
        }else if(water){
            refl=mix(.083,1.0,fres);
            sparkle=3.7;
        }
        float outside=water?sat((mat-.8)*5.0):max(eye,step(mat,.53));
#ifdef OVERWORLD
        vec3 l=unit(toWorld(shadowLightPosition));
        float highlight=pow(sat(dot(r,l)),water?630.0:mix(320.0,64.0,rough));
        if(glass||solid||ice){
            // The lower hemisphere sees the ground, not a second bright sky.
            vec3 ground=mix(vec3(.016,.024,.04),vec3(.135,.158,.116),daylight);
            env=mix(ground,env,smoothstep(-.18,.19,r.y));
        }
        if(r.y>.0){
            vec4 v=gbufferProjection*vec4(mat3(gbufferModelView)*r,0.0);
            vec2 q=v.xy/max(v.w,.001)*.5+.5;
            if(v.w>.001&&all(lessThan(abs(q-.5),vec2(.5)))){
                vec4 cloud=textureLod(colortex3,q,0.0);
                env=env*(1.0-cloud.a)+cloud.rgb;
            }else if(glass||solid||ice){
                // Project an inexpensive cloud layer along off-screen window reflections.
                float altitude=CLOUD_HEIGHT+18.0-cameraPosition.y-rel.y;
                float reach=clamp(altitude/max(r.y,.01),0.0,1650.0);
                vec3 cell=vec3(cameraPosition.x+rel.x,18.0,cameraPosition.z+rel.z);
                cell.xz+=reach*r.xz+frameTimeCounter*vec2(-1.86,.47);
                cell*=vec3(.01,.019,.01);
                float density=.70*field3(cell)+.30*field3(cell*2.23+31.4);
                float cloud=smoothstep(.41,.71,density+CLOUD_COVER-.48+.13*rainStrength);
                cloud*=smoothstep(.0,.14,r.y)*(1.0-smoothstep(900.0,1650.0,reach))*step(.0,altitude);
                vec3 overcast=mix(vec3(.065,.10,.16),vec3(.92,1.0,1.08),daylight);
                env=mix(env,overcast*(1.0-.51*rainStrength),cloud*.72);
            }else{
                float cloud=smoothstep(.42,.76,field2(3.15*r.xz/(.05+r.y)+cameraPosition.xz*.01-frameTimeCounter*.018));
                env=mix(env,air(vec3(0,0,1)),cloud*.63);
            }
        }
        env*=outside*outside;
#else
        float highlight=0.0;
#endif
        if(water){
            float bottom=length(toView(uv,textureLod(depthtex1,uv,0.0).r));
            float bank=smoothstep(.02,.45,bottom-dist);
            vec2 shift=(mat3(gbufferModelView)*vec3(n.x,0.0,n.z)).xy;
            vec2 q=clamp(uv+shift*(.024*bank*abs(n.y)),vec2(.001),vec2(.999));
            if(bank>.0&&surfaceAt(q).b>.78){
                float nextBottom=length(toView(q,textureLod(depthtex1,q,0.0).r));
                float nextWater=length(toView(q,textureLod(depthtex0,q,0.0).r));
                float valid=smoothstep(.02,.30,nextBottom-nextWater);
                valid*=1.0-smoothstep(.09,.42,abs(nextWater-dist)/max(1.0,dist));
                valid*=1.0-smoothstep(.25,1.6,abs(nextBottom-bottom)/max(1.0,bottom*.24));
                color=mix(color,textureLod(colortex0,q,0.0).rgb,valid*bank);
            }
            refl*=mix(.20,1.0,bank);
            sparkle*=bank;
            if(isEyeInWater==1){
                env=vec3(.014,.138,.176)*waterLight;
                refl=mix(.86,.035,smoothstep(.58,.76,cosI))*mix(.38,1.0,bank);
            }
        }
        bool planar=ice||solid||glass;
        vec3 reflected=reflectScene(p+mat3(gbufferModelView)*n*(ice?.003:(planar?.014:.042)),r,env,rough,ice,planar);
        if(solid){
            // Bound specular energy relative to albedo, especially on dark netherite.
            float cap=tag==166?.16+lum(color)*2.55:.085+lum(color)*2.0;
            float energy=lum(reflected);
            // Soft roll-off retains contrast between bright and dim reflections.
            float excess=max(0.0,energy-cap*.75);
            reflected*=tint*(1.0-excess/(energy+.0001)*excess/(excess+.50*cap));
        }
        if(water&&isEyeInWater==1){
            reflected=mix(env,reflected,mix(.40,1.0,waterLight));
        }
        color=mix(color,reflected,refl);
#ifdef OVERWORLD
        if(isEyeInWater==0&&highlight>.001)
            color+=tint*sunlight(sunDir().y)*highlight*outside*shadeAt(rel,n,outside)*sparkle*sat(mat*5.0);
#endif
    }
    if(isEyeInWater==1){
        vec3 waterFog=mix(vec3(.009,.051,.09),vec3(.027,.284,.355),eye)*waterLight;
        waterFog*=mix(vec3(.82,.83,1.0),vec3(1.0),waterLight);
        vec3 transmission=exp(-vec3(2.1,.91,.72)*dist/WATER_RANGE);
#ifdef CAUSTICS
        if(!sky&&!water&&dist<42.0){
            vec3 w=rel+cameraPosition;
            color*=1.0+.69*lace(w.xz+w.y*.29)*eye*sat(n.y+.32)*waterLight;
        }
#endif
        color=color*transmission+waterFog*(1.0-transmission);
    }else if(isEyeInWater>1){
        color=mix(color,fogColor*fogColor,1.0-exp(-dist*1.6));
    }else{
#ifdef OVERWORLD
        float day=dayAt(sunDir().y);
        float haze=1.0-exp(-dist*(.00145+.005*rainStrength)*exp(-max(.0,ray.y)*1.38));
        if(!sky){
            float veil=max(haze*mix(.21,1.0,eye),smoothstep(.69,1.0,dist/max(far,1.0)));
            color=mix(color,air(ray)*(.24+.76*eye),veil);
        }
#if SHAFT_STEPS > 0
        if(eye>.04&&day>.1&&dist>2.0){
            float len=min(dist,shadowDistance*.78);
            float light=shaftTransmission(uv,len);
            float phase=.22+1.67*pow(sat(dot(ray,sunDir())),8.0);
            color+=sunlight(sunDir().y)*light*(1.0-exp(-len*.008))*phase*eye*day*.20;
        }
#endif
#elif defined NETHER
        if(!sky)color=mix(color,air(ray),max(1.0-exp(-dist*.021),smoothstep(.66,1.0,dist/max(far,1.0))));
        // Sparks rise in fixed world-space planes. Depth rejection keeps them off nearby walls.
        vec3 axis=abs(ray.x)>abs(ray.z)?ray.zyx:ray;
        vec3 origin=abs(ray.x)>abs(ray.z)?cameraPosition.zyx:cameraPosition;
        if(abs(axis.z)>.17){
            float t=frameTimeCounter;
            float dz=sign(axis.z)*6.0;
            float first=floor(origin.z/dz)+1.0;
            for(int i=0;i<3;i++){
                float len=((first+float(i))*dz-origin.z)/axis.z;
                if(len>dist||len>32.0)break;
                vec2 p=(origin.xy+axis.xy*len)*.67+vec2(.26*sin(t*.63+first),-t*.41);
                float id=random2(floor(p)+first+float(i));
                if(id>.78){
                    vec2 q=fract(p)-.18-.64*vec2(fract(id*71.0),fract(id*132.0));
                    q.x*=1.65;
                    float k=dot(q,q)/sq(.012+len*.00155);
                    float fade=smoothstep(1.0,5.0,len)*(1.0-smoothstep(15.0,32.0,len));
                    color+=vec3(1.76,.37,.042)*fade*(exp(-k)+.13*exp(-k*.063))*(.61+.39*sin(id*520.0+t*2.3));
                }
            }
        }
#else
        if(!sky)color=mix(color,air(ray),max(1.0-exp(-dist*.0032),smoothstep(.74,1.0,dist/max(far,1.0))));
#endif
    }
    color*=mix(1.0,exp(-dist*.39),sat(blindness));
    color*=1.0-.86*sat(darknessFactor);
    outColor0=vec4(max(color,vec3(.0)),1);
}
