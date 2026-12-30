float2 eddy(float2 p, float2 centre, float radius, float spin) {
    float2 d = p-centre;
    return centre+turn(d,spin*exp(-dot(d,d)/(radius*radius)));
}

fragment float4 riptide(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                        constant float *bands [[buffer(1)]]) {
    float2 uv = pos.xy/f.view.xy-.5;
    float2 p = uv*f.view.xy/min(f.view.x,f.view.y);
    float t = f.view.z;
    float4 s = f.sound, hit = f.accents;

    // Let the integrated audio clock carry the current through each beat.
    // Short attacks change the width and light of the dye, not its position.
    float2 drift = float2(sin(.28*t),cos(.21*t));
    float tide = .79+.18*sin(.24*t);
    p += float2(.18,-.03)-.105*drift;
    p = eddy(p,float2(-.25,.22)+.09*drift,.69,3.1*tide);
    p = eddy(p,float2(.43,-.052)-.08*drift.yx,.49,-4.3*tide);
    p = eddy(p,float2(-.24,-.16),.37,3.27*tide);
    p = eddy(p,float2(.76,.1),.32,2.24*tide);
    p = eddy(p,float2(.19,.22)+.04*drift,.237,-1.85*tide);

    // Successively finer cross-currents stretch a single dye coordinate.
    float scale = 5.;
    for (int i=0; i<5; ++i) {
        float2 q = p*scale;
        float phase = .33*t+2.2*float(i);
        p += float2(.91*sin(q.y+sin(.89*q.x)+phase),
                    .86*cos(.94*q.x-sin(.8*q.y)+phase+.1*float(i)))/scale;
        scale *= 1.83;
    }
    float m = dot(p,float2(.39,.76))+.062*sin(7.7*p.x+8.9*p.y)+.11*sin(4.1*p.y-2.9*p.x);
    float phase = 9.*m-.54*t;
    float note = smoothNote(bands,.5+.48*sin(phase*.5),f.motion.x);
    float wave = hit.w*bell(6.*sin(.5*phase-8.*hit.z));
    float high = .64*s.z+.8*hit.y;
    float swell = tanh(.65*s.x+.75*s.w)-.52*f.motion.y;
    float fine = 312.*m+2.7*sin(63.*m)-1.2*t;
    float threads = pow(.5+.5*cos(fine),4.)*(1.-smoothstep(1.,3.,fwidth(fine)));

    float pixel = fwidth(m);
    float z = .51+.32*cos(phase+1.45)+.104*sin(15.*m-.72*t)
            + .062*sin(54.*m+1.5-.91*t)*(1.-smoothstep(1.,3.,54.*pixel))
            + .036*sin(97.*m-1.12*t)*(1.-smoothstep(1.,3.,97.*pixel));
    float spread = .055*swell+.024*note;
    float body = smoothstep(.12-spread,.55,z)*(1.-smoothstep(.69,.93+spread,z));
    float3 water = mix(.064*f.a.rgb,f.b.rgb,body*body);
    float3 jade = mix(water,1.26*f.c.rgb,smoothstep(.48,.68,z)*(1.-smoothstep(.7,.88,z))*.72);
    float3 gold = f.d.rgb*float3(1.45,1.24,.76);
    float3 col = mix(jade,gold,bell((z-.70)/(.038+.015*note+.01*swell)));
    col *= .75+.14*cos(107.*m-t)*(1.-smoothstep(1.,3.,107.*pixel))+.36*threads;

    // Average the narrow veins across the pixel footprint at tight bends.
    float width = .008+.005*high;
    float aa = fwidth(z);
    float inv = rsqrt(width*width+.18*aa*aa);
    float veins = bell((z-.22)*inv)+bell((z-.59)*inv)+bell((z-.784)*inv);
    col += gold*veins*width*inv*(.22+.54*threads+.68*high+.46*wave);
    col *= (.26+.97*exp(-2.65*dot(uv,uv)))*(.63+.52*swell+.23*s.y+.29*hit.x+.42*note+.41*wave);
    return float4(pow(1.-exp(-col),float3(.85))+.012*(hash(pos.xy)-.5),1.);
}
