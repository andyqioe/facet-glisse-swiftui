// Draws the room: the light, the wall, the plinth, the crystal, and then the screen colors.
// All places are in points, from the top left corner. The wall is at z = 0.

#include <metal_stdlib>
using namespace metal;

// The layouts below agree with the types of the same name in Swift. A list is always the last member.

struct LightVertex {
    float2 red_point;
    float2 blue_point;
    float2 shift;
    float cover; // 0 at the outer ring, 1 at the edge ring, 2 in the core
    float strength;
    float rim;
};

struct LightSetup {
    float2 receiver_size;
    float color_count;
    float4 tints[8];
};

struct FaceVertex {
    float3 corner;
    float3 tone;
    float2 place; // the position on the top, or below 0 on the other faces
};

struct RoomSetup {
    float4 box; // the part of the room that the crystal covers: left, top, right, bottom
    float3 wall_cool;
    float3 wall_warm;
    float3 wall_lit;
    float3 sun;
    float3 eye;
    float3 center;
    float2 room_size;
    float unit;        // height of the crystal
    float shelf_level; // y of the plinth top
    float power;       // brightness of the lamp
    float exposure;
    float density;     // pixels for each point
    float glass_index;
    float fire;
    int plane_count;
    float4 planes[32]; // the facets of the crystal: normal, offset
};

constexpr sampler SMOOTH(filter::linear, mip_filter::linear, address::clamp_to_edge);
constexpr sampler TILED(filter::linear, address::repeat);

static float4 place_on_screen(float2 spot, float2 size) {
    float2 clip = spot / size * 2.0 - 1.0;
    return float4(clip.x, -clip.y, 0.0, 1.0);
}

// ---------- the light ----------

struct LightSpot {
    float4 position [[position]];
    float3 light;
    float cover;
    float rim;
};

// Draws one patch of light. Each instance is one color of the spectrum.
vertex LightSpot light_vertex(uint vertex_id [[vertex_id]],
                              uint color_id [[instance_id]],
                              const device LightVertex *vertices [[buffer(0)]],
                              constant LightSetup &setup [[buffer(1)]]) {
    LightVertex corner = vertices[vertex_id];
    float spread = (float(color_id) + 0.5) / setup.color_count;
    float2 spot = mix(corner.red_point, corner.blue_point, spread) + corner.shift;
    return {place_on_screen(spot, setup.receiver_size), setup.tints[color_id].rgb * corner.strength, corner.cover, corner.rim};
}

constant float MAX_LIGHT = 4.0;
constant uint EXPONENT_BITS = 0x7F800000u;

// False for infinity and for a value that is not a number. A compiler cannot remove this test.
static bool is_finite(float value) {
    return (as_type<uint>(value) & EXPONENT_BITS) != EXPONENT_BITS;
}

fragment float4 light_fragment(LightSpot in [[stage_in]]) {
    float cover = smoothstep(0.0, 1.0, in.cover);
    float rim = 1.0 + in.rim * (1.0 - smoothstep(1.0, 2.0, in.cover));
    float3 glow = in.light * cover * rim;
    // A GPU can calculate bad values in a very thin triangle. One bad pixel makes a black square in the soft glow.
    if (!is_finite(glow.r + glow.g + glow.b)) discard_fragment();
    return float4(clamp(glow, 0.0, MAX_LIGHT), 0.0);
}

// ---------- the wall ----------

struct FillSpot {
    float4 position [[position]];
    float2 spot;
};

// One triangle that covers the full target.
vertex FillSpot fill_vertex(uint vertex_id [[vertex_id]], constant RoomSetup &room [[buffer(0)]]) {
    float2 spot = float2(vertex_id == 1 ? 2.0 : 0.0, vertex_id == 2 ? 2.0 : 0.0) * room.room_size;
    return {place_on_screen(spot, room.room_size), spot};
}

// Light that goes around the room before it gets to the wall. It has no sharp edges.
static float3 find_glow(texture2d<float> light_map, float2 place) {
    float3 near = light_map.sample(SMOOTH, place, level(4.5)).rgb;
    float3 far = light_map.sample(SMOOTH, place, level(6.0)).rgb;
    return near * 0.05 + far * 0.10;
}

// The painted wall. The light map adds the shards.
fragment float4 wall_fragment(FillSpot in [[stage_in]],
                              constant RoomSetup &room [[buffer(0)]],
                              texture2d<float> light_map [[texture(0)]],
                              texture2d<float> paint [[texture(1)]]) {
    float2 place = in.spot / room.room_size;
    float3 light = light_map.sample(SMOOTH, place, level(0.0)).rgb;
    float3 grain = paint.sample(TILED, in.spot / float(paint.get_width())).rgb * 2.0 - 1.0;
    float relief = dot(grain.xy, -normalize(room.sun.xy));
    float drift = 0.5 + 0.5 * sin(in.spot.x * 0.0021 - in.spot.y * 0.0013 - 0.9);
    float3 shade = mix(room.wall_cool, room.wall_warm, drift) * (1.0 + relief * 0.05 + grain.z * 0.03);
    float3 energy = (light * (1.0 + relief * 0.24) + find_glow(light_map, place)) * room.exposure;
    return float4(shade + (room.wall_lit - shade) * (1.0 - exp(-energy)), 1.0);
}

