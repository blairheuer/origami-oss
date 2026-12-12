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

#import <Foundation/Foundation.h>

#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextStyleModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEPatchUpgradeItemCategoryMatchHandler)(NSString *category);
typedef void (^DEPatchUpgradeItemPatchLibraryMainMatchHandler)(DEPatchLibraryMain *patchLibraryMain);
typedef void (^DEPatchUpgradeItemStyledSystemInfoMatchHandler)(DEStyledSystemInfo *styledSystemInfo, NSString *system);
typedef void (^DEPatchUpgradeItemColorStyleModelMatchHandler)(DEColorStyleModel *colorStyleModel);
typedef void (^DEPatchUpgradeItemTextStyleModelMatchHandler)(DETextStyleModel *textStyleModel);

D_FINAL_CLASS
@interface DEPatchUpgradeItem : NSObject <NSCopying>

+ (instancetype)categoryWithCategory:(NSString *)category NS_SWIFT_NAME(category(category:));
+ (instancetype)colorStyleModelWithColorStyleModel:(DEColorStyleModel *)colorStyleModel
  NS_SWIFT_NAME(colorStyleModel(colorStyleModel:));
+ (instancetype)patchLibraryMainWithPatchLibraryMain:(DEPatchLibraryMain *)patchLibraryMain
  NS_SWIFT_NAME(patchLibraryMain(patchLibraryMain:));
+ (instancetype)styledSystemInfoWithStyledSystemInfo:(DEStyledSystemInfo *)styledSystemInfo
                                              system:(NSString *)system
  NS_SWIFT_NAME(styledSystemInfo(styledSystemInfo:system:));
+ (instancetype)textStyleModelWithTextStyleModel:(DETextStyleModel *)textStyleModel
  NS_SWIFT_NAME(textStyleModel(textStyleModel:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchCategory:(nullable NS_NOESCAPE DEPatchUpgradeItemCategoryMatchHandler)categoryMatchHandler
     patchLibraryMain:(nullable NS_NOESCAPE DEPatchUpgradeItemPatchLibraryMainMatchHandler)patchLibraryMainMatchHandler
     styledSystemInfo:(nullable NS_NOESCAPE DEPatchUpgradeItemStyledSystemInfoMatchHandler)styledSystemInfoMatchHandler
      colorStyleModel:(nullable NS_NOESCAPE DEPatchUpgradeItemColorStyleModelMatchHandler)colorStyleModelMatchHandler
       textStyleModel:(nullable NS_NOESCAPE DEPatchUpgradeItemTextStyleModelMatchHandler)textStyleModelMatchHandler
  NS_SWIFT_NAME(match(category:patchLibraryMain:styledSystemInfo:colorStyleModel:textStyleModel:));

@end

NS_ASSUME_NONNULL_END
