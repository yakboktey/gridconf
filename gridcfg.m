#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static NSString *Ovr(NSString *f) {
    return [[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/GRIDOverride"]
            stringByAppendingPathComponent:f];
}
static NSString *Cfg(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:
        @"Library/Application Support/Feral Interactive/GRID Autosport/Preferences Data"];
}
static void Log(NSString *s) {
    NSString *p = Ovr(@"log.txt");
    NSString *o = [NSString stringWithContentsOfFile:p encoding:NSUTF8StringEncoding error:nil] ?: @"";
    if (o.length > 8000) o = [o substringFromIndex:o.length - 4000];
    [[o stringByAppendingFormat:@"%@\n", s] writeToFile:p atomically:YES
        encoding:NSUTF8StringEncoding error:nil];
}

static NSDictionary *Defaults(void) {
    return @{
      @"max_fps": @60, @"perf_max_fps": @120,
      @"perf_block_prefix": @"gfxconfig_high_",
      @"skip_key_substrings": @[@"powersaver"],
      @"max_quality": @"ultrahigh", @"perf_quality": @"high",
      @"perf_toggles_off": @[@"gfxconfig_high_multisampling"],
      @"enum_keys": @[
        @"gfxconfig_anisotropic_filtering", @"gfxconfig_car_reflection", @"gfxconfig_cloth",
        @"gfxconfig_crowd", @"gfxconfig_dynamic_ambient_occ", @"gfxconfig_mirrors",
        @"gfxconfig_night_lighting", @"gfxconfig_objects", @"gfxconfig_particles",
        @"gfxconfig_second_screen", @"gfxconfig_shaders", @"gfxconfig_shadows",
        @"gfxconfig_textures", @"gfxconfig_track", @"gfxconfig_trees", @"gfxconfig_vehicles",
        @"gfxconfig_voice_count", @"gfxconfig_water", @"gfxconfig_ai_count",
        @"gfxconfig_high_anisotropic_filtering", @"gfxconfig_high_car_reflection",
        @"gfxconfig_high_cloth", @"gfxconfig_high_crowd", @"gfxconfig_high_dynamic_ambient_occ",
        @"gfxconfig_high_mirrors", @"gfxconfig_high_night_lighting", @"gfxconfig_high_objects",
        @"gfxconfig_high_particles", @"gfxconfig_high_second_screen", @"gfxconfig_high_shaders",
        @"gfxconfig_high_shadows", @"gfxconfig_high_textures", @"gfxconfig_high_track",
        @"gfxconfig_high_trees", @"gfxconfig_high_vehicles", @"gfxconfig_high_voice_count",
        @"gfxconfig_high_water", @"gfxconfig_high_ai_count"],
      @"toggle_keys": @[
        @"gfxconfig_advanced_fog", @"gfxconfig_advanced_lighting", @"gfxconfig_avsm",
        @"gfxconfig_intel_aoit", @"gfxconfig_dynamic_ambient_occ_soft",
        @"gfxconfig_global_illumination", @"gfxconfig_groundCover",
        @"gfxconfig_multisampling", @"gfxconfig_skidmarks", @"gfxconfig_motion_blur",
        @"gfxconfig_high_advanced_fog", @"gfxconfig_high_advanced_lighting",
        @"gfxconfig_high_avsm", @"gfxconfig_high_intel_aoit",
        @"gfxconfig_high_dynamic_ambient_occ_soft", @"gfxconfig_high_global_illumination",
        @"gfxconfig_high_groundCover", @"gfxconfig_high_multisampling",
        @"gfxconfig_high_skidmarks", @"gfxconfig_high_motion_blur"],
      @"global": @{ @"FixedScreenHeight": @1080, @"ScreenH": @1080, @"ScreenW": @1920,
        @"MaxFramesPerSecond": @120, @"UltraLowInterior": @0, @"UseUltraLowBloomPrePass": @0,
        @"UseUltraLowParticlesBlending": @0, @"MobileShaderBoost": @1,
        @"MobileParticlesLevel": @1, @"DisableDynamicEnvMapMSAA": @0,
        @"ScaleOrnamentLOD": @1, @"Enable": @0 },
      @"per_key": @{ @"gfxconfig_window_scale": @100, @"gfxconfig_high_window_scale": @60,
        @"gfxconfig_preset_name": @"custom", @"gfxconfig_default_preset_name": @"custom" }
    };
}

