// Draws the glass. The optical formula comes from Glisse (MIT license, Copyright (c) 2026 Kelvin Zhang).
//
// A piece of glass is flat in the middle, and it bends down to its edge. Thus the edge moves the picture
// behind it, and it moves red light farther than blue light.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

constexpr sampler SMOOTH(filter::linear, mip_filter::linear, address::clamp_to_edge);

// ---------- the shape ----------
// A corner is the curve x^power + y^power = 1. The power is 2 for a circle, 4 for a squircle and 1 for a straight cut.
constant float CUT = 1.0;
constant float ROUND = 2.0;

// The way that the curve faces at one of its points.
static float2 find_facing(float2 at, float power) {
    return normalize(pow(at / max(at.x, at.y), power - 1.0));
}

// The point of the curve that is in line with `at` and the middle.
static float2 reach_curve(float2 at, float power) {
    float2 share = at / max(at.x, at.y);
    return share / pow(pow(share.x, power) + pow(share.y, power), 1.0 / power);
}

// How far a point is outside the edge. `corner` is how far it is past the middle of its nearest corner.
static float measure_curve(float2 corner, float radius, float power) {
    bool is_beside_corner = min(corner.x, corner.y) <= 0.0;
    if (power == ROUND || is_beside_corner) return length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - radius;
    float2 at = corner / radius;
    float2 near = reach_curve(at, power);
    // There is no formula for the distance to this curve. A few steps along it find the nearest point.
    for (int round = 0; round < 6; round++) {
        float2 along = find_facing(near, power).yx * float2(-1.0, 1.0);
        near = reach_curve(max(near + along * dot(at - near, along), 1e-6), power);
    }
    return sign(dot(at - near, find_facing(near, power))) * distance(at, near) * radius;
}

struct Edge {
    float gap;  // the distance outside the edge. It is below 0 inside the glass
    float2 way; // the way out to the nearest edge. It turns smoothly around each corner
};

static float2 find_side(float2 corner) {
    return corner.x > corner.y ? float2(1.0, 0.0) : float2(0.0, 1.0);
}

// Each edge of a cut corner is straight, and the nearest one bends the light. The bends meet in sharp lines, as on cut glass.
static Edge find_cut_edge(float2 corner, float radius) {
    float side_gap = max(corner.x, corner.y) - radius;
    float cut_gap = (corner.x + corner.y - radius) * M_SQRT1_2_F;
    if (cut_gap > side_gap) return {cut_gap, float2(M_SQRT1_2_F)};
    return {side_gap, find_side(corner)};
}

// `turn` is the size of the corner that the bend goes around. It can be larger than the radius.
static Edge find_curved_edge(float2 corner, float radius, float turn, float power) {
    float2 past = corner - radius + turn;
    bool is_in_corner = min(past.x, past.y) > 0.0;
    return {measure_curve(corner, radius, power), is_in_corner ? find_facing(past, power) : find_side(past)};
}

// `from` is the way from the middle of the glass.
static Edge find_edge(float2 from, float2 size, float radius, float turn, float power) {
    float2 corner = abs(from) - size * 0.5 + radius;
    Edge edge = power == CUT ? find_cut_edge(corner, radius) : find_curved_edge(corner, radius, turn, power);
    return {edge.gap, edge.way * sign(from)};
}

// The share of the full bend: 1 at the edge, and 0 from `depth` inwards.
static float find_slope(float gap, float depth) {
    float inside = clamp(-gap / max(depth, 0.001), 0.0, 1.0);
    return 1.0 - sqrt((2.0 - inside) * inside);
}

// ---------- the rim ----------
// The polished edge catches the light as a thin line. Lengths are in points.

constant float RIM_WIDTH = 1.22;
constant float GLOW_REACH = 7.0;

// The light on the top edge and the bottom edge of a control, with a soft glow inside it.
static float light_ends(Edge edge) {
    float inside = max(-edge.gap, 0.0);
    float line = 1.0 - pow(min(inside / RIM_WIDTH, 1.0), 1.5);
    float glow = 0.31 * exp(-inside / 2.1) * max(1.0 - inside / GLOW_REACH, 0.0);
    return pow(abs(edge.way.y), 3.0) * max(line, glow);
}

// The light around a card. It is brightest at the top left and at the bottom right.
static float light_border(Edge edge) {
    float facing = abs(edge.way.x + edge.way.y);
    float inside = max(-edge.gap, 0.0) / (RIM_WIDTH * sqrt(max(facing, 1.0)));
    return pow(min(facing, 1.0), 1.5) * (1.0 - pow(min(inside, 1.0), 1.5));
}

// The rim lies over the glass. The result has the color times the cover, and the cover.
static float4 add_rim(float4 glass, Edge edge, float shine, float is_card) {
    float light = shine * (is_card > 0.5 ? light_border(edge) : light_ends(edge));
    return glass * (1.0 - light) + light;
}

// The part of a pixel that the glass covers. `density` is the number of pixels for each point.
static float find_cover(Edge edge, float density) {
    return clamp(0.5 - edge.gap * density, 0.0, 1.0);
}

// ---------- glass in front of the room ----------
// The layout agrees with GlassSetup in Swift. Lengths are in points.

struct GlassSetup {
    float4 tint;
    float2 size;
    float2 origin; // the place of the glass in the room
    float2 scale;  // the size on the screen / the size of the glass. It changes while the glass grows
    float2 room_size;
    float radius;
    float power;
    float depth;   // width of the bent edge
    float bend;    // how far the edge moves the picture
    float split;   // the difference between the bend of red light and of blue light
    float frost;   // blur
    float gain;    // share of the light that goes through
    float shine;
    float is_card;
    float density;
};