// ---------- the plinth ----------

struct PlinthSpot {
    float4 position [[position]];
    float3 tone;
    float2 place;
};

// Projects the plinth faces through the eye onto the plane of the wall.
vertex PlinthSpot plinth_vertex(uint vertex_id [[vertex_id]],
                                const device FaceVertex *vertices [[buffer(0)]],
                                constant RoomSetup &room [[buffer(1)]]) {
    FaceVertex corner = vertices[vertex_id];
    float depth = (room.eye.z - corner.corner.z) / room.eye.z;
    float2 spot = room.eye.xy + (corner.corner.xy - room.eye.xy) / depth;
    return {place_on_screen(spot, room.room_size) * float4(depth, depth, 1.0, depth), corner.tone, corner.place};
}

// The patches, and the light that goes around between the crystal and the top.
static float3 find_top_light(texture2d<float> top_light, float2 place) {
    float3 near = top_light.sample(SMOOTH, place, level(4.0)).rgb;
    float3 far = top_light.sample(SMOOTH, place, level(5.5)).rgb;
    return top_light.sample(SMOOTH, place, level(0.0)).rgb + near * 0.14 + far * 0.30;
}

// The top has a light map of its own, because the crystal stands on it.
fragment float4 plinth_fragment(PlinthSpot in [[stage_in]],
                                constant RoomSetup &room [[buffer(0)]],
                                texture2d<float> top_light [[texture(0)]]) {
    bool is_top = in.place.x >= 0.0;
    float3 energy = is_top ? find_top_light(top_light, in.place) * room.exposure : float3(0.0);
    return float4(in.tone + (room.wall_lit - in.tone) * (1.0 - exp(-energy)), 1.0);
}

// ---------- the crystal ----------
// Follows the light back from the eye through the crystal, one ray for each sample.
// The planes are the crystal. A ray is inside between the last way in and the first way out.

constant int MAX_BOUNCES = 7;
constant float FAR = 1e6;
// The crystal sees the wall and the plinth to these distances. Farther away, it sees the room.
constant float WALL_RANGE = 4.2;  // crystal heights
constant float SHELF_RANGE = 2.1; // crystal heights
constant float DARK_RANGE = 0.5;  // crystal heights. It is not more than COPY_MARGIN in renderer.swift.
constant float3 LUMA = float3(0.2126, 0.7152, 0.0722);
constant float POLISH = 0.8; // radius of the facet edges
constant int SAMPLE_COUNT = 4;
constant float2 SAMPLES[SAMPLE_COUNT] = {{-0.125, -0.375}, {0.375, -0.125}, {0.125, 0.375}, {-0.375, 0.125}};

struct Hit {
    float range;
    int plane_id;
};

static Hit find_exit(constant RoomSetup &room, float3 origin, float3 direction, int skip) {
    Hit hit = {FAR, 0};
    for (int id = 0; id < room.plane_count; id++) {
        float slope = dot(room.planes[id].xyz, direction);
        if (slope < 1e-5 || id == skip) continue;
        float range = (room.planes[id].w - dot(room.planes[id].xyz, origin)) / slope;
        if (range < hit.range) hit = {range, id};
    }
    return hit;
}

static Hit find_entry(constant RoomSetup &room, float3 origin, float3 direction) {
    Hit hit = {-FAR, 0};
    for (int id = 0; id < room.plane_count; id++) {
        float slope = dot(room.planes[id].xyz, direction);
        if (slope > -1e-5) continue;
        float range = (room.planes[id].w - dot(room.planes[id].xyz, origin)) / slope;
        if (range > hit.range) hit = {range, id};
    }
    return hit;
}

// Real facet edges are a little round. They catch the light as thin bright lines.
static float3 find_normal(constant RoomSetup &room, float3 point, int plane_id) {
    float3 normal = room.planes[plane_id].xyz;
    float3 neighbor = normal;
    float nearest = FAR;
    for (int id = 0; id < room.plane_count; id++) {
        if (id == plane_id) continue;
        float turn = dot(room.planes[id].xyz, normal);
        float gap = (room.planes[id].w - dot(room.planes[id].xyz, point)) / sqrt(max(1.0 - turn * turn, 1e-4));
        if (gap > nearest) continue;
        nearest = gap;
        neighbor = room.planes[id].xyz;
    }
    return normalize(mix(normal, neighbor, 0.5 * (1.0 - smoothstep(0.0, POLISH, nearest))));
}

