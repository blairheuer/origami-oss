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

#import <EditorModel/DEInsertionModel.h>
#import <Model/DEMutationSource.h>
#import <Model/DEPatchType.h>
#import <Model/DEResourceSource.h>
#import <Model/DEValueType.h>

NS_ASSUME_NONNULL_BEGIN

@class DEEditorFocus;
@class DELayer;
@class DEPatchLibrary;
@class DEPatchModel;
@class DEResourceInfo;
@class DEValue;

@protocol DEMainLookup;

@interface DEInsertionModel (Resources)

- (DEInsertionModel *)addLayerWithResourceInfo:(DEResourceInfo *)info
                                         value:(DEValue *)value
                                      position:(CGPoint)position
                                  patchLibrary:(DEPatchLibrary *)library
                                         focus:(DEEditorFocus *)focus
                                mutationSource:(DEMutationSource)mutationSource
                                    mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addLayerWithResourceInfo:(DEResourceInfo *)info
                                         value:(DEValue *)value
                                      position:(CGPoint)position
                                  patchLibrary:(DEPatchLibrary *)library
                                   parentLayer:(DELayer *)parentLayer
                                       atIndex:(NSUInteger)index
                                mutationSource:(DEMutationSource)mutationSource
                                    mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addResourceAsConstantPatchWithResourceInfo:(DEResourceInfo *)info
                                                           value:(DEValue *)value
                                                   graphPosition:(CGPoint)graphPosition
                                                    patchLibrary:(DEPatchLibrary *)library
                                                      mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addResourceAsJavascriptPatchWithResourceInfo:(DEResourceInfo *)info
                                                             value:(DEValue *)value
                                                          position:(CGPoint)position
                                                      patchLibrary:(DEPatchLibrary *)library
                                                        mainLookup:(id<DEMainLookup>)mainLookup
                                                    resourceSource:(DEResourceSource)source
                                                             error:(NSString **)error;

- (DEInsertionModel *)addResourcesAsLoop:(NSArray<DEResourceInfo *> *)resourceInfos
                                  values:(NSArray<DEValue *> *)values
                                    type:(DEValueType)type
                           graphPosition:(CGPoint)graphPosition
                            patchLibrary:(DEPatchLibrary *)library
                              mainLookup:(id<DEMainLookup>)mainLookup
                                outPatch:(DEPatchModel **)outPatch;

@end

NS_ASSUME_NONNULL_END
