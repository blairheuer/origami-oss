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

#import "DEContainerPatchLayouts.h"

#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEPatchViewLayout+Utils.h>
#import <EditorLib/DEStyle.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchPrototypeNameLookup.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEContainerPatchLayouts

+ (BOOL)isPatchShownInPatchEditor:(DEPatchInstance *)patch
{
  return patch.type != DEPatchTypeLayer && !(patch.editorData.hidden && !DEPreferences.showHiddenPatchesAndPorts);
}

+ (CGSize)layoutSizeForPatch:(DEPatchInstance *)patch portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
{
  DEPortModel *const sizePort = patch.isComment ? [patch findInputPortWithTag:DECommentPortTagSize] : nil;
  if (!sizePort) {
    return CGSizeZero;
  }
  DEValue *const value = portValues[@(sizePort.identifier)];
  if (!value) {
    return CGSizeZero;
  }
  const DEFloatVec2 size = value.floatVec2Value;
  return CGSizeMake(size.x, size.y);
}

+ (DEPatchViewLayout *)layoutForPatch:(DEPatchInstance *)patch
                               origin:(CGPoint)origin
                                 size:(CGSize)size
                  prototypeNameLookup:(nullable DEPatchPrototypeNameLookup *)prototypeNameLookup
                       layoutDelegate:(nullable id<DEPatchViewLayoutDelegate>)layoutDelegate
{
  return [[[DEPatchViewLayout layoutForPatch:patch] alloc] initWithPatch:patch
                                                                  origin:origin
                                                                    size:size
                                                                   title:nil
                                                                subtitle:nil
                                                                typeName:nil
                                                           prototypeName:[prototypeNameLookup nameForPatch:patch]
                                                          layoutDelegate:layoutDelegate];
}

+ (DIdentifierDictionary<DEPatchViewLayout *> *)
  layoutsForContainer:(DEPatchContainer *)container
           portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
  prototypeNameLookup:(nullable DEPatchPrototypeNameLookup *)prototypeNameLookup
       layoutDelegate:(nullable id<DEPatchViewLayoutDelegate>)layoutDelegate
{
  DIdentifierMutableDictionary<DEPatchViewLayout *> *const layouts = [DIdentifierMutableDictionary new];
  for (DEPatchInstance *patch in container.patchGraph.patches) {
    if (![self isPatchShownInPatchEditor:patch]) {
      continue;
    }
    const CGPoint position = patch.editorData.position;
    layouts[patch.identifier] =
      [self layoutForPatch:patch
                     origin:CGPointMake(position.x * DEGraphGrid.width, position.y * DEGraphGrid.height)
                       size:[self layoutSizeForPatch:patch portValues:portValues]
        prototypeNameLookup:prototypeNameLookup
             layoutDelegate:layoutDelegate];
  }
  return layouts.immutableCopy;
}

@end

NS_ASSUME_NONNULL_END