// The bright window that the lamp stands behind.
static float3 see_window(constant RoomSetup &room, float3 direction) {
    float3 facing = -room.sun;
    float3 across = normalize(cross(float3(0.0, 1.0, 0.0), facing));
    float3 along = cross(facing, across);
    float ahead = dot(direction, facing);
    float2 place = float2(dot(direction, across), dot(direction, along)) / max(ahead, 1e-3);
    float2 pane = 1.0 - smoothstep(float2(0.56, 0.80), float2(0.62, 0.86), abs(place));
    float2 bars = smoothstep(float2(0.012), float2(0.035), abs(float2(place.x, abs(place.y) - 0.27)));
    float window = pane.x * pane.y * bars.x * bars.y * step(0.0, ahead);
    float disc = smoothstep(0.9965, 0.9995, ahead);
    float halo = pow(max(ahead, 0.0), 6.0);
    return float3(0.88, 0.97, 1.0) * (window * 3.4 + halo * 0.5) + float3(1.0, 0.97, 0.9) * disc * 40.0;
}

// What a ray sees when it goes away from the wall: a dim warm room and one bright window.
static float3 see_room(constant RoomSetup &room, float3 direction) {
    float height = -direction.y;
    float3 floor_tone = float3(0.022, 0.014, 0.008);
    float3 side_tone = float3(0.30, 0.205, 0.135) * smoothstep(-0.9, 0.3, height);
    float3 roof_tone = float3(0.115, 0.09, 0.066);
    float3 seen = mix(floor_tone, side_tone, smoothstep(-0.34, -0.30, height));
    seen = mix(seen, roof_tone, smoothstep(0.50, 0.54, height));
    seen *= 0.45 + 0.85 * smoothstep(-0.7, 0.9, direction.x);
    float door = (1.0 - smoothstep(0.15, 0.17, abs(direction.x + 0.42))) * (1.0 - smoothstep(0.32, 0.34, height));
    return seen * (1.0 - 0.8 * door) + see_window(room, direction) * room.power;
}

// Far from the crystal, the backdrop has no picture. There, the crystal sees the dark.
static float3 see_backdrop(constant RoomSetup &room, texture2d<float> backdrop, float3 point) {
    float2 spot = room.eye.xy + (point.xy - room.eye.xy) * room.eye.z / max(room.eye.z - point.z, 1.0);
    float2 gap = max(room.box.xy - spot, spot - room.box.zw) / room.unit;
    float light = 1.0 - smoothstep(DARK_RANGE - 0.03, DARK_RANGE, max(gap.x, gap.y));
    return backdrop.sample(SMOOTH, clamp(spot / room.room_size, 0.002, 0.998)).rgb * light;
}

// What a ray sees after it leaves the glass: the plinth, the wall or the room.
static float3 see_scene(constant RoomSetup &room, texture2d<float> backdrop, float3 point, float3 direction) {
    float3 world = point + room.center;
    float wall_range = direction.z < -1e-3 ? -world.z / direction.z : FAR;
    float shelf_range = direction.y > 1e-3 ? (room.shelf_level - world.y) / direction.y : FAR;
    bool is_on_shelf = shelf_range < min(wall_range, SHELF_RANGE * room.unit);
    if (is_on_shelf) return see_backdrop(room, backdrop, world + direction * max(shelf_range, 0.0));
    if (wall_range < WALL_RANGE * room.unit) return see_backdrop(room, backdrop, world + direction * wall_range);
    return see_room(room, direction);
}

static float find_reflectance(float cos_before, float ratio) {
    float sin_after = ratio * ratio * (1.0 - cos_before * cos_before);
    if (sin_after >= 1.0) return 1.0;
    float cos_after = sqrt(1.0 - sin_after);
    float crossed = (ratio * cos_before - cos_after) / (ratio * cos_before + cos_after);
    float level = (cos_before - ratio * cos_after) / (cos_before + ratio * cos_after);
    return 0.5 * (crossed * crossed + level * level);
}

// Red, green and blue leave the glass at different angles.
static float3 see_colors(constant RoomSetup &room, texture2d<float> backdrop, float3 point, float3 direction, float3 normal) {
    float3 red_way = refract(direction, -normal, room.glass_index - room.fire);
    float3 green_way = refract(direction, -normal, room.glass_index);
    float3 blue_way = refract(direction, -normal, room.glass_index + room.fire);
    float3 seen = float3(0.0);
    if (dot(red_way, red_way) > 0.0) seen.r = see_scene(room, backdrop, point, red_way).r;
    if (dot(green_way, green_way) > 0.0) seen.g = see_scene(room, backdrop, point, green_way).g;
    if (dot(blue_way, blue_way) > 0.0) seen.b = see_scene(room, backdrop, point, blue_way).b;
    return seen;
}

