#include "/lib/config.glsl"

/* Uniforms */

uniform sampler2D gaux3;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjectionInverse;

/* Ins / Outs */

varying vec2 texcoord;
varying vec4 tintColor;
varying float exposure;

#if AA_TYPE > 0
    #include "/src/taa_offset.glsl"
#endif

// MAIN FUNCTION ------------------

void main() {
    #include "/src/basiccoords_vertex.glsl"
    #include "/src/position_vertex.glsl"

    // SR: In SR mode, exposure is written to the bottom-left render region.
    // Scale the read UV to sample from that region.
    #if defined(SR_ENABLE) && SR_ENABLE == 1 && !defined(AFTER_SR)
        exposure = texture2D(gaux3, vec2(0.5) * SR_RENDER_SCALE_FACTOR).r;
    #else
        exposure = texture2D(gaux3, vec2(0.5)).r;
    #endif

    tintColor = gl_Color;
}
