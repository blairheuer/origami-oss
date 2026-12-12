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

#import "DESharedPatchLoader.h"

#import <Common/DPlatforms.h>
#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocumentUpdater.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DESharedPatchLibrary.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <QPLOrigamiStudioModule/QPLOrigamiStudioModule.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/defs.h>
#import <perflogger/c_api/qpl.h>
#import <perfloggerbase/ActionIds.h>

#import "DEPatchLibrary.h"
#import "DEPatchLoader.h"
#import "DESharedPatchLibrary.h"
#import "DESharedStyledSystems.h"

NSString *const DESharedPatchLoadCompleteNotification = @"DESharedPatchLoadCompleteNotification";

@implementation DESharedPatchLoader {
  DEPatchLoader *_patchLoader;
  NSURL *_cacheDirectory;
  DESharedPatchLoaderCompletion _completion;
}

+ (instancetype)sharedLoader
{
  static DESharedPatchLoader *loader;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    loader = [[self alloc] init];
  });
  return loader;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _patchLoader = [DEPatchLoader new];
  _sharedStyledSystems = [DESharedStyledSystems new];
  return self;
}

typedef NSDictionary<NSString *, NSDictionary *> MetadataPrototypeMap;
typedef NSDictionary<DEPatchLibrarySource *, NSArray<DEPatchLibraryMain *> *> SourceLibraryMainMap;
typedef NSDictionary<DEPatchLibrarySource *, DESystemInfoModel *> SourceSystemInfoMap;
typedef NSDictionary<NSURL *, NSArray<DEPatchLibraryMain *> *> URLLibraryMainMap;

- (void)loadSystemDocumentAtURL:(NSURL *)URL completion:(void (^_Nullable)(NSArray<NSError *> *errors))completion
{
  auto __weak weakSelf = self;
  [_patchLoader loadSystemDocumentAtURL:URL
                             completion:^(DEPatchLibrarySource *source,
                                          DESystemInfoModel *systemModel,
                                          NSArray<DEPatchLibraryMain *> *libraryMains,
                                          NSArray<NSError *> *errors) {
                               if (auto strongSelf = weakSelf) {
                                 [strongSelf->_sharedStyledSystems registerSystem:systemModel];

                                 DEPatchLibrary *patchLibrary = [DEPatchLibrary sharedLibrary];
                                 [patchLibrary registerLibraryPatchGroup:^{
                                   for (DEPatchLibraryMain *main in libraryMains) {
                                     [patchLibrary registerLibraryMain:main system:systemModel];
                                   }
                                 }];
                                 if (completion) {
                                   completion(errors);
                                 }
                               }
                             }];
}

- (void)loadPatchesWithCompletion:(nullable DESharedPatchLoaderCompletion)completion
             foundOutdatedPatches:(nullable DEFoundOutdatedPatchCompletion)outdatedPatchesFound
{
  _completion = [completion copy];
  DEReportMustFixIfNotMainThread();
  QPLMarkerStart(QPLOrigamiStudioModule.PATCH_LIBRARY_LOAD, kQPLDefaultInstanceKey);
  // We assume that if we are here with this set that we need more debug info
  BOOL verboseLog = DEPreferences.preventLoadingPatchLibrary;
  _loadingSources = YES;
  [self _postLoadStateUpdateNotification];

  DEDocumentUpdater *const documentUpdater = [DEDocumentUpdater sharedInstance];

  auto __weak weakSelf = self;
  [_patchLoader loadPatchSources:[DESharedPatchLibrary sharedLibrary].currentSources
    verboseLog:verboseLog
    withCompletion:^(SourceLibraryMainMap *sourcePatchMap,
                     SourceSystemInfoMap *sourceSystemInfoMap,
                     URLLibraryMainMap *URLPatchesMap,
                     NSDictionary<NSURL *, DEFileMetadata *> *metadataByURL) {
      [weakSelf _onLoadCompleteNotificationWithPatches:sourcePatchMap systemInfo:sourceSystemInfoMap];

      if (const uint32_t minimumAllowedVersion =
            static_cast<uint32_t>(diamond::engine::OrigamiFileVersionWarningMinimumToUpdate);
          minimumAllowedVersion > 0) {
        for (DEPatchLibrarySource *source in [sourcePatchMap allKeys]) {
          if (source.type == DEPatchLibrarySourceTypeUser || source.type == DEPatchLibrarySourceTypeShared) {
            for (NSURL *patchURL in URLPatchesMap.allKeys) {
              DEFileMetadata *const metadata = metadataByURL[patchURL];
              if (metadata != nil && metadata.fileVersion < minimumAllowedVersion) {
                [documentUpdater recordLibraryURLForUpdate:source.baseURL patchURL:patchURL];
                outdatedPatchesFound(YES);
              }
            }
          }
        }
      }
    }
    finalCompletion:^{
      if (auto strongSelf = weakSelf) {
        strongSelf->_loadingSources = NO;
        [[DEPatchLibrary sharedLibrary] validateRuntimeTypesOfPatchLibrary];
        [strongSelf _postLoadStateUpdateNotification];
      }
    }];
}

- (void)_onLoadCompleteNotificationWithPatches:(SourceLibraryMainMap *)sourcePatchMap
                                    systemInfo:(SourceSystemInfoMap *)sourceSystemInfoMap
{

  DEPatchLibrary *patchLibrary = [DEPatchLibrary sharedLibrary];

  [patchLibrary registerLibraryPatchGroup:^{
    [sourcePatchMap enumerateKeysAndObjectsUsingBlock:^(
                      DEPatchLibrarySource *source, NSArray<DEPatchLibraryMain *> *libraryMains, BOOL *stop) {
      DESystemInfoModel *system = sourceSystemInfoMap[source];
      for (DEPatchLibraryMain *main in libraryMains) {
        [patchLibrary registerLibraryMainAndOverrideInstanceValues:main system:system source:source];
      }
    }];
  }];

  if (DEPreferences.groupsStartWithLayoutEnabled) {
    [patchLibrary addOverrideValue:[DEValue valueWithBool:DEPreferences.groupsStartWithLayoutEnabled]
                 forPatchPrototype:DEPatchPrototypeLayerGroup
                           portTag:DELayerPortTag::FlexLayoutEnabled];
    [patchLibrary addOverrideValue:[DEValue valueWithBool:DEPreferences.groupsStartWithLayoutEnabled]
                 forPatchPrototype:DEPatchPrototypeScreeniOS
                           portTag:DELayerPortTag::FlexLayoutEnabled];
    [patchLibrary addOverrideValue:[DEValue valueWithBool:DEPreferences.groupsStartWithLayoutEnabled]
                 forPatchPrototype:DEPatchPrototypeScreenAndroid
                           portTag:DELayerPortTag::FlexLayoutEnabled];
  }
}

- (void)_postLoadStateUpdateNotification
{
  if (!_loadingSources) {
    QPLMarkerEnd(QPLOrigamiStudioModule.PATCH_LIBRARY_LOAD, kQPLDefaultInstanceKey, PerfLoggerActions.SUCCESS);

    if (_completion) {
      _completion();
    }
  }
  [[NSNotificationCenter defaultCenter] postNotificationName:DESharedPatchLoadCompleteNotification
                                                      object:self
                                                    userInfo:@{
                                                      @"loadingSources" : @(_loadingSources),
                                                    }];
}

@end
