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

#import <EditorLib/DEStyle.h>
#import <Model/DEPatchType.h>

#import "DELayerIconDescriptor.h"

@class DEPatchContainer;
@class DEPatchInstance;
@class DESystemLookup;

@interface NSImage (LayerIcons)

+ (NSImage *)de_imageForPrototype:(NSString *)prototype
                         platform:(NSString *)platform
                           system:(NSString *)system
                             type:(DEPatchType)type
                     systemLookup:(DESystemLookup *)systemLookup
                        inContext:(DEPreviewContext)context
                            scale:(CGFloat)scale;

+ (NSImage *)de_layerIconFromBundleWithName:(NSString *)imageName;
+ (NSImage *)de_layerIconFromSFSymbolWithName:(NSString *)name;

+ (NSImage *)de_imageForPatchInstance:(DEPatchInstance *)patch
                         systemLookup:(DESystemLookup *)systemLookup
                            inContext:(DEPreviewContext)context
                                scale:(CGFloat)scale;

+ (NSImage *)de_imageForPatchContainer:(DEPatchContainer *)patch
                          systemLookup:(DESystemLookup *)systemLookup
                             inContext:(DEPreviewContext)context
                                 scale:(CGFloat)scale;

+ (NSImage *)de_blankLayerPreviewIconInContext:(DEPreviewContext)context;

+ (NSImage *)de_cachedLayerIconNamed:(NSString *)name
                      previewContext:(DEPreviewContext)context
                        isFromSystem:(BOOL)isFromSystem;

@end
