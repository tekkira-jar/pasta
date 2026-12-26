
// ================================================================================
// >> TG BOT: @imguisource_bot
// >> CHANNEL: @ImGui_Source_FIXNEY (ImGui Source)
// >> BACKUP: @il2cpp_src (shit src 🧨)
// ================================================================================

#import "profile.h"
#import "panel.h"
#include "obfusheader.h"

extern volatile bool ov_screenshot_safe;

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

NSString *profile_get_dir() {
    NSString *base = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES) firstObject];
    NSString *confDir = [base stringByAppendingPathComponent:@(OBF(".cache"))];
    [[NSFileManager defaultManager] createDirectoryAtPath:confDir withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    if (docs.length) {
        [[NSFileManager defaultManager] removeItemAtPath:[docs stringByAppendingPathComponent:@(OBF("moggvpn"))] error:nil];
    }
    return confDir;
}

NSArray<NSString*> *profile_get_list() {
    NSString *confDir = profile_get_dir();
    NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:confDir error:nil];
    NSMutableArray *configs = [NSMutableArray array];
    for (NSString *f in files) {
        if ([f hasSuffix:@(OBF(".dat"))]) {
            [configs addObject:[f stringByDeletingPathExtension]];
        }
    }
    return configs;
}

void profile_create(NSString *name) {
    if (name.length == 0) return;
    NSString *path = [profile_get_dir() stringByAppendingPathComponent:[NSString stringWithFormat:@(OBF("%@.dat")), name]];
    
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    
    dict[@(OBF("ov_box_enabled"))] = @(ov_box_enabled);
    dict[@(OBF("ov_box_outline"))] = @(ov_box_outline);
    dict[@(OBF("ov_box_fill"))] = @(ov_box_fill);
    dict[@(OBF("ov_box_style"))] = @(ov_box_style);
    dict[@(OBF("ov_box_3d"))] = @(ov_box_3d);
    dict[@(OBF("ov_line_enabled"))] = @(ov_line_enabled);
    dict[@(OBF("ov_line_outline"))] = @(ov_line_outline);
    dict[@(OBF("ov_invisible"))] = @(ov_invisible);
    dict[@(OBF("ov_addscore"))] = @(ov_addscore);
    dict[@(OBF("ov_inf_ammo"))] = @(ov_inf_ammo);
    dict[@(OBF("ov_no_spread"))] = @(ov_no_spread);
    dict[@(OBF("ov_air_jump"))] = @(ov_air_jump);
    dict[@(OBF("ov_fast_knife"))] = @(ov_fast_knife);
    dict[@(OBF("ov_bunny_hop"))] = @(ov_bunny_hop);
    dict[@(OBF("ov_wallshot"))] = @(ov_wallshot);
    dict[@(OBF("ov_fire_rate"))] = @(ov_fire_rate);
    dict[@(OBF("ov_team_check"))] = @(ov_team_check);
    
    dict[@(OBF("assist_enabled"))] = @(assist_enabled);
    dict[@(OBF("assist_visible_check"))] = @(assist_visible_check);
    dict[@(OBF("assist_shooting_check"))] = @(assist_shooting_check);
    dict[@(OBF("assist_knife_bot"))] = @(assist_knife_bot);
    dict[@(OBF("assist_smooth"))] = @(assist_smooth);
    dict[@(OBF("assist_trigger_delay"))] = @(assist_trigger_delay);
    dict[@(OBF("assist_bone_mask"))] = @(assist_bone_mask);
    dict[@(OBF("assist_swap_pivot"))] = @(assist_swap_pivot);
    
    dict[@(OBF("ov_rcs_enabled"))] = @(ov_rcs_enabled);
    dict[@(OBF("ov_rcs_h"))] = @(ov_rcs_h);
    dict[@(OBF("ov_rcs_v"))] = @(ov_rcs_v);
    
    dict[@(OBF("ov_bhop_setting"))] = @(ov_bhop_setting);
    dict[@(OBF("assist_triggerbot"))] = @(assist_triggerbot);
    dict[@(OBF("assist_fov_visible"))] = @(assist_fov_visible);
    dict[@(OBF("assist_fov"))] = @(assist_fov);
    dict[@(OBF("assist_team_check"))] = @(assist_team_check);
    dict[@(OBF("assist_pitch_offset"))] = @(assist_pitch_offset);
    dict[@(OBF("assist_max_dist"))] = @(assist_max_dist);
    dict[@(OBF("ov_name_enabled"))] = @(ov_name_enabled);
    dict[@(OBF("ov_name_outline"))] = @(ov_name_outline);
    dict[@(OBF("ov_skeleton_enabled"))] = @(ov_skeleton_enabled);
    dict[@(OBF("ov_snapline"))] = @(ov_snapline);
    dict[@(OBF("ov_snapline_origin"))] = @(ov_snapline_origin);
    dict[@(OBF("ov_health_enabled"))] = @(ov_health_enabled);
    dict[@(OBF("ov_health_bar_enabled"))] = @(ov_health_bar_enabled);
    dict[@(OBF("ov_health_bar_outline"))] = @(ov_health_bar_outline);
    dict[@(OBF("ov_weapon_enabled"))] = @(ov_weapon_enabled);
    dict[@(OBF("ov_weapon_icon_enabled"))] = @(ov_weapon_icon_enabled);
    
    dict[@(OBF("viewmodel_enabled"))] = @(viewmodel_enabled);
    dict[@(OBF("viewmodel_x"))] = @(viewmodel_x);
    dict[@(OBF("viewmodel_y"))] = @(viewmodel_y);
    dict[@(OBF("viewmodel_z"))] = @(viewmodel_z);

    dict[@(OBF("ov_auto_load"))] = @(ov_auto_load);
    dict[@(OBF("ov_screenshot_safe"))] = @(ov_screenshot_safe);

    NSData *bin = [NSPropertyListSerialization dataWithPropertyList:dict format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
    if (bin) [CfgCipher(bin) writeToFile:path atomically:YES];
}

void profile_load(NSString *name) {
    if (name.length == 0) return;
    NSString *path = [profile_get_dir() stringByAppendingPathComponent:[NSString stringWithFormat:@(OBF("%@.dat")), name]];
    NSData *raw = [NSData dataWithContentsOfFile:path];
    if (!raw) return;
    NSDictionary *dict = [NSPropertyListSerialization propertyListWithData:CfgCipher(raw) options:NSPropertyListImmutable format:NULL error:nil];
    if (![dict isKindOfClass:[NSDictionary class]]) return;
    
    if (dict[@(OBF("ov_box_enabled"))]) ov_box_enabled = [dict[@(OBF("ov_box_enabled"))] boolValue];
    if (dict[@(OBF("ov_box_outline"))]) ov_box_outline = [dict[@(OBF("ov_box_outline"))] boolValue];
    if (dict[@(OBF("ov_box_fill"))]) ov_box_fill = [dict[@(OBF("ov_box_fill"))] boolValue];
    if (dict[@(OBF("ov_box_style"))]) {
        int v = [dict[@(OBF("ov_box_style"))] intValue];
        ov_box_style = (v >= 0 && v <= 3) ? v : 0;
    }
    if (dict[@(OBF("ov_box_corner"))]) {
        // Старые конфиги хранили булев флаг: переносим его в индекс.
        int old = [dict[@(OBF("ov_box_corner"))] boolValue] ? 1 : 0;
        if (!dict[@(OBF("ov_box_style"))]) ov_box_style = old;
    }
    if (dict[@(OBF("ov_box_3d"))]) ov_box_3d = [dict[@(OBF("ov_box_3d"))] boolValue];
    if (dict[@(OBF("ov_line_enabled"))]) ov_line_enabled = [dict[@(OBF("ov_line_enabled"))] boolValue];
    if (dict[@(OBF("ov_line_outline"))]) ov_line_outline = [dict[@(OBF("ov_line_outline"))] boolValue];
    if (dict[@(OBF("ov_invisible"))]) ov_invisible = [dict[@(OBF("ov_invisible"))] boolValue];
    if (dict[@(OBF("ov_addscore"))]) ov_addscore = [dict[@(OBF("ov_addscore"))] boolValue];
    if (dict[@(OBF("ov_inf_ammo"))]) ov_inf_ammo = [dict[@(OBF("ov_inf_ammo"))] boolValue];
    if (dict[@(OBF("ov_no_spread"))]) ov_no_spread = [dict[@(OBF("ov_no_spread"))] boolValue];
    if (dict[@(OBF("ov_air_jump"))]) ov_air_jump = [dict[@(OBF("ov_air_jump"))] boolValue];
    if (dict[@(OBF("ov_fast_knife"))]) ov_fast_knife = [dict[@(OBF("ov_fast_knife"))] boolValue];
    if (dict[@(OBF("ov_bunny_hop"))]) ov_bunny_hop = [dict[@(OBF("ov_bunny_hop"))] boolValue];
    if (dict[@(OBF("ov_wallshot"))]) ov_wallshot = [dict[@(OBF("ov_wallshot"))] boolValue];
    if (dict[@(OBF("ov_fire_rate"))]) ov_fire_rate = [dict[@(OBF("ov_fire_rate"))] boolValue];
    if (dict[@(OBF("ov_team_check"))]) ov_team_check = [dict[@(OBF("ov_team_check"))] boolValue];
    
    if (dict[@(OBF("assist_enabled"))]) assist_enabled = [dict[@(OBF("assist_enabled"))] boolValue];
    if (dict[@(OBF("assist_visible_check"))]) assist_visible_check = [dict[@(OBF("assist_visible_check"))] boolValue];
    if (dict[@(OBF("assist_shooting_check"))]) assist_shooting_check = [dict[@(OBF("assist_shooting_check"))] boolValue];
    if (dict[@(OBF("assist_knife_bot"))]) assist_knife_bot = [dict[@(OBF("assist_knife_bot"))] boolValue];
    if (dict[@(OBF("assist_smooth"))]) assist_smooth = [dict[@(OBF("assist_smooth"))] floatValue];
    if (dict[@(OBF("assist_trigger_delay"))]) assist_trigger_delay = [dict[@(OBF("assist_trigger_delay"))] floatValue];
    // Кость одна была номером пункта, стала маской выбора. Старый ключ читаем
    // тоже: он один бит и есть, так что конфиг, снятый до перехода, встанет
    // как «выбрана та же кость, больше ничего».
    if (dict[@(OBF("assist_bone_mask"))]) assist_bone_mask = [dict[@(OBF("assist_bone_mask"))] intValue];
    if (dict[@(OBF("assist_swap_pivot"))]) assist_swap_pivot = [dict[@(OBF("assist_swap_pivot"))] boolValue];
    else if (dict[@(OBF("assist_bone_index"))]) assist_bone_mask = 1 << [dict[@(OBF("assist_bone_index"))] intValue];
    
    if (dict[@(OBF("ov_rcs_enabled"))]) ov_rcs_enabled = [dict[@(OBF("ov_rcs_enabled"))] boolValue];
    if (dict[@(OBF("ov_rcs_h"))]) ov_rcs_h = [dict[@(OBF("ov_rcs_h"))] floatValue];
    if (dict[@(OBF("ov_rcs_v"))]) ov_rcs_v = [dict[@(OBF("ov_rcs_v"))] floatValue];
    
    if (dict[@(OBF("ov_bhop_setting"))]) ov_bhop_setting = [dict[@(OBF("ov_bhop_setting"))] intValue];
    if (dict[@(OBF("assist_triggerbot"))]) assist_triggerbot = [dict[@(OBF("assist_triggerbot"))] boolValue];
    if (dict[@(OBF("assist_fov_visible"))]) assist_fov_visible = [dict[@(OBF("assist_fov_visible"))] boolValue];
    if (dict[@(OBF("assist_fov"))]) assist_fov = [dict[@(OBF("assist_fov"))] floatValue];
    if (dict[@(OBF("assist_team_check"))]) assist_team_check = [dict[@(OBF("assist_team_check"))] boolValue];
    if (dict[@(OBF("assist_pitch_offset"))]) assist_pitch_offset = [dict[@(OBF("assist_pitch_offset"))] floatValue];
    if (dict[@(OBF("assist_max_dist"))]) assist_max_dist = [dict[@(OBF("assist_max_dist"))] floatValue];
    if (dict[@(OBF("ov_name_enabled"))]) ov_name_enabled = [dict[@(OBF("ov_name_enabled"))] boolValue];
    if (dict[@(OBF("ov_name_outline"))]) ov_name_outline = [dict[@(OBF("ov_name_outline"))] boolValue];
    if (dict[@(OBF("ov_skeleton_enabled"))]) ov_skeleton_enabled = [dict[@(OBF("ov_skeleton_enabled"))] boolValue];
    if (dict[@(OBF("ov_snapline"))]) ov_snapline = [dict[@(OBF("ov_snapline"))] boolValue];
    // Значение из конфига может выйти за новый набор точек привязки — режем
    // здесь же, чтобы линия не рисовалась из неизвестного места.
    if (dict[@(OBF("ov_snapline_origin"))]) {
        int o = [dict[@(OBF("ov_snapline_origin"))] intValue];
        ov_snapline_origin = (o >= 0 && o <= 2) ? o : 0;
    }
    if (dict[@(OBF("ov_health_enabled"))]) ov_health_enabled = [dict[@(OBF("ov_health_enabled"))] boolValue];
    if (dict[@(OBF("ov_health_bar_enabled"))]) ov_health_bar_enabled = [dict[@(OBF("ov_health_bar_enabled"))] boolValue];
    if (dict[@(OBF("ov_health_bar_outline"))]) ov_health_bar_outline = [dict[@(OBF("ov_health_bar_outline"))] boolValue];
    if (dict[@(OBF("ov_weapon_enabled"))]) ov_weapon_enabled = [dict[@(OBF("ov_weapon_enabled"))] boolValue];
    if (dict[@(OBF("ov_weapon_icon_enabled"))]) ov_weapon_icon_enabled = [dict[@(OBF("ov_weapon_icon_enabled"))] boolValue];
    
    if (dict[@(OBF("viewmodel_enabled"))]) viewmodel_enabled = [dict[@(OBF("viewmodel_enabled"))] boolValue];
    if (dict[@(OBF("viewmodel_x"))]) viewmodel_x = [dict[@(OBF("viewmodel_x"))] floatValue];
    if (dict[@(OBF("viewmodel_y"))]) viewmodel_y = [dict[@(OBF("viewmodel_y"))] floatValue];
    if (dict[@(OBF("viewmodel_z"))]) viewmodel_z = [dict[@(OBF("viewmodel_z"))] floatValue];
    
    if (dict[@(OBF("ov_auto_load"))]) ov_auto_load = [dict[@(OBF("ov_auto_load"))] boolValue];
    if (dict[@(OBF("ov_screenshot_safe"))]) ov_screenshot_safe = [dict[@(OBF("ov_screenshot_safe"))] boolValue];
}

void profile_delete(NSString *name) {
    if (name.length == 0) return;
    NSString *path = [profile_get_dir() stringByAppendingPathComponent:[NSString stringWithFormat:@(OBF("%@.dat")), name]];
    [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
}
