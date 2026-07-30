position = gbufferModelViewInverse * gl_ModelViewMatrix * gl_Vertex;

if(dhMaterialId == DH_BLOCK_WATER) {  // Water
    position.y -= 0.125;
}

gl_Position = dhProjection * gbufferModelView * position;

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

// Fog intensity calculation
#if (VOL_LIGHT == 1 && !defined NETHER) || (VOL_LIGHT == 2 && defined SHADOW_CASTING && !defined NETHER)
    float fogDensityCoeff = FOG_DENSITY * FOG_ADJUST;
#else
    float fogDensityCoeff = dayBlendFloat(
        FOG_SUNSET,
        FOG_DAY,
        FOG_NIGHT
    ) * FOG_ADJUST;
#endif

gl_FogFragCoord = length(position.xyz);
