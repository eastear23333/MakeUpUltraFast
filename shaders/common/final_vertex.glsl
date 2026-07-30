#include "/lib/config.glsl"

/* Color utils */

#ifdef THE_END
    #include "/lib/color_utils_end.glsl"
#elif defined NETHER
    #include "/lib/color_utils_nether.glsl"
#else
    #include "/lib/color_utils.glsl"
#endif

/* Uniforms */

uniform sampler2D gaux3;

/* Ins / Outs */

varying vec2 texcoord;
varying float exposure;

#include "/lib/luma.glsl"

void main() {
    gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
    texcoord = gl_MultiTexCoord0.xy;

    // SR: The composite pass (BEFORE SR trigger) writes exposure to gaux3 in the
    // bottom-left render region only. Scale the read UV to sample from that region.
    // The final pass itself is AFTER SR and operates on full-resolution data.
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        exposure = texture2D(gaux3, vec2(0.5) * SR_RENDER_SCALE_FACTOR).r;
    #else
        exposure = texture2D(gaux3, vec2(0.5)).r;
    #endif
}