struct GlassSpot {
    float4 position [[position]];
    float2 spot;
};

vertex GlassSpot glass_vertex(uint vertex_id [[vertex_id]], constant GlassSetup &glass [[buffer(0)]]) {
    float2 share = float2(vertex_id == 1 ? 2.0 : 0.0, vertex_id == 2 ? 2.0 : 0.0);
    return {float4(share.x * 2.0 - 1.0, 1.0 - share.y * 2.0, 0.0, 1.0), share * glass.size};
}

// Nine readings of a sharper copy are softer than one reading of a small copy. The eye sees no blocks.
static float3 see_room(texture2d<float> picture, float2 place, float blur) {
    if (blur < 0.5) return picture.sample(SMOOTH, place, level(blur)).rgb;
    float finer = max(blur - 1.0, 0.0);
    float2 near = exp2(finer) / float2(picture.get_width(), picture.get_height());
    float3 sum = picture.sample(SMOOTH, place, level(finer)).rgb * 4.0;
    sum += picture.sample(SMOOTH, place + float2(near.x, 0.0), level(finer)).rgb * 2.0;
    sum += picture.sample(SMOOTH, place - float2(near.x, 0.0), level(finer)).rgb * 2.0;
    sum += picture.sample(SMOOTH, place + float2(0.0, near.y), level(finer)).rgb * 2.0;
    sum += picture.sample(SMOOTH, place - float2(0.0, near.y), level(finer)).rgb * 2.0;
    sum += picture.sample(SMOOTH, place + near, level(finer)).rgb;
    sum += picture.sample(SMOOTH, place - near, level(finer)).rgb;
    sum += picture.sample(SMOOTH, place + float2(near.x, -near.y), level(finer)).rgb;
    sum += picture.sample(SMOOTH, place + float2(-near.x, near.y), level(finer)).rgb;
    return sum / 16.0;
}

// Reads the picture along the bend: red at the far end, green in the middle and blue at the near end.
constant int COLOR_STEPS = 7;
constant float3 COLOR_WEIGHTS[COLOR_STEPS] = {
    {3.0, 0.0, 0.0}, {2.0, 1.0, 0.0}, {1.0, 2.0, 0.0}, {0.0, 3.0, 0.0}, {0.0, 2.0, 1.0}, {0.0, 1.0, 2.0}, {0.0, 0.0, 3.0}};
constant float3 COLOR_TOTALS = float3(6.0, 9.0, 6.0);

static float3 split_colors(texture2d<float> picture, float2 place, float2 spread, float blur) {
    float3 sum = float3(0.0);
    for (int id = 0; id < COLOR_STEPS; id++) {
        float2 shift = spread * (1.0 - float(id) / 3.0);
        sum += see_room(picture, place + shift, blur) * COLOR_WEIGHTS[id];
    }
    return sum / COLOR_TOTALS;
}

fragment float4 glass_fragment(GlassSpot in [[stage_in]],
                               constant GlassSetup &glass [[buffer(0)]],
                               texture2d<float> picture [[texture(0)]]) {
    float turn = min(max(glass.radius, glass.depth), min(glass.size.x, glass.size.y) * 0.5);
    Edge edge = find_edge(in.spot - glass.size * 0.5, glass.size, glass.radius, turn, glass.power);
    float2 pull = edge.way * (glass.bend * find_slope(edge.gap, glass.depth));
    float2 room_point = glass.origin + (in.spot - pull) * glass.scale;
    float2 spread = pull * glass.split * glass.scale;

    // The colors run into each other, or the eye sees seven pictures.
    float texels = float(picture.get_width()) / glass.room_size.x;
    float blur = max(1.25 * 2.0 * glass.frost, length(spread) / 3.0) * texels;
    float level_id = log2(max(blur, 1.0));
    bool is_sharp = length(spread) * texels < 0.2;
    float2 place = room_point / glass.room_size;
    float3 seen = is_sharp ? see_room(picture, place, level_id) : split_colors(picture, place, spread / glass.room_size, level_id);

    float4 color = float4(mix(min(seen * glass.gain, 1.0), glass.tint.rgb, glass.tint.a), 1.0);
    return add_rim(color, edge, glass.shine, glass.is_card) * find_cover(edge, glass.density);
}

// ---------- glass inside glass ----------
// Glass on a card does not bend the light a second time. It is one light layer, with a rim of its own.

[[ stitchable ]] half4 draw_layer(float2 position, float4 bounds, half4 tint, float radius, float power, float shine, float density) {
    float turn = max(radius, 0.001);
    Edge edge = find_edge(position - bounds.xy - bounds.zw * 0.5, bounds.zw, radius, turn, power);
    float4 color = float4(float3(tint.rgb), tint.a);
    return half4(add_rim(color, edge, shine, 0.0) * find_cover(edge, density));
}

// ---------- the lens of a thumb ----------
// While you hold a thumb, it is clear glass. It bends what the control draws below it.

[[ stitchable ]] half4 bend_layer(float2 position, SwiftUI::Layer layer, float4 thumb, float power, float bend, float split, float lift) {
    float2 from = position - thumb.xy - thumb.zw * 0.5;
    float radius = min(thumb.z, thumb.w) * 0.5;
    Edge edge = find_edge(from, thumb.zw, radius, radius, power);
    if (edge.gap > 0.0) return layer.sample(position);
    float2 pull = edge.way * (bend * lift * find_slope(edge.gap, radius));
    half4 red = layer.sample(position - pull * (1.0 + split));
    half4 green = layer.sample(position - pull);
    half4 blue = layer.sample(position - pull * (1.0 - split));
    return half4(red.r, green.g, blue.b, (red.a + green.a + blue.a) / 3.0);
}
