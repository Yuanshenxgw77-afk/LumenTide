// Reflections use the opaque depth copy, so a ray cannot hit its own water surface.
vec4 surfaceAt(vec2 st){
    ivec2 sz=textureSize(colortex2,0);
    return texelFetch(colortex2,clamp(ivec2(st*vec2(sz)),ivec2(0),sz-1),0);
}
vec3 reflectScene(vec3 p,vec3 dir,vec3 env,float roughness,bool ice,bool planar){
#if REFLECT_STEPS > 0
    vec3 v=mat3(gbufferModelView)*dir;
    // Rays pointing directly back at the player have no reliable depth history.
    float facing=planar?1.0-smoothstep(.90,.9998,v.z):1.0-smoothstep(.31,.81,v.z);
    if(facing<.005)return env;
    float start=.098+length(p)*.006;
    float t=ice?start*.085:start, prev=.0;
    float span=1.0+(ice?4.9:3.75)/float(REFLECT_STEPS);
    bool front=ice;
    int count=REFLECT_STEPS+(ice?1:0);
    for(int i=0;i<count;i++){
        vec3 ray=p+v*t;
        if(ray.z>-.08)break;
        vec4 h=gbufferProjection*vec4(ray,1);
        vec2 st=h.xy/h.w*.5+.5;
        vec2 bound=min(st,1.0-st);
        if(min(bound.x,bound.y)<.001)break;
        float z=textureLod(depthtex1,st,0.0).r;
        float gap=toView(st,z).z-ray.z;
        // The extra contact probe can still project into the originating pixel.
        // Never treat a co-oriented ice face as the object reflected by itself.
        if(ice&&gap>.0){
            vec4 candidate=surfaceAt(st);
            if(abs(candidate.b*255.0-173.0)<.5&&dot(round(decodeN(candidate.rg)),dir)>=0.0)gap=-.001;
        }
        if(front&&gap>.0&&gap<.14+(t-prev)*1.32&&z<1.0){
            for(int j=0;j<(ice?6:4);j++){
                float m=.5*(prev+t);
                vec3 mid=p+v*m;
                vec4 mp=gbufferProjection*vec4(mid,1);
                vec2 u=mp.xy/mp.w*.5+.5;
                if(toView(u,textureLod(depthtex1,u,0.0).r).z>mid.z){
                    t=m;st=u;
                }else prev=m;
            }
            float hitZ=textureLod(depthtex1,st,0.0).r;
            vec3 hit=toView(st,hitZ);
            float miss=abs(hit.z-(p.z+v.z*t));
            float tol=.055+.008*abs(hit.z)+1.3*(t-prev);
            if(miss>tol||length(hit-p)<start*(ice?.025:1.08))return env;
            vec4 tag=surfaceAt(st);
            if(abs(tag.b*255.0-2.0)<.5)return env;
            // For rays returning towards the camera, reject backfaces and silhouettes
            // that jump through the ray without actually crossing its depth.
            if(planar&&v.z>.31){
                if(tag.a<.5||tag.b>.69||dot(decodeN(tag.rg),dir)>-.025)return env;
                if(miss>.024+.004*abs(hit.z)+1.1*(t-prev))return env;
            }
            float confidence=facing*smoothstep(.004,.085,min(bound.x,bound.y));
            confidence*=1.0-smoothstep(.28*tol,tol,miss);
            confidence*=ice?smoothstep(.02,.12,t/start):smoothstep(.8,2.0,t/start);
            vec3 sampleColor=textureLod(colortex0,st,0.0).rgb;
            if(roughness>.01){
                vec2 d=roughness*min(3.0,t*1.85)/vec2(viewWidth,viewHeight);
                sampleColor=(sampleColor*2.0+textureLod(colortex0,st+d,0.0).rgb
                            +textureLod(colortex0,st-d,0.0).rgb)*.25;
            }
            return mix(env,sampleColor,confidence*(ice?1.0:.93));
        }
        front=gap<=0.0;
        prev=t;
        t=(ice&&i==0)?start:t*span+start*12.0/float(REFLECT_STEPS);
    }
#endif
    return env;
}
float occlusion(vec3 p,vec3 n,float seed){
#if AO_SAMPLES > 0
    vec2 dir=vec2(cos(seed*6.283),sin(seed*6.283));
    float radius=clamp(viewHeight*gbufferProjection[1][1]*.38/max(-p.z,.03),2.0,52.0);
    float ao=0.0;
    for(int i=0;i<AO_SAMPLES;i++){
        vec2 q=uv+dir*(radius*(float(i)+.58)/float(AO_SAMPLES))/vec2(viewWidth,viewHeight);
        vec3 delta=toView(q,textureLod(depthtex0,clamp(q,vec2(0),vec2(1)),0.0).r)-p;
        float len=length(delta);
        ao+=max(.0,dot(n,delta)/max(len,.0001)-.12)*(1.0-smoothstep(.12,1.2,len));
        dir=mat2(-.737,.676,-.676,-.737)*dir;
    }
    return max(.58,1.0-ao*1.27/float(AO_SAMPLES));
#else
    return 1.0;
#endif
}
