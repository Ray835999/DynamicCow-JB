#import <Foundation/Foundation.h>
#import <sys/stat.h>
#import <unistd.h>

#define PLIST_PATH @"/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"
#define BACKUP_PATH @"/var/mobile/.DynamicCow-backup.plist"

static void printUsage(void) {
    printf("DynamicCow JB - Enable Dynamic Island (jailbreak version)\n\n");
    printf("Usage: dycow <command>\n\n");
    printf("Commands:\n");
    printf("  enable-pro     iPhone 14 Pro style (subtype 2556)\n");
    printf("  enable-promax  iPhone 14 Pro Max style (subtype 2796)\n");
    printf("  disable        Restore original ArtworkDeviceSubType\n");
    printf("  status         Check current ArtworkDeviceSubType\n");
}

static BOOL isRoot(void) {
    return getuid() == 0;
}

static BOOL backupPlist(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:BACKUP_PATH]) {
        NSError *error = nil;
        [fm copyItemAtPath:PLIST_PATH toPath:BACKUP_PATH error:&error];
        if (error) {
            printf("Backup failed: %s\n", [error.localizedDescription UTF8String]);
            return NO;
        }
        printf("Backup saved.\n");
    }
    return YES;
}

static NSNumber *getCurrentSubtype(void) {
    NSData *data = [NSData dataWithContentsOfFile:PLIST_PATH];
    if (!data) return nil;

    NSError *error = nil;
    NSDictionary *plist = [NSPropertyListSerialization propertyListWithData:data
                                                                   options:NSPropertyListImmutable
                                                                    format:NULL
                                                                     error:&error];
    if (error || !plist) return nil;

    NSDictionary *cacheExtra = plist[@"CacheExtra"];
    if (!cacheExtra) return nil;

    NSDictionary *deviceInfo = cacheExtra[@"oPeik/9e8lQWMszEjbPzng"];
    if (!deviceInfo) return nil;

    return deviceInfo[@"ArtworkDeviceSubType"];
}

static BOOL setSubtype(int newValue) {
    if (!isRoot()) {
        printf("Error: Root required.\n");
        return NO;
    }

    NSData *data = [NSData dataWithContentsOfFile:PLIST_PATH];
    if (!data) {
        printf("Error: MobileGestalt plist not found.\n");
        return NO;
    }

    NSError *error = nil;
    NSMutableDictionary *plist = [NSPropertyListSerialization propertyListWithData:data
                                                                          options:NSPropertyListMutableContainersAndLeaves
                                                                           format:NULL
                                                                            error:&error];
    if (error || !plist) {
        printf("Error reading plist: %s\n", error ? [error.localizedDescription UTF8String] : "unknown");
        return NO;
    }

    backupPlist();

    NSMutableDictionary *cacheExtra = plist[@"CacheExtra"];
    if (!cacheExtra) {
        printf("Error: CacheExtra key not found.\n");
        return NO;
    }

    NSMutableDictionary *deviceInfo = cacheExtra[@"oPeik/9e8lQWMszEjbPzng"];
    if (!deviceInfo) {
        printf("Error: Device info key not found.\n");
        return NO;
    }

    deviceInfo[@"ArtworkDeviceSubType"] = @(newValue);

    NSData *newData = [NSPropertyListSerialization dataWithPropertyList:plist
                                                                format:NSPropertyListBinaryFormat_v1_0
                                                               options:0
                                                                 error:&error];
    if (error || !newData) {
        printf("Error serializing plist: %s\n", error ? [error.localizedDescription UTF8String] : "unknown");
        return NO;
    }

    [newData writeToFile:PLIST_PATH atomically:YES];

    printf("ArtworkDeviceSubType set to %d. Respringing in 3 seconds...\n", newValue);
    sleep(3);
    if (fork() == 0) { execl("/usr/bin/killall", "killall", "-HUP", "SpringBoard", NULL); _exit(0); }
    return YES;
}

static BOOL restorePlist(void) {
    if (!isRoot()) {
        printf("Error: Root required.\n");
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    if ([fm fileExistsAtPath:BACKUP_PATH]) {
        NSError *error = nil;
        [fm removeItemAtPath:PLIST_PATH error:nil];
        [fm copyItemAtPath:BACKUP_PATH toPath:PLIST_PATH error:&error];
        if (error) {
            printf("Restore failed: %s\n", [error.localizedDescription UTF8String]);
            return NO;
        }
        printf("Restored from backup. Respringing in 3 seconds...\n");
        sleep(3);
        if (fork() == 0) { execl("/usr/bin/killall", "killall", "-HUP", "SpringBoard", NULL); _exit(0); }
        return YES;
    } else {
        printf("No backup found.\n");
        return NO;
    }
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) {
            printUsage();
            return 1;
        }

        NSString *command = [NSString stringWithUTF8String:argv[1]];

        if ([command isEqualToString:@"enable-pro"]) {
            printf("=== DynamicCow JB - Enabling Dynamic Island (Pro) ===\n");
            setSubtype(2556);
        } else if ([command isEqualToString:@"enable-promax"]) {
            printf("=== DynamicCow JB - Enabling Dynamic Island (Pro Max) ===\n");
            setSubtype(2796);
        } else if ([command isEqualToString:@"disable"]) {
            printf("=== DynamicCow JB - Restoring original ===\n");
            restorePlist();
        } else if ([command isEqualToString:@"status"]) {
            printf("=== DynamicCow JB - Status ===\n");
            NSNumber *current = getCurrentSubtype();
            if (current) {
                printf("Current ArtworkDeviceSubType: %d\n", [current intValue]);
                if ([current intValue] == 2556)
                    printf("Status: Dynamic Island (Pro) is ENABLED\n");
                else if ([current intValue] == 2796)
                    printf("Status: Dynamic Island (Pro Max) is ENABLED\n");
                else
                    printf("Status: Dynamic Island is DISABLED\n");
            } else {
                printf("Error: Could not read ArtworkDeviceSubType\n");
            }
        } else {
            printUsage();
            return 1;
        }
    }
    return 0;
}
