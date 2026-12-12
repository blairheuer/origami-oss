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

#import <Model/DEIdentifier.h>
#import <PixelcloudCore/DEPixelcloudFiles.h>

@protocol DEEditorViewControllerInterface;

NS_ASSUME_NONNULL_BEGIN

@interface DESpecKitFileGenerator : NSObject

+ (void)filesWithDesiredFileName:(NSString *)desiredFileName
      selectedArtboardsAndStates:(nullable NSArray<NSNumber *> *)selectedArtboardsAndStates
                editorController:(id<DEEditorViewControllerInterface>)editorController
                        callback:(void (^)(DEPixelcloudFiles *_Nullable specKitFiles))callback;

@end

NS_ASSUME_NONNULL_END
