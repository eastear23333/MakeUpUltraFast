vec4 viewSpacePos4D = gl_ModelViewMatrix * gl_Vertex;
fragposition = viewSpacePos4D.xyz;
vec4 position = gbufferModelViewInverse * viewSpacePos4D;
worldposition = position + vec4(cameraPosition.xyz, 0.0);
gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
gl_FogFragCoord = length(viewSpacePos4D.xyz);


// SR: Apply scale BEFORE TAA jitter so jitter magnitude is not affected.
// This maps the full screen [-1,1] NDC to the bottom-left render quadrant.
#if defined(SR_ENABLE) && SR_ENABLE == 1
    #ifndef AFTER_SR
        gl_Position.xy = gl_Position.xy * SR_RENDER_SCALE_FACTOR
                       - (1.0 - SR_RENDER_SCALE_FACTOR) * gl_Position.w;
    #endif
#endif

#if AA_TYPE > 1
    gl_Position.xy += taaOffset * gl_Position.w;
#endif

#if defined SHADOW_CASTING && SHADOW_LOCK > 0 && !defined NETHER
    vWorldPos = position.xyz;
#endif
