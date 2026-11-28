const std = @import("std");
const rl = @import("raylib");

const Bread = struct {
    pos: rl.Vector2,
    speed: f32,
    variant: u1,
    active: bool,
};

pub fn main() !void {
    const screen_width = 700;
    const screen_height = 638;

    rl.initWindow(screen_width, screen_height, "Bread Toaster Game");
    defer rl.closeWindow();

    rl.initAudioDevice();
    defer rl.closeAudioDevice();

    var bgMusic = try rl.loadMusicStream("assets/background_music.mp3");
    defer rl.unloadMusicStream(bgMusic);
    bgMusic.looping = true;
    rl.playMusicStream(bgMusic);

    const scoreSfx = try rl.loadSound("assets/score.mp3");
    defer rl.unloadSound(scoreSfx);

    const breadBg = try rl.loadImage("assets/kitchen.png");
    defer rl.unloadImage(breadBg);

    const breadBgTexture = try rl.loadTextureFromImage(breadBg);
    defer rl.unloadTexture(breadBgTexture);

    const toaster = try rl.loadTexture("assets/toaster.png");
    defer rl.unloadTexture(toaster);

    const breadTex01 = try rl.loadTexture("assets/bread01.png");
    defer rl.unloadTexture(breadTex01);

    const breadTex02 = try rl.loadTexture("assets/bread02.png");
    defer rl.unloadTexture(breadTex02);

    const bread_w01: f32 = @floatFromInt(breadTex01.width);
    const bread_h01: f32 = @floatFromInt(breadTex01.height);
    const bread_w02: f32 = @floatFromInt(breadTex02.width);
    const bread_h02: f32 = @floatFromInt(breadTex02.height);

    var xps: f32 = 250;
    const toaster_y: f32 = 517;
    const catch_bottom_y: f32 = 617.0;
    const screen_h_f: f32 = @floatFromInt(screen_height);
    const speed: f32 = 380;

    const toaster_width: f32 = @floatFromInt(toaster.width);
    const max_toaster_x: f32 = @floatFromInt(@max(0, screen_width - toaster.width));

    const max_breads = 32;
    var breads: [max_breads]Bread = @splat(.{
        .pos = .{ .x = 0, .y = 0 },
        .speed = 0,
        .variant = 0,
        .active = false,
    });

    var spawn_timer: f32 = 0.0;
    const spawn_interval: f32 = 1.2;
    var score: u32 = 0;

    const initial_xps = xps;
    var lives: u8 = 3;
    var game_over: bool = false;

    while (!rl.windowShouldClose()) {
        rl.updateMusicStream(bgMusic);
        const dt = rl.getFrameTime();

        if (!game_over) {
            if (rl.isKeyDown(.right) or rl.isKeyDown(.d)) {
                xps += speed * dt;
            }
            if (rl.isKeyDown(.left) or rl.isKeyDown(.a)) {
                xps -= speed * dt;
            }
            xps = std.math.clamp(xps, 0, max_toaster_x);

            spawn_timer += dt;
            if (spawn_timer >= spawn_interval) {
                spawn_timer = 0.0;

                for (&breads) |*bread| {
                    if (!bread.active) {
                        const variant: u1 = @intCast(rl.getRandomValue(0, 1));
                        const tex_w_i: i32 = if (variant == 0) breadTex01.width else breadTex02.width;
                        const tex_h_f: f32 = if (variant == 0) bread_h01 else bread_h02;
                        const max_x = screen_width - tex_w_i;
                        const rand_x: f32 = @floatFromInt(rl.getRandomValue(0, @max(0, max_x)));

                        bread.* = .{
                            .pos = .{
                                .x = rand_x,
                                .y = -tex_h_f,
                            },
                            .speed = @floatFromInt(rl.getRandomValue(180, 320)),
                            .variant = variant,
                            .active = true,
                        };
                        break;
                    }
                }
            }

            for (&breads) |*bread| {
                if (bread.active) {
                    const b_width: f32 = if (bread.variant == 0) bread_w01 else bread_w02;
                    const b_height: f32 = if (bread.variant == 0) bread_h01 else bread_h02;

                    bread.pos.y += bread.speed * dt;

                    const bread_bottom = bread.pos.y + b_height;
                    const bread_center_x = bread.pos.x + (b_width * 0.5);
                    const aligned_with_toaster = bread_center_x >= xps and bread_center_x <= (xps + toaster_width);

                    if (aligned_with_toaster and bread_bottom >= catch_bottom_y and bread.pos.y <= catch_bottom_y) {
                        score += 1;
                        rl.playSound(scoreSfx);
                        bread.active = false;
                    } else if (bread.pos.y > screen_h_f) {
                        bread.active = false;
                        lives -|= 1;
                        if (lives == 0) game_over = true;
                    }
                }
            }
        } else {
            if (rl.isKeyPressed(.r) or rl.isKeyPressed(.enter)) {
                lives = 3;
                score = 0;
                game_over = false;
                spawn_timer = 0.0;
                xps = initial_xps;
                for (&breads) |*bread| {
                    bread.active = false;
                }
            }
        }

        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(.ray_white);

        rl.drawTexture(breadBgTexture, 0, 0, .white);

        for (breads) |bread| {
            if (bread.active) {
                const tex = if (bread.variant == 0) breadTex01 else breadTex02;
                rl.drawTextureV(tex, bread.pos, .white);
            }
        }

        rl.drawTextureV(toaster, .{ .x = xps, .y = toaster_y }, .white);

        var score_buf: [32:0]u8 = @splat(0);
        const score_str = std.fmt.bufPrint(&score_buf, "Score: {d}", .{score}) catch "Score: 0";
        score_buf[score_str.len] = 0;
        const score_text: [:0]const u8 = score_buf[0..score_str.len :0];

        const score_font_size: i32 = 36;
        const score_w: i32 = rl.measureText(score_text, score_font_size);
        const score_x: i32 = @divTrunc(screen_width - score_w, 2);
        rl.drawText(score_text, score_x, 50, score_font_size, .dark_brown);

        var lives_buf: [16:0]u8 = @splat(0);
        const lives_str = std.fmt.bufPrint(&lives_buf, "Lives: {d}", .{lives}) catch "Lives: 0";
        lives_buf[lives_str.len] = 0;
        const lives_text: [:0]const u8 = lives_buf[0..lives_str.len :0];

        const lives_font_size: i32 = 28;
        const lives_w: i32 = rl.measureText(lives_text, lives_font_size);
        const lives_x: i32 = screen_width - lives_w - 30;
        rl.drawText(lives_text, lives_x, 20, lives_font_size, .dark_brown);

        if (game_over) {
            rl.drawRectangle(0, 0, screen_width, screen_height, rl.Color.init(0, 0, 0, 140));

            const game_over_text: [:0]const u8 = "GAME OVER";
            const go_size: i32 = 54;
            const go_w: i32 = rl.measureText(game_over_text, go_size);
            const go_x: i32 = @divTrunc(screen_width - go_w, 2);
            rl.drawText(game_over_text, go_x, 260, go_size, .white);

            const restart_text: [:0]const u8 = "Press R or Enter to Restart";
            const restart_w: i32 = rl.measureText(restart_text, 24);
            const restart_x: i32 = @divTrunc(screen_width - restart_w, 2);
            rl.drawText(restart_text, restart_x, 335, 24, .ray_white);
        }
    }
}