static float3 follow_light(constant RoomSetup &room, texture2d<float> backdrop, float3 point, float3 direction, int plane_id) {
    float3 seen = float3(0.0);
    float strength = 1.0;
    for (int bounce = 0; bounce < MAX_BOUNCES; bounce++) {
        Hit hit = find_exit(room, point, direction, plane_id);
        point += direction * max(hit.range, 0.0);
        plane_id = hit.plane_id;
        float3 normal = find_normal(room, point, plane_id);
        float kept = find_reflectance(abs(dot(direction, normal)), room.glass_index);
        seen += see_colors(room, backdrop, point, direction, normal) * strength * (1.0 - kept);
        strength *= kept * 0.985;
        if (strength < 0.03) break;
        direction = reflect(direction, room.planes[plane_id].xyz);
    }
    return seen + strength * float3(0.10, 0.10, 0.095);
}

// Very bright light loses its color, as it does in the eye.
static float3 soften_highlights(float3 light) {
    float brightest = max(light.r, max(light.g, light.b));
    light = mix(light, float3(dot(light, LUMA)), 0.45 * smoothstep(0.6, 2.0, brightest));
    float3 over = max(light - 0.7, 0.0);
    return min(light, 0.7) + 0.3 * (1.0 - exp(-over / 0.3));
}

// The outline is where the way in and the way out meet. The slopes give the distance in points.
static float find_cover(constant RoomSetup &room, Hit entry, Hit leave, float3 direction) {
    float3 entry_normal = room.planes[entry.plane_id].xyz;
    float3 leave_normal = room.planes[leave.plane_id].xyz;
    float2 slope = entry_normal.xy / dot(entry_normal, direction) - leave_normal.xy / dot(leave_normal, direction);
    float gap = (leave.range - entry.range) / max(length(slope), 1e-4);
    return clamp(gap * room.density + 0.5, 0.0, 1.0);
}

// One ray. The result has the color times the cover, and the cover.
static float4 trace_ray(constant RoomSetup &room, texture2d<float> backdrop, float2 spot) {
    float3 screen_point = float3(spot, 0.0);
    float3 direction = normalize(screen_point - room.eye);
    float3 origin = screen_point - room.center;
    Hit entry = find_entry(room, origin, direction);
    Hit leave = find_exit(room, origin, direction, -1);
    float cover = find_cover(room, entry, leave, direction);
    if (cover <= 0.0) return float4(0.0);

    float3 point = origin + direction * entry.range;
    float3 normal = find_normal(room, point, entry.plane_id);
    float mirrored = find_reflectance(-dot(direction, normal), 1.0 / room.glass_index);
    float3 inside = refract(direction, normal, 1.0 / room.glass_index);
    float3 through = follow_light(room, backdrop, point, inside, entry.plane_id) * (1.0 - mirrored) * float3(0.965, 0.995, 1.0);
    float3 mirror = see_room(room, reflect(direction, normal)) * mirrored;
    return float4(soften_highlights(through + mirror), 1.0) * cover;
}

// A rectangle that covers the crystal on the screen.
vertex FillSpot crystal_vertex(uint vertex_id [[vertex_id]], constant RoomSetup &room [[buffer(0)]]) {
    float2 spot = float2(vertex_id & 1 ? room.box.z : room.box.x, vertex_id & 2 ? room.box.w : room.box.y);
    return {place_on_screen(spot, room.room_size), spot};
}

fragment float4 crystal_fragment(FillSpot in [[stage_in]],
                                 constant RoomSetup &room [[buffer(0)]],
                                 texture2d<float> backdrop [[texture(0)]]) {
    float4 color = float4(0.0);
    for (int id = 0; id < SAMPLE_COUNT; id++) color += trace_ray(room, backdrop, in.spot + SAMPLES[id] / room.density);
    return color / float(SAMPLE_COUNT);
}

// ---------- the screen ----------

static float3 encode_srgb(float3 light) {
    float3 low = light * 12.92;
    float3 high = 1.055 * pow(max(light, 0.0), 1.0 / 2.4) - 0.055;
    return select(high, low, light <= 0.0031308);
}

// Interleaved gradient noise, by Jorge Jimenez (2014).
static float make_noise(float2 spot) {
    return fract(52.9829189 * fract(dot(spot, float2(0.06711056, 0.00583715))));
}

// Changes light into screen colors. A little noise hides the color steps.
fragment float4 screen_fragment(FillSpot in [[stage_in]],
                                constant RoomSetup &room [[buffer(0)]],
                                texture2d<float> picture [[texture(0)]]) {
    float noise = (make_noise(in.position.xy) - 0.5) / 255.0;
    return float4(encode_srgb(picture.sample(SMOOTH, in.spot / room.room_size).rgb) + noise, 1.0);
}
