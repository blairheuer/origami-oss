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
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEPatchContainer;
@class DEPatchInstance;
@class DEPatchPrototypeNameLookup;
@class DEPatchViewLayout;
@class DEValue;
@protocol DEPatchViewLayoutDelegate;

NS_ASSUME_NONNULL_BEGIN

/**
 How the patch editor lays out a container's patches, from the model alone. DEPatchEditorView builds its layouts with
 these, and anything that needs patch frames without a patch editor (comment membership) builds them the same way.
 */
D_FINAL_CLASS
@interface DEContainerPatchLayouts : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Whether the patch editor shows the patch: layers never, hidden patches only with the debug preference.
+ (BOOL)isPatchShownInPatchEditor:(DEPatchInstance *)patch;

/// A comment's size is its Size value in `portValues`; every other patch sizes itself (CGSizeZero).
+ (CGSize)layoutSizeForPatch:(DEPatchInstance *)patch portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues;

/// The layout of one patch, with the layout subclass the patch editor uses for it.
+ (DEPatchViewLayout *)layoutForPatch:(DEPatchInstance *)patch
                               origin:(CGPoint)origin
                                 size:(CGSize)size
                  prototypeNameLookup:(nullable DEPatchPrototypeNameLookup *)prototypeNameLookup
                       layoutDelegate:(nullable id<DEPatchViewLayoutDelegate>)layoutDelegate;

/// The layouts of every patch the patch editor shows in the container, in graph coordinates (position × DEGraphGrid).
+ (DIdentifierDictionary<DEPatchViewLayout *> *)
  layoutsForContainer:(DEPatchContainer *)container
           portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
  prototypeNameLookup:(nullable DEPatchPrototypeNameLookup *)prototypeNameLookup
       layoutDelegate:(nullable id<DEPatchViewLayoutDelegate>)layoutDelegate;

@end

NS_ASSUME_NONNULL_END
