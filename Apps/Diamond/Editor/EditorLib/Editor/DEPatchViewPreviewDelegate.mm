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

#import "DEPatchViewPreviewDelegate.h"

#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEPatchViewLayout+Utils.h>

@implementation DEPatchViewPreviewDelegate {
  DEPatchViewLayout *_layout;
}

- (instancetype)initWithPatch:(DEPatchInstance *)patch
{
  self = [super init];
  if (!self) {
    return nil;
  }

  const Class layoutClass = [DEPatchViewLayout layoutForPatch:patch];
  _layout = [[layoutClass alloc] initWithPatch:patch
                                        origin:NSZeroPoint
                                          size:CGSizeZero
                                         title:nil
                                      subtitle:nil
                                      typeName:nil
                                 prototypeName:nil
                                layoutDelegate:nil];
  return self;
}

- (void)doubleClicked:(NSGestureRecognizer *)gesture patch:(DEIdentifier)patch
{
}

- (void)draggedPatch:(NSGestureRecognizer *)gesture patch:(DEIdentifier)patch
{
}

- (NSMenu *)menuForPatch:(DEIdentifier)patch
{
  return [NSMenu new];
}

- (void)mouseDownOnPatch:(NSGestureRecognizer *)gesture patch:(DEIdentifier)patch
{
}

- (void)mediaPreviewOfType:(DEResourceType)type wasDoubleClickedForPorts:(NSArray<NSNumber *> *)portIdentifiers
{
}

- (void)mediaPreviewRemovedMediaForPort:(DEPortModel *)port
{
}

- (void)mediaPreviewWasUpdatedWithData:(NSData *)data
                                  type:(NSString *)type
                              fileName:(NSString *)fileName
                               forPort:(DEIdentifier)port
{
}

- (void)mediaPreviewWasUpdatedWithURL:(NSURL *)URL forPort:(DEIdentifier)port
{
}

- (NSArray *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type
{
  return @[];
}

- (NSArray *)validPastedDataContentTypesForMediaPreview
{
  return @[];
}

- (void)patchTitleBeganEditing:(DEIdentifier)patch
{
}

- (void)patchTitleEndedEditing:(DEIdentifier)patch withText:(NSString *)text
{
}

- (void)globalWirelessReceiverRemoveConnection:(DEIdentifier)patchIdentifier
{
}

- (void)wirelessReceiver:(DEIdentifier)receiver shouldConnectToBroadcaster:(DEIdentifier)broadcaster
{
}

- (void)wirelessReceiver:(DEIdentifier)receiver shouldFocusBroadcaster:(DEIdentifier)broadcaster
{
}

- (void)wirelessReceiverShouldConnectToGlobalBroadcasterWithType:(DETypeInfo *)broadcasterTypeInfo
                                                         andName:(NSString *)broadcasterName
                                                        forPatch:(DEIdentifier)patchIdentifier
{
}

- (void)repositionPatchWithDelta:(CGPoint)delta forPatch:(DEPatchInstance *)patch
{
}

- (void)doubleClickedPortDot:(NSView *)portDot port:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
}

- (void)draggedPortDot:(NSGestureRecognizer *)gesture
              withView:(NSView *)portView
           gestureTime:(QPLTimestamp)gestureTime
                  port:(DEIdentifier)port
                 patch:(DEIdentifier)patch
                 point:(CGPoint)point
               isInput:(BOOL)isInput
{
}

- (void)mouseDownOnPortDot:(NSView *)portDot port:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
}

- (void)singleClickedPortDot:(NSView *)portDot port:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
}

- (nullable NSMenu *)menuForPortDot:(DEIdentifier)port patch:(DEIdentifier)patch isInput:(BOOL)isInput
{
  return nil;
}

- (void)autoLayoutComment:(DEIdentifier)commentIdentifier
{
}

- (void)autoLayoutSelectedPatches:(nonnull NSArray<NSNumber *> *)patches
{
}

- (void)contextMenuChangeNumberOfInputs:(NSUInteger)inputCount forPatch:(nonnull DEPatchInstance *)patch
{
}

- (void)contextMenuChangeNumberOfOutputs:(NSUInteger)inputCount forPatch:(nonnull DEPatchInstance *)patch
{
}

- (BOOL)canEditCurrentContainer
{
  return NO;
}

- (nullable NSMenu *)contextMenuForNativePatch:(DEIdentifier)patch
{
  return nil;
}

- (BOOL)hasTypeMenuForNativePath:(DEIdentifier)patch
{
  return NO;
}

- (BOOL)isDisplayingExtendedViewForPortController:(nonnull DEPortValueViewController *)portValueViewController
                                   editingSubport:(NSUInteger)editingSubport
{
  return NO;
}

- (BOOL)isTopPatchForHoverEvents:(nonnull DEPatchView *)patchView atPoint:(NSPoint)point
{
  return NO;
}

- (CGPoint)originInEditorPosition:(CGPoint)position
{
  return CGPointZero;
}

- (void)patchLayerPreviewSingleClicked:(DEIdentifier)patch
{
}

- (nonnull DEPatchViewLayout *)patchLayoutByID:(DEIdentifier)patchID
{
  return _layout;
}

- (void)patchPortCountBeganChanging:(DEIdentifier)patch
{
}

- (void)patchPortCountEndedChanging:(DEIdentifier)patch
{
}

- (void)patchClickedDuringInsertion:(DEIdentifier)patch
{
}

- (void)rightClickSelectionForPatch:(DEIdentifier)patch
{
}

- (BOOL)shouldDismissExtendedPortViewUsingMouseLocation:(CGPoint)mouseLocationInWindow
{
  return NO;
}

- (void)showExtendedValue:(nullable DEPortValueViewController *)portValueViewController
           componentIndex:(NSUInteger)componentIndex
                  editing:(BOOL)editing
                    force:(BOOL)force
{
}

- (void)updatePatchEditingPortCountFieldInWindow:(CGPoint)locationInWindow
                                 shouldShowCount:(BOOL)shouldShowCount
                                            text:(nonnull NSAttributedString *)text
{
}

- (void)updatePatchLayout:(nonnull DEPatchViewLayout *)patchViewLayout
{
}

@end
