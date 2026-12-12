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

#ifndef DE_DECanvasScreenStateCreator_h
#define DE_DECanvasScreenStateCreator_h

#import <Model/DEIdentifier.h>
#import <Utils/DPair.h>

@class DECanvasEditorData;
@class DEDeviceInfo;
@class DEInsertionModel;
@class DEPatchInstance;
@class DEPatchLibrary;

@protocol DEMainLookup;

NS_ASSUME_NONNULL_BEGIN

@interface DECanvasScreenStateCreator : NSObject

+ (NSString *)layerPrototypeForArtboardWithPlatform:(NSString *)platform;

+ (nullable DEInsertionModel *)modelByCreatingArtboardForLayer:(DEPatchInstance *)layer
                                             suggestedPosition:(CGPoint)position
                                currentContainerInsertionModel:(DEInsertionModel *)current
                                                  absoluteSize:(CGSize)size;

+ (nullable DPair<DEInsertionModel *, DECanvasEditorData *> *)
  modelByCreatingScreenWithPosition:(CGPoint)suggestedPosition
     currentContainerInsertionModel:(DEInsertionModel *)current
                    currentNameList:(nullable NSArray<NSString *> *)nameList
                       patchLibrary:(DEPatchLibrary *)patchLibrary
                             device:(DEDeviceInfo *)device
                         mainLookup:(nullable id<DEMainLookup>)mainLookup;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasScreenStateCreator_h
