// CRT with Luminance Preservation (Godot 4.x Adaptation)
// Original by Harrison Allen, Public Domain

shader_type canvas_item;

render_mode unshaded;

uniform sampler2D tex: filter_linear;

// В Godot 4 hint_enum работает немного иначе, значения теперь от 0.
// Я сопоставил их с оригинальной логикой.
uniform int mask_type : hint_enum("Dots", "Aperture Grille", "Wide Grille", "Wide Soft Grille", "Slot Mask", "Null") = 0;

uniform float curve : hint_range(0.0, 0.5) = 0.0;
uniform float color_offset : hint_range(-0.5, 0.5) = 0.0;
uniform float mask_brightness : hint_range(0, 1) = 1.0;
uniform float aspect : hint_range(0.5, 1.0) = 0.75;

vec2 warp(vec2 uv, float _aspect, float _curve)
{
    // Centralize coordinates
    uv -= 0.5;

    uv.x /= _aspect;

    // Squared distance from the middle
    float warping = dot(uv, uv) * _curve;

    // Compensate for shrinking
    warping -= _curve * 0.25;

    // Warp the coordinates
    uv /= 1.0 - warping;

    uv.x *= _aspect;

    // Decentralize the coordinates
    uv += 0.5;

    return uv;
}

vec3 linear_to_srgb(vec3 col)
{
    return mix(
        (pow(col, vec3(1.0 / 2.4)) * 1.055) - 0.055,
        col * 12.92,
        lessThan(col, vec3(0.0031318))
    );
}

vec3 srgb_to_linear(vec3 col)
{
    return mix(
        pow((col + 0.055) / 1.055, vec3(2.4)),
        col / 12.92,
        lessThan(col, vec3(0.04045))
    );
}

// Get color from coordinates (returns in linear color)
vec3 sample(vec2 uv)
{
    // Set coordinates to match texture dimensions
    uv *= vec2(textureSize(tex, 0));

    // Vertical coordinate scanline samples
    int y = int(uv.y + 0.5) - 1;

    float x = floor(uv.x);

    // Horizontal coordinates for the left and right texture samples
    float ax = x - 1.0;
    float dx = x + 1.0;

    // Sample the texture at various points
    vec3 upper_a = texelFetch(tex, ivec2(int(ax), y), 0).rgb;
    vec3 upper_b = texelFetch(tex, ivec2(int(x), y), 0).rgb;
    vec3 upper_c = texelFetch(tex, ivec2(int(dx), y), 0).rgb;

    // Adjust the vertical coordinate for the lower scanline
    y += 1;

    // Sample the texture at various points
    vec3 lower_a = texelFetch(tex, ivec2(int(ax), y), 0).rgb;
    vec3 lower_b = texelFetch(tex, ivec2(int(x), y), 0).rgb;
    vec3 lower_c = texelFetch(tex, ivec2(int(dx), y), 0).rgb;

    // Convert every sample to linear color
    upper_a = srgb_to_linear(upper_a);
    upper_b = srgb_to_linear(upper_b);
    upper_c = srgb_to_linear(upper_c);

    lower_a = srgb_to_linear(lower_a);
    lower_b = srgb_to_linear(lower_b);
    lower_c = srgb_to_linear(lower_c);

    // The x coordinates of electron beam offsets
    vec3 beam = vec3(uv.x - 0.5);
    beam.r -= color_offset;
    beam.b += color_offset;

    // Calculate weights
    vec3 weight_a = smoothstep(1, 0, (beam - ax));
    vec3 weight_b = smoothstep(1, 0, abs(beam - x));
    vec3 weight_c = smoothstep(1, 0, (dx - beam));

    vec3 upper_col = (
        upper_a * weight_a +
        upper_b * weight_b +
        upper_c * weight_c
    );

    // Mix samples into the lower scanline color
    vec3 lower_col = (
        lower_a * weight_a +
        lower_b * weight_b +
        lower_c * weight_c
    );

    // Vertical sawtooth wave used to generate scanlines
    // Almost the same as fract(uv.y + 0.5), but prevents a rare visual bug
    float sawtooth = (uv.y + 0.5) - float(y);

    // Smoothstep the sawtooth wave
    sawtooth = smoothstep(0, 1, sawtooth);

    vec3 combined = mix(upper_col, lower_col, sawtooth);

    return combined;
}

