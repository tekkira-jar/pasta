
// ================================================================================
// >> TG BOT: @imguisource_bot
// >> CHANNEL: @ImGui_Source_FIXNEY (ImGui Source)
// >> BACKUP: @il2cpp_src (shit src 🧨)
// ================================================================================

#import "cfg.h"
#import "tt.h"
#include "obfusheader.h"

extern volatile bool esp_screenshot_safe;

static NSData *CfgCipher(NSData *in) {
    if (!in.length) return in;
    static const uint8_t k[16] = {
        0x5A, 0xC3, 0x19, 0x8E, 0x47, 0xE1, 0x2B, 0x9C,
        0x6D, 0xF4, 0x33, 0xA7, 0x1F, 0xC8, 0x52, 0x86
    };
    NSMutableData *out = [in mutableCopy];
    uint8_t *p = (uint8_t *)out.mutableBytes;
    for (NSUInteger i = 0; i < out.length; i++) p[i] ^= k[(i * 7 + 3) & 15];
    return out;
}

NSString *cfg_get_dir() {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES) firstObject];
    NSString *confDir = [base stringByAppendingPathComponent:@(OBF(".cache"))];
    [[NSFileManager defaultManager] createDirectoryAtPath:confDir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    if (docs.length) {
        [[NSFileManager defaultManager] removeItemAtPath:[docs stringByAppendingPathComponent:@(OBF("pastaware"))] error:nil];
    }
    return confDir;
}

NSArray<NSString*> *cfg_get_list() {
    NSString *confDir = cfg_get_dir();
    NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:confDir error:nil];
    NSMutableArray *configs = [NSMutableArray array];
    for (NSString *f in files) {
        if ([f hasSuffix:@(OBF(".dat"))]) {
            [configs addObject:[f stringByDeletingPathExtension]];
        }
    }
    return configs;
}