static NSString *Transform(NSString *in, NSDictionary *r) {
    NSDictionary *g = r[@"global"] ?: @{}, *pk = r[@"per_key"] ?: @{};
    NSArray *skip = r[@"skip_key_substrings"] ?: @[];
    NSArray *off = r[@"perf_toggles_off"] ?: @[];
    NSSet *enums = [NSSet setWithArray:r[@"enum_keys"] ?: @[]];
    NSSet *togs  = [NSSet setWithArray:r[@"toggle_keys"] ?: @[]];
    NSString *pp = r[@"perf_block_prefix"] ?: @"gfxconfig_high_";
    NSString *mq = r[@"max_quality"] ?: @"ultrahigh";
    NSString *pq = r[@"perf_quality"] ?: @"high";
    NSNumber *fb = r[@"max_fps"] ?: @60, *fp = r[@"perf_max_fps"] ?: @120;

    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:
        @"(<value name=\")([^\"]+)(\" type=\")(string|integer)(\">)([^<]*)(</value>)"
        options:0 error:nil];
    NSMutableString *out = [NSMutableString string];
    __block NSUInteger cur = 0;

    [re enumerateMatchesInString:in options:0 range:NSMakeRange(0, in.length)
        usingBlock:^(NSTextCheckingResult *m, NSMatchingFlags f, BOOL *s) {
        [out appendString:[in substringWithRange:NSMakeRange(cur, m.range.location - cur)]];
        cur = NSMaxRange(m.range);

        NSString *n = [in substringWithRange:[m rangeAtIndex:2]];
        NSString *t = [in substringWithRange:[m rangeAtIndex:4]];
        NSString *v = [in substringWithRange:[m rangeAtIndex:6]];
        BOOL perf = [n hasPrefix:pp];

        id forced = g[n] ?: pk[n];
        if (forced) {
            v = [forced isKindOfClass:NSNumber.class] ? [forced stringValue] : forced;
        } else {
            BOOL sk = NO;
            for (NSString *x in skip)
                if ([n rangeOfString:x].location != NSNotFound) sk = YES;
            if (!sk) {
                if ([t isEqualToString:@"integer"]) {
                    if ([n hasSuffix:@"max_fps"]) v = [(perf ? fp : fb) stringValue];
                } else if ([togs containsObject:n]) {
                    v = (perf && [off containsObject:n]) ? @"off" : @"on";
                } else if ([enums containsObject:n]) {
                    v = perf ? pq : mq;
                }
            }
        }
        [out appendFormat:@"<value name=\"%@\" type=\"%@\">%@</value>", n, t, v];
    }];
    [out appendString:[in substringFromIndex:cur]];
    return out;
}

static void Apply(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    [fm createDirectoryAtPath:Ovr(@"") withIntermediateDirectories:YES attributes:nil error:nil];
    if ([fm fileExistsAtPath:Ovr(@"disable")]) return;

    NSString *tplPath = Ovr(@"template.xml");
    if (![fm fileExistsAtPath:tplPath]) {
        NSString *cur = [NSString stringWithContentsOfFile:Cfg()
            encoding:NSUTF8StringEncoding error:nil];
        if (cur) {
            [cur writeToFile:tplPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
            Log(@"seeded template");
        } else Log(@"no config to seed");
        return;
    }

    NSData *rd = [NSData dataWithContentsOfFile:Ovr(@"rules.json")];
    NSDictionary *rules = rd ? ([NSJSONSerialization JSONObjectWithData:rd options:0 error:nil]
                                ?: Defaults()) : Defaults();
    NSString *tpl = [NSString stringWithContentsOfFile:tplPath
        encoding:NSUTF8StringEncoding error:nil];
    if (!tpl) { Log(@"template unreadable"); return; }

    NSString *res = Transform(tpl, rules);
    NSError *e = nil;
    if (![res writeToFile:Cfg() atomically:YES encoding:NSUTF8StringEncoding error:&e])
        Log([NSString stringWithFormat:@"write failed: %@", e.localizedDescription]);
    else Log(@"applied");
}

static void Capture(void) {
    if ([NSFileManager.defaultManager fileExistsAtPath:Ovr(@"disable")]) return;
    NSString *live = [NSString stringWithContentsOfFile:Cfg()
        encoding:NSUTF8StringEncoding error:nil];
    if (live) [live writeToFile:Ovr(@"live.xml") atomically:YES
        encoding:NSUTF8StringEncoding error:nil];
}

__attribute__((constructor)) static void Init(void) {
    @autoreleasepool {
        Apply();
        for (NSString *n in @[UIApplicationWillResignActiveNotification,
                              UIApplicationWillTerminateNotification])
            [NSNotificationCenter.defaultCenter addObserverForName:n object:nil
                queue:nil usingBlock:^(NSNotification *x){ Capture(); }];
    }
}