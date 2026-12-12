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

#import "DEEditorFocus+Constructors.h"

#import <Model/DETextAttributesModel.h>

#define CACHED_FOCUS(__initializer__)                                                                                  \
  ({                                                                                                                   \
    static DEEditorFocus *focus;                                                                                       \
    static dispatch_once_t onceToken;                                                                                  \
    dispatch_once(&onceToken, ^{                                                                                       \
      focus = __initializer__;                                                                                         \
    });                                                                                                                \
    focus;                                                                                                             \
  })

@implementation DEEditorFocus (Constructors)

+ (instancetype)graph
{
  return CACHED_FOCUS([[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                                        target:DEEditorFocusTargetNone
                                               selectedPatches:@[]
                                                  selectedPort:DEIdentifierInvalid
                                         selectedPortComponent:NSNotFound
                                           selectedCanvasState:DEIdentifierInvalid
                                             selectedTextRange:DEMaxRange
                                                       context:nil]);
}

+ (instancetype)graphPatch:(DEIdentifier)patch
{
  return [self.class graphPatches:@[ @(patch) ]];
}

+ (instancetype)graphPatches:(NSArray<NSNumber *> *)patches
{
  if (patches.count) {
    return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                             target:DEEditorFocusTargetPatch
                                    selectedPatches:patches
                                       selectedPort:DEIdentifierInvalid
                              selectedPortComponent:NSNotFound
                                selectedCanvasState:DEIdentifierInvalid
                                  selectedTextRange:DEMaxRange
                                            context:nil];
  } else {
    return [self graph];
  }
}

+ (instancetype)graphPatchTitle:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                           target:DEEditorFocusTargetPatchTitle
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

+ (instancetype)graphPort:(DEIdentifier)port onPatch:(DEIdentifier)patch isInput:(BOOL)isInput
{
  return [[DEEditorFocus alloc]
        initWithResponder:DEEditorResponderPatchEditor
                   target:isInput ? DEEditorFocusTargetInputPortDot : DEEditorFocusTargetOutputPortDot
          selectedPatches:@[ @(patch) ]
             selectedPort:port
    selectedPortComponent:NSNotFound
      selectedCanvasState:DEIdentifierInvalid
        selectedTextRange:DEMaxRange
                  context:nil];
}

+ (instancetype)graphPortValue:(DEIdentifier)port onPatch:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                           target:DEEditorFocusTargetInputPortValue
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:port
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

+ (instancetype)graphSubportValue:(NSUInteger)subport port:(DEIdentifier)port onPatch:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                           target:DEEditorFocusTargetInputPortValue
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:port
                            selectedPortComponent:subport
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

+ (instancetype)graphSearch
{
  return CACHED_FOCUS([[DEEditorFocus alloc] initWithResponder:DEEditorResponderPatchEditor
                                                        target:DEEditorFocusTargetSearchBar
                                               selectedPatches:@[]
                                                  selectedPort:DEIdentifierInvalid
                                         selectedPortComponent:NSNotFound
                                           selectedCanvasState:DEIdentifierInvalid
                                             selectedTextRange:DEMaxRange
                                                       context:nil]);
}

#pragma mark - Layers/Canvas Focus

+ (instancetype)layers
{
  return CACHED_FOCUS([[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                                        target:DEEditorFocusTargetNone
                                               selectedPatches:@[]
                                                  selectedPort:DEIdentifierInvalid
                                         selectedPortComponent:NSNotFound
                                           selectedCanvasState:DEIdentifierInvalid
                                             selectedTextRange:DEMaxRange
                                                       context:nil]);
}

+ (instancetype)canvasState:(DEIdentifier)state patchID:(DEIdentifier)patchID
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetCanvasState
                                  selectedPatches:patchID == DEIdentifierInvalid ? @[] : @[ @(patchID) ]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:state
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

+ (instancetype)canvasStateTitle:(DEIdentifier)state patchID:(DEIdentifier)patchID context:(id)context
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetCanvasStateTitle
                                  selectedPatches:patchID == DEIdentifierInvalid ? @[] : @[ @(patchID) ]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:state
                                selectedTextRange:DEMaxRange
                                          context:context];
}

+ (instancetype)layerPatch:(DEIdentifier)patch
{
  return [self layerPatches:@[ @(patch) ]];
}

+ (instancetype)layerPatches:(NSArray *)patches
{
  if (patches.count) {
    return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                             target:DEEditorFocusTargetPatch
                                    selectedPatches:patches
                                       selectedPort:DEIdentifierInvalid
                              selectedPortComponent:NSNotFound
                                selectedCanvasState:DEIdentifierInvalid
                                  selectedTextRange:DEMaxRange
                                            context:nil];
  } else {
    return [self layers];
  }
}

+ (instancetype)layerPatchTitle:(DEIdentifier)patch context:(id)context
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetPatchTitle
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:context];
}

+ (instancetype)layerPortValue:(DEIdentifier)port onPatch:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetInputPortValue
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:port
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

+ (instancetype)layerSubportValue:(NSUInteger)subport port:(DEIdentifier)port onPatch:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetInputPortValue
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:port
                            selectedPortComponent:subport
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

+ (instancetype)textSelection:(NSRange)selectionRange onPatch:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetText
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:selectionRange
                                          context:nil];
}

#pragma mark - Viewer Focus

+ (instancetype)viewer
{
  return CACHED_FOCUS([[DEEditorFocus alloc] initWithResponder:DEEditorResponderViewer
                                                        target:DEEditorFocusTargetNone
                                               selectedPatches:@[]
                                                  selectedPort:DEIdentifierInvalid
                                         selectedPortComponent:NSNotFound
                                           selectedCanvasState:DEIdentifierInvalid
                                             selectedTextRange:DEMaxRange
                                                       context:nil]);
}

#pragma mark - Layer Search View Focus

+ (instancetype)layerSearchWithSelectedLayerPatch:(DEIdentifier)patch
{
  return [[DEEditorFocus alloc] initWithResponder:DEEditorResponderLayers
                                           target:DEEditorFocusTargetLayerSearchResult
                                  selectedPatches:@[ @(patch) ]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

@end
