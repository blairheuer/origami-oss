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

#import <EditorLib/DESystemBuilderLogLevel.h>
#import <Utils/DDefines.h>

@class DESystemMakerCompositionBundle;
@class DESystemMakerModel;

NS_ASSUME_NONNULL_BEGIN

/* Helper class to take a system maker and package into an origami-system */
@interface DESystemBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithSystemMaker:(DESystemMakerModel *)systemMaker
                     cacheDirectory:(NSURL *)cacheDirectory
            rootPatchesByIdentifier:(NSDictionary<NSNumber *, DESystemMakerCompositionBundle *> *)patchAndValues
  NS_DESIGNATED_INITIALIZER;

- (void)packageSystemAndWriteToURL:(NSURL *)URL
                          progress:(nullable void (^)(CGFloat progress))progress
                       information:(nullable void (^)(NSString *message, DESystemBuilderLogLevel messageLevel))info
                        completion:(void (^)(NSError *_Nullable error))completion;

- (void)cancelExport;

@end

NS_ASSUME_NONNULL_END