// Returns the slotmask pattern in RGB plus a fourth value for avg. brightness
vec4 generate_mask(vec2 fragcoord)
{
    // 0: Dots, 1: Grille, 2: Wide grille, 3: Wide soft grille, 4: Slotmask, 5: Null
    switch (mask_type)
    {
        case 0: // Dots
            const vec3 pattern_dots[] = {vec3(1,0,0), vec3(0,1,0), vec3(0,0,1), vec3(0,0,0)};
            ivec2 icoords = ivec2(fragcoord);
            return vec4(pattern_dots[(icoords.y * 2 + icoords.x) % 4], 0.25);

        case 1: // Grille
            const vec3 pattern_grille[] = {vec3(0,1,0), vec3(1,0,1)};
            return vec4(pattern_grille[int(fragcoord.x) % 2], 0.5);

        case 2: // Wide grille
            const vec3 pattern_wide[] = {vec3(1,0,0), vec3(0,1,0), vec3(0,0,1), vec3(0,0,0)};
            return vec4(pattern_wide[int(fragcoord.x) % 4], 0.25);

        case 3: // Grille wide soft
            const vec3 pattern_soft[] = {
                vec3(1.0,0.125,0.0),
                vec3(0.125,1.0,0.125),
                vec3(0.0,0.125,1.0),
                vec3(0.125,0.0,0.125)};
            return vec4(pattern_soft[int(fragcoord.x) % 4], 0.3125);

        case 4: // Slotmask
            const vec3 pattern_slot[] = {
                vec3(1,0,1), vec3(0,1,0), vec3(1,0,1), vec3(0,1,0),
                vec3(0,0,1), vec3(0,1,0), vec3(1,0,0), vec3(0,0,0),
                vec3(1,0,1), vec3(0,1,0), vec3(1,0,1), vec3(0,1,0),
                vec3(1,0,0), vec3(0,0,0), vec3(0,0,1), vec3(0,1,0)
            };
            ivec2 icoords_slot = ivec2(fragcoord) % 4;
            return vec4(pattern_slot[icoords_slot.y * 4 + icoords_slot.x], 0.375);

        default:
            return vec4(0.5);
    }
}

// Apply phosphor mask/grill
vec3 apply_mask(vec3 linear_color, vec2 fragcoord)
{
    // Get the pattern for the mask. Mask.w equals avg. brightness of the mask
    vec4 mask = generate_mask(fragcoord);

    // Dim the color if brightness is reduced to preserve mask details
    linear_color *= mix(mask.w, 1.0, mask_brightness);

    // How bright the color needs to be to maintain 100% brightness while masked
    vec3 target_color = linear_color / mask.w;

    // Target color limited to the 0 to 1 range.
    vec3 primary_col = clamp(target_color, 0.0, 1.0);

    // Calculate how bright the secondary subpixels will need to be
    vec3 secondary = target_color - primary_col;
    secondary /= 1.0 / mask.w - 1.0;

    primary_col *= mask.rgb;

    // Add the secondary subpixels
    primary_col += secondary * (1.0 - mask.rgb);

    return primary_col;
}

void fragment()
{
    // Warp UV coordinates
    vec2 warped_coords = warp(UV, aspect, curve);

    // Sample color
    vec3 col = sample(warped_coords);

    // Apply phosphor mask
    col = apply_mask(col, FRAGCOORD.xy);

    // Convert back to srgb
    col = linear_to_srgb(col);

    COLOR.rgb = col;
}