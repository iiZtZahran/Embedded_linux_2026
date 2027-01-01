#version 440

// Turns the light map tiles into a dark map: inverts the lightness and keeps
// the hue, so that water stays blue and parks stay green.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec4 color = texture(source, qt_TexCoord0);
    float high = max(color.r, max(color.g, color.b));
    float low = min(color.r, min(color.g, color.b));
    vec3 inverted = color.rgb + vec3(1.0 - high - low);

    // Softer colours, and a slight blue as in the rest of the interface.
    float grey = (high + low) * -0.5 + 1.0;
    vec3 night = mix(vec3(grey), inverted, 0.6) * vec3(0.82, 0.87, 0.95)
               + vec3(0.045, 0.055, 0.075);

    // White roads would become darker than the ground. Make them lighter.
    night = mix(night, vec3(0.27, 0.30, 0.36), smoothstep(0.92, 0.98, low));
    fragColor = vec4(night, 1.0) * color.a * qt_Opacity;
}
