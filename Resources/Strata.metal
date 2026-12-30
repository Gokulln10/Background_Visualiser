struct RidgeVertex {
    float4 position [[position]];
    float row;
    float3 light;
};

// Adjacent strips share the same ridge. Drawing from back to front hides
// the lines on the far side of each peak without a separate depth pass.
vertex RidgeVertex strataVertex(uint i [[vertex_id]], uint strip [[instance_id]],
                                constant Frame &f [[buffer(0)]], constant float *bands [[buffer(1)]],
                                constant uint2 &grid [[buffer(2)]]) {
    float x = 2.*float(i/2u)/float(grid.x)-1.;
    float row = float(strip+(i&1u))-1.;
    float z = saturate(row/float(grid.y-1u));
    float t = f.view.z;
    float4 s = f.sound, hit = f.accents;
    float note = smoothNote(bands,z,f.motion.x);
    float mids = tanh(.7*s.y+.55*hit.x);
    float high = .55*s.z+.71*hit.y;
    float u = x*clamp(.5*f.view.x/f.view.y,.67,1.12);
    u += .077*sin(6.*z+2.3*u+.79*t)+.035*sin(11.*z-2.*u-.48*t);
    u += (.075+.089*mids)*sin(.4*t+3.*z)+.028*mids*cos(7.*u+t);

    float ridge = .51*bell((u+.41-.47*z)/.224)*bell((z-.29)/.35)
                + .37*bell((u-.46+.29*z)/.245)*bell((z-.54)/.30)
                + .16*bell((u+.01-.26*z)/.105)*bell((z-.17)/.21)
                + .115*bell((u+.56-.17*z)/.175)*bell((z-.64)/.26);
    ridge += .07*sin(9.*u+8.*z-.5+.8*t)*sin(4.*z+1.8*u)+.035*sin(15.*u-7.*z+1.7-.34*t);
    float wave = hit.w*bell(12.*(z-.09-3.4*hit.z));
    float lift = .56+.25*tanh(1.3*s.x)+.3*tanh(s.w)+.07*mids-.15*f.motion.y;
    float y = -.066+.655*z-lift*ridge+.019*sin(12.*u+4.*z-.76*t);
    y -= (.034*note+.033*wave)*(.7+.3*cos(8.*u+t));
    if (y < -.37) y = -.37+.105*tanh((y+.37)/.105);
    // Close the surface against both viewport edges, including at high gain.
    if (row < 0.) y = -.51;
    y += .19*smoothstep(.83,1.,z);

    float reflection = cos(6.*z+4.*u-.6+.29*t);
    float shine = .43+.57*reflection*reflection;
    float glint = bell(5.*sin(5.*u+9.*z-1.6*t));
    float energy = .81+.24*s.x+.29*s.w+.21*s.y+.48*note+.55*wave
                 + high*(.23+.83*glint)-.4*f.motion.y;
    float3 dye = ramp(f,.54+.27*sin(4.*u+5.*z+.28*t)+.24*note);
    RidgeVertex out;
    out.position = float4(x,-2.*y,0.,1.);
    out.row = row;
    out.light = (.12+dye)*shine*energy*smoothstep(-.1,.24,z)*(1.-smoothstep(.66,1.19,z));
    return out;
}

fragment float4 strataContour(RidgeVertex in [[stage_in]], constant Frame &f [[buffer(0)]]) {
    float2 p = in.position.xy/f.view.xy-.5;
    float2 slope = float2(dfdx(in.row),dfdy(in.row));
    float rate = max(.0001,length(slope));
    // Measure width normal to the line. Fade to average coverage where
    // several contours converge within a single pixel.
    float width = max(.59,.00086*f.view.y);
    float distance = abs(fract(in.row+.5)-.5)/rate;
    float stroke = bell(distance/width);
    stroke = mix(stroke,.48,smoothstep(.29,.61,rate*width));
    float halo = .14*bell(distance/(.005*f.view.y));
    float shade = .58+.42*bell(1.25*(-slope.x/rate-.26));
    float3 col = in.light*(.022+halo+1.61*stroke)*shade;
    col *= 1.-.67*saturate(2.51*p.x*p.x+1.2*p.y*p.y);
    if (in.row < 0.) {
        col = float3(.005,.007,.013)+.14*f.b.rgb*bell(2.4*(p.x+.1))*bell(3.*(p.y+.05));
    }
    return float4(pow(1.-exp(-col),float3(.85))+.012*(hash(in.position.xy)-.5),1.);
}
