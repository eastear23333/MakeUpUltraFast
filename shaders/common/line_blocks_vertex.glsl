#include "/lib/config.glsl"

/* Uniforms */

uniform float viewHeight;
uniform float viewWidth;

/* Ins / Outs */

varying vec4 tintColor;

/* Utility functions */

#if AA_TYPE > 1
    #include "/src/taa_offset.glsl"
#endif

#include "/lib/mu_ftransform.glsl"

// MAIN FUNCTION ------------------

void main() {
    tintColor = gl_Color;
    gl_Position = muFtransform();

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
}