void cfg_create(NSString *name) {
    if (name.length == 0) return;
    NSString *path = [cfg_get_dir() stringByAppendingPathComponent:[NSString stringWithFormat:@(OBF("%@.dat")), name]];
    
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    
    dict[@(OBF("esp_box_enabled"))] = @(esp_box_enabled);
    dict[@(OBF("esp_box_outline"))] = @(esp_box_outline);
    dict[@(OBF("esp_box_fill"))] = @(esp_box_fill);
    dict[@(OBF("esp_box_style"))] = @(esp_box_style);
    dict[@(OBF("esp_box_3d"))] = @(esp_box_3d);
    dict[@(OBF("esp_line_enabled"))] = @(esp_line_enabled);
    dict[@(OBF("esp_line_outline"))] = @(esp_line_outline);
    dict[@(OBF("esp_invisible"))] = @(esp_invisible);
    dict[@(OBF("esp_addscore"))] = @(esp_addscore);
    dict[@(OBF("esp_inf_ammo"))] = @(esp_inf_ammo);
    dict[@(OBF("esp_no_spread"))] = @(esp_no_spread);
    dict[@(OBF("esp_air_jump"))] = @(esp_air_jump);
    dict[@(OBF("esp_fast_knife"))] = @(esp_fast_knife);
    dict[@(OBF("esp_bunny_hop"))] = @(esp_bunny_hop);
    dict[@(OBF("esp_wallshot"))] = @(esp_wallshot);
    dict[@(OBF("esp_fire_rate"))] = @(esp_fire_rate);
    dict[@(OBF("esp_team_check"))] = @(esp_team_check);
    
    dict[@(OBF("aimbot_enabled"))] = @(aimbot_enabled);
    dict[@(OBF("aimbot_visible_check"))] = @(aimbot_visible_check);
    dict[@(OBF("aimbot_shooting_check"))] = @(aimbot_shooting_check);
    dict[@(OBF("aimbot_knife_bot"))] = @(aimbot_knife_bot);
    dict[@(OBF("aimbot_smooth"))] = @(aimbot_smooth);
    dict[@(OBF("aimbot_trigger_delay"))] = @(aimbot_trigger_delay);
    dict[@(OBF("aimbot_bone_mask"))] = @(aimbot_bone_mask);
    dict[@(OBF("aimbot_swap_pivot"))] = @(aimbot_swap_pivot);
    
    dict[@(OBF("esp_rcs_enabled"))] = @(esp_rcs_enabled);
    dict[@(OBF("esp_rcs_h"))] = @(esp_rcs_h);
    dict[@(OBF("esp_rcs_v"))] = @(esp_rcs_v);
    
    dict[@(OBF("esp_bhop_setting"))] = @(esp_bhop_setting);
    dict[@(OBF("aimbot_triggerbot"))] = @(aimbot_triggerbot);
    dict[@(OBF("aimbot_fov_visible"))] = @(aimbot_fov_visible);
    dict[@(OBF("aimbot_fov"))] = @(aimbot_fov);
    dict[@(OBF("aimbot_team_check"))] = @(aimbot_team_check);
    dict[@(OBF("aimbot_pitch_offset"))] = @(aimbot_pitch_offset);
    dict[@(OBF("aimbot_max_dist"))] = @(aimbot_max_dist);
    dict[@(OBF("esp_name_enabled"))] = @(esp_name_enabled);
    dict[@(OBF("esp_name_outline"))] = @(esp_name_outline);
    dict[@(OBF("esp_skeleton_enabled"))] = @(esp_skeleton_enabled);
    dict[@(OBF("esp_snapline"))] = @(esp_snapline);
    dict[@(OBF("esp_snapline_origin"))] = @(esp_snapline_origin);
    dict[@(OBF("esp_health_enabled"))] = @(esp_health_enabled);
    dict[@(OBF("esp_health_bar_enabled"))] = @(esp_health_bar_enabled);
    dict[@(OBF("esp_health_bar_outline"))] = @(esp_health_bar_outline);
    dict[@(OBF("esp_weapon_enabled"))] = @(esp_weapon_enabled);
    dict[@(OBF("esp_weapon_icon_enabled"))] = @(esp_weapon_icon_enabled);
    
    dict[@(OBF("viewmodel_enabled"))] = @(viewmodel_enabled);
    dict[@(OBF("viewmodel_x"))] = @(viewmodel_x);
    dict[@(OBF("viewmodel_y"))] = @(viewmodel_y);
    dict[@(OBF("viewmodel_z"))] = @(viewmodel_z);

    dict[@(OBF("esp_auto_load"))] = @(esp_auto_load);
    dict[@(OBF("esp_screenshot_safe"))] = @(esp_screenshot_safe);

    NSData *bin = [NSPropertyListSerialization dataWithPropertyList:dict format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
    if (bin) [CfgCipher(bin) writeToFile:path atomically:YES];
}

void cfg_load(NSString *name) {
    if (name.length == 0) return;
    NSString *path = [cfg_get_dir() stringByAppendingPathComponent:[NSString stringWithFormat:@(OBF("%@.dat")), name]];
    NSData *raw = [NSData dataWithContentsOfFile:path];
    if (!raw) return;
    NSDictionary *dict = [NSPropertyListSerialization propertyListWithData:CfgCipher(raw) options:NSPropertyListImmutable format:NULL error:nil];
    if (![dict isKindOfClass:[NSDictionary class]]) return;
    
    if (dict[@(OBF("esp_box_enabled"))]) esp_box_enabled = [dict[@(OBF("esp_box_enabled"))] boolValue];
    if (dict[@(OBF("esp_box_outline"))]) esp_box_outline = [dict[@(OBF("esp_box_outline"))] boolValue];
    if (dict[@(OBF("esp_box_fill"))]) esp_box_fill = [dict[@(OBF("esp_box_fill"))] boolValue];
    if (dict[@(OBF("esp_box_style"))]) {
        int v = [dict[@(OBF("esp_box_style"))] intValue];
        esp_box_style = (v >= 0 && v <= 3) ? v : 0;
    }
    if (dict[@(OBF("esp_box_corner"))]) {
        // Старые конфиги хранили булев флаг: переносим его в индекс.
        int old = [dict[@(OBF("esp_box_corner"))] boolValue] ? 1 : 0;
        if (!dict[@(OBF("esp_box_style"))]) esp_box_style = old;
    }
    if (dict[@(OBF("esp_box_3d"))]) esp_box_3d = [dict[@(OBF("esp_box_3d"))] boolValue];
    if (dict[@(OBF("esp_line_enabled"))]) esp_line_enabled = [dict[@(OBF("esp_line_enabled"))] boolValue];
    if (dict[@(OBF("esp_line_outline"))]) esp_line_outline = [dict[@(OBF("esp_line_outline"))] boolValue];
    if (dict[@(OBF("esp_invisible"))]) esp_invisible = [dict[@(OBF("esp_invisible"))] boolValue];
    if (dict[@(OBF("esp_addscore"))]) esp_addscore = [dict[@(OBF("esp_addscore"))] boolValue];
    if (dict[@(OBF("esp_inf_ammo"))]) esp_inf_ammo = [dict[@(OBF("esp_inf_ammo"))] boolValue];
    if (dict[@(OBF("esp_no_spread"))]) esp_no_spread = [dict[@(OBF("esp_no_spread"))] boolValue];
    if (dict[@(OBF("esp_air_jump"))]) esp_air_jump = [dict[@(OBF("esp_air_jump"))] boolValue];
    if (dict[@(OBF("esp_fast_knife"))]) esp_fast_knife = [dict[@(OBF("esp_fast_knife"))] boolValue];
    if (dict[@(OBF("esp_bunny_hop"))]) esp_bunny_hop = [dict[@(OBF("esp_bunny_hop"))] boolValue];
    if (dict[@(OBF("esp_wallshot"))]) esp_wallshot = [dict[@(OBF("esp_wallshot"))] boolValue];
    if (dict[@(OBF("esp_fire_rate"))]) esp_fire_rate = [dict[@(OBF("esp_fire_rate"))] boolValue];
    if (dict[@(OBF("esp_team_check"))]) esp_team_check = [dict[@(OBF("esp_team_check"))] boolValue];
    
    if (dict[@(OBF("aimbot_enabled"))]) aimbot_enabled = [dict[@(OBF("aimbot_enabled"))] boolValue];
    if (dict[@(OBF("aimbot_visible_check"))]) aimbot_visible_check = [dict[@(OBF("aimbot_visible_check"))] boolValue];
    if (dict[@(OBF("aimbot_shooting_check"))]) aimbot_shooting_check = [dict[@(OBF("aimbot_shooting_check"))] boolValue];
    if (dict[@(OBF("aimbot_knife_bot"))]) aimbot_knife_bot = [dict[@(OBF("aimbot_knife_bot"))] boolValue];
    if (dict[@(OBF("aimbot_smooth"))]) aimbot_smooth = [dict[@(OBF("aimbot_smooth"))] floatValue];
    if (dict[@(OBF("aimbot_trigger_delay"))]) aimbot_trigger_delay = [dict[@(OBF("aimbot_trigger_delay"))] floatValue];
    // Кость одна была номером пункта, стала маской выбора. Старый ключ читаем
    // тоже: он один бит и есть, так что конфиг, снятый до перехода, встанет
    // как «выбрана та же кость, больше ничего».
    if (dict[@(OBF("aimbot_bone_mask"))]) aimbot_bone_mask = [dict[@(OBF("aimbot_bone_mask"))] intValue];
    if (dict[@(OBF("aimbot_swap_pivot"))]) aimbot_swap_pivot = [dict[@(OBF("aimbot_swap_pivot"))] boolValue];
    else if (dict[@(OBF("aimbot_bone_index"))]) aimbot_bone_mask = 1 << [dict[@(OBF("aimbot_bone_index"))] intValue];
    
    if (dict[@(OBF("esp_rcs_enabled"))]) esp_rcs_enabled = [dict[@(OBF("esp_rcs_enabled"))] boolValue];
    if (dict[@(OBF("esp_rcs_h"))]) esp_rcs_h = [dict[@(OBF("esp_rcs_h"))] floatValue];
    if (dict[@(OBF("esp_rcs_v"))]) esp_rcs_v = [dict[@(OBF("esp_rcs_v"))] floatValue];
    
    if (dict[@(OBF("esp_bhop_setting"))]) esp_bhop_setting = [dict[@(OBF("esp_bhop_setting"))] intValue];
    if (dict[@(OBF("aimbot_triggerbot"))]) aimbot_triggerbot = [dict[@(OBF("aimbot_triggerbot"))] boolValue];
    if (dict[@(OBF("aimbot_fov_visible"))]) aimbot_fov_visible = [dict[@(OBF("aimbot_fov_visible"))] boolValue];
    if (dict[@(OBF("aimbot_fov"))]) aimbot_fov = [dict[@(OBF("aimbot_fov"))] floatValue];
    if (dict[@(OBF("aimbot_team_check"))]) aimbot_team_check = [dict[@(OBF("aimbot_team_check"))] boolValue];
    if (dict[@(OBF("aimbot_pitch_offset"))]) aimbot_pitch_offset = [dict[@(OBF("aimbot_pitch_offset"))] floatValue];
    if (dict[@(OBF("aimbot_max_dist"))]) aimbot_max_dist = [dict[@(OBF("aimbot_max_dist"))] floatValue];
    if (dict[@(OBF("esp_name_enabled"))]) esp_name_enabled = [dict[@(OBF("esp_name_enabled"))] boolValue];
    if (dict[@(OBF("esp_name_outline"))]) esp_name_outline = [dict[@(OBF("esp_name_outline"))] boolValue];
    if (dict[@(OBF("esp_skeleton_enabled"))]) esp_skeleton_enabled = [dict[@(OBF("esp_skeleton_enabled"))] boolValue];
    if (dict[@(OBF("esp_snapline"))]) esp_snapline = [dict[@(OBF("esp_snapline"))] boolValue];
    // Значение из конфига может выйти за новый набор точек привязки — режем
    // здесь же, чтобы линия не рисовалась из неизвестного места.
    if (dict[@(OBF("esp_snapline_origin"))]) {
        int o = [dict[@(OBF("esp_snapline_origin"))] intValue];
        esp_snapline_origin = (o >= 0 && o <= 2) ? o : 0;
    }
    if (dict[@(OBF("esp_health_enabled"))]) esp_health_enabled = [dict[@(OBF("esp_health_enabled"))] boolValue];
    if (dict[@(OBF("esp_health_bar_enabled"))]) esp_health_bar_enabled = [dict[@(OBF("esp_health_bar_enabled"))] boolValue];
    if (dict[@(OBF("esp_health_bar_outline"))]) esp_health_bar_outline = [dict[@(OBF("esp_health_bar_outline"))] boolValue];
    if (dict[@(OBF("esp_weapon_enabled"))]) esp_weapon_enabled = [dict[@(OBF("esp_weapon_enabled"))] boolValue];
    if (dict[@(OBF("esp_weapon_icon_enabled"))]) esp_weapon_icon_enabled = [dict[@(OBF("esp_weapon_icon_enabled"))] boolValue];
    
    if (dict[@(OBF("viewmodel_enabled"))]) viewmodel_enabled = [dict[@(OBF("viewmodel_enabled"))] boolValue];
    if (dict[@(OBF("viewmodel_x"))]) viewmodel_x = [dict[@(OBF("viewmodel_x"))] floatValue];
    if (dict[@(OBF("viewmodel_y"))]) viewmodel_y = [dict[@(OBF("viewmodel_y"))] floatValue];
    if (dict[@(OBF("viewmodel_z"))]) viewmodel_z = [dict[@(OBF("viewmodel_z"))] floatValue];
    
    if (dict[@(OBF("esp_auto_load"))]) esp_auto_load = [dict[@(OBF("esp_auto_load"))] boolValue];
    if (dict[@(OBF("esp_screenshot_safe"))]) esp_screenshot_safe = [dict[@(OBF("esp_screenshot_safe"))] boolValue];
}

void cfg_delete(NSString *name) {
    if (name.length == 0) return;
    NSString *path = [cfg_get_dir() stringByAppendingPathComponent:[NSString stringWithFormat:@(OBF("%@.dat")), name]];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
}
