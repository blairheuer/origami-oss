/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import "DEPatchLibrary+TestUtils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchLoader.h>

@interface DEReadOnlyPatchLibrary : DEPatchLibrary

@end

@implementation DEReadOnlyPatchLibrary {
  BOOL _isLocked;
}

+ (instancetype)loadTestPatchLibrary
{
  DEReadOnlyPatchLibrary *readOnly = [self loadTestPatchLibraryWithPatchesAtPaths:nil];
  readOnly->_isLocked = YES;
  return readOnly;
}

- (void)registerLibraryMain:(DEPatchLibraryMain *)libraryMain system:(DESystemInfoModel *)system
{
  if (_isLocked) {
    // The reason we abort is because we cannot fail the current tests only
    // since we don't have a hold of it
    // Raising an exception would but it takes several secons to fail the test that way
    // and XCTest crashes when trying to symbolicating it.
    // This fails instantly and brings xcode here even if you don't have an exception breakpoint
    abort();
  } else {
    return [super registerLibraryMain:libraryMain system:system];
  }
}

@end

@implementation DEPatchLibrary (TestUtils)

+ (instancetype)readOnlyTestPatchLibrary
{
  static DEPatchLibrary *sReadOnlyTestPatchLibrary;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sReadOnlyTestPatchLibrary = [DEReadOnlyPatchLibrary loadTestPatchLibrary];
  });
  return sReadOnlyTestPatchLibrary;
}

+ (instancetype)loadTestPatchLibrary
{
  return [self loadTestPatchLibraryWithPatchesAtPaths:nil];
}

+ (instancetype)loadTestPatchLibraryWithPatchesAtPaths:(NSArray<NSString *> *)paths
{
  return [self loadTestPatchLibraryWithPatchesAtPaths:paths intoLibrarySource:DEPatchLibrarySourceTypeCore];
}

+ (instancetype)loadTestPatchLibraryWithPatchesAtPaths:(NSArray<NSString *> *)paths
                                     intoLibrarySource:(DEPatchLibrarySourceType)librarySourceType
{
  DEPatchLibrary *patchLibrary = [[[self class] alloc] initAndLoadBuiltins:YES];

  // Optionally load any patches from compositions
  if (paths.count) {
    // We will signal this again when we have loaded the last patch.
    dispatch_semaphore_t await = dispatch_semaphore_create(0);

    NSMutableArray<DEPatchLibraryMain *> *loadedPatches = [NSMutableArray new];

    DEPatchLibrarySource *patchLibrarySource = [DEPatchLibrarySource sourceWithName:@"other"
                                                                            baseURL:nil
                                                                         sourceType:librarySourceType];

    DEPatchLoader *l = [DEPatchLoader new];

    for (NSString *path in paths) {
      NSURL *url = [[NSBundle bundleForClass:self.class] URLForResource:path withExtension:nil subdirectory:@"Patches"];
      [l deserializeLibraryPatch:url
                      fromSource:patchLibrarySource
                      completion:^(NSArray<DEPatchLibraryMain *> *models, DEFileMetadata *metadata, NSError *error) {
                        DECReportMustFixIfMainThread(); // Avoid deadlock.

                        // NOTE: This is all called back on a non-main serial thread, so it is safe to mutate the array.
                        NSCAssert(models.count && !error, @"Failed to load composition patch.");
                        [loadedPatches addObjectsFromArray:models];

                        // Signal if this is the last patch to load.
                        if (loadedPatches.count == paths.count) {
                          dispatch_semaphore_signal(await);
                        }
                      }];
    }

    // Wait for all resources to have loaded.
    bool ok = dispatch_semaphore_wait(await, dispatch_time(DISPATCH_TIME_NOW, 1000 * NSEC_PER_MSEC)) == 0;
    DEReportMustFixIfNot(ok, @"Timed out loading composition patch.");

    for (DEPatchLibraryMain *loadedPatch in loadedPatches) {
      [patchLibrary registerLibraryMain:loadedPatch system:nil];
    }
  }

  return patchLibrary;
}

@end
