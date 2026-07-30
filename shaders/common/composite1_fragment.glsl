#include "/lib/config.glsl"
#include "/lib/sr_ndc.glsl"

#ifdef DOF
    const bool colortex1MipmapEnabled = true;
#endif

#ifdef BLOOM
    const bool colortex0MipmapEnabled = true;
#endif

/* Uniforms */

uniform sampler2D colortex1;
uniform sampler2D colortex0;
uniform float aspectRatioInverse;

#ifdef DOF
    uniform float centerDepthSmooth;
    uniform float pixelSizeX;
    uniform float pixelSizeY;
    uniform float viewWidth;
    uniform float viewHeight;
    uniform float fovYInverse;
#endif

#ifdef BLOOM
    uniform float softLod;
#endif

// SR: Motion vector generation uniforms
#if defined(SR_ENABLE) && SR_ENABLE == 1
    uniform sampler2D depthtex0;
    uniform mat4 gbufferProjectionInverse;
    uniform mat4 gbufferModelViewInverse;
    uniform mat4 gbufferPreviousProjection;
    uniform mat4 gbufferPreviousModelView;
    uniform vec3 cameraPosition;
    uniform vec3 previousCameraPosition;
#endif

/* Ins / Outs */

varying vec2 texcoord;

#ifdef BLOOM
    #include "/lib/bloom.glsl"
#endif

/* Utility functions */

#if defined BLOOM || defined DOF
    #include "/lib/dither.glsl"
#endif

#ifdef DOF
    #include "/lib/blur.glsl"
#endif

// MAIN FUNCTION ------------------

void main() {
    vec4 blockColor = texture2DLod(colortex1, texcoord, 0);

    #if defined BLOOM || defined DOF
        #if AA_TYPE > 0
            float dither = shiftedSemiblue(gl_FragCoord.xy);
        #else
            float dither = semiblue(gl_FragCoord.xy);
        #endif
    #endif

    #ifdef DOF
        blockColor.rgb = noisedBlur(blockColor, colortex1, texcoord, DOF_STRENGTH, dither);
    #endif

    #ifdef BLOOM
        vec3 bloom = mipmap_bloom(colortex0, texcoord, dither);
        blockColor.rgb += bloom;
    #endif

    blockColor = clamp(blockColor, vec4(0.0), vec4(vec3(50.0), 1.0));

    // SR: Generate motion vectors and write to colortex2
    // MV = previousUV - currentUV (in render UV space [0,1])
    // motion_jittered: false -> no jitter subtraction needed (SR mod provides jitter)
    #if defined(SR_ENABLE) && SR_ENABLE == 1
        // Convert texcoord (scaled to [0, scale] by SRScaleUV) to render UV [0, 1]
        vec2 currentUV = SRConvertToRenderUV(texcoord);

        // Read depth from depthtex0 (matches color buffer, includes entities)
        float depth = texture2DLod(depthtex0, texcoord, 0).r;

        vec2 motionVector;
        if (depth < 0.56) {
            // Sky / no-depth pixels: zero motion
            motionVector = vec2(0.0);
        } else {
            // Convert render UV to NDC [-1, 1] for reprojection
            vec2 ndc = currentUV * 2.0 - 1.0;

            // Unproject current screen position to view space
            vec3 curr_view_pos = vec3(
                vec2(gbufferProjectionInverse[0].x, gbufferProjectionInverse[1].y) * ndc
                    + gbufferProjectionInverse[3].xy,
                gbufferProjectionInverse[3].z
            );
            curr_view_pos /= (gbufferProjectionInverse[2].w * (depth * 2.0 - 1.0)
                            + gbufferProjectionInverse[3].w);

            // View space -> world (feet player) space
            vec3 curr_feet_player_pos = mat3(gbufferModelViewInverse) * curr_view_pos
                                      + gbufferModelViewInverse[3].xyz;

            // Apply camera translation delta
            vec3 prev_feet_player_pos = curr_feet_player_pos + cameraPosition - previousCameraPosition;

            // World space -> previous view space
            vec3 prev_view_pos = mat3(gbufferPreviousModelView) * prev_feet_player_pos
                               + gbufferPreviousModelView[3].xyz;

            // Project to previous NDC and convert to UV
            vec2 prev_ndc = vec2(
                gbufferPreviousProjection[0].x * prev_view_pos.x + gbufferPreviousProjection[3].x,
                gbufferPreviousProjection[1].y * prev_view_pos.y + gbufferPreviousProjection[3].y
            ) / -prev_view_pos.z;

            vec2 previousUV = prev_ndc * 0.5 + 0.5;

            // MV = previous - current (render UV space, no jitter)
            motionVector = previousUV - currentUV;
        }

        /* DRAWBUFFERS:12 */
        gl_FragData[0] = blockColor;                              // colortex1 (color)
        gl_FragData[1] = vec4(motionVector, 0.0, 0.0);            // colortex2 (motion vectors)
    #else
        /* DRAWBUFFERS:1 */
        gl_FragData[0] = blockColor;
    #endif
}
