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

#ifndef DE_DEDefaultPatchView_h
#define DE_DEDefaultPatchView_h

#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Utils/DDefines.h>

#import "DEPatchView.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_OPTIONS(NSUInteger, DEPatchViewDirtyFlag) {
  DEPatchViewDirtyFlagClean = 0,
  DEPatchViewDirtyFlagPortViews = 1 << 0,
  DEPatchViewDirtyFlagLayerPorts = 1 << 1,
  DEPatchViewDirtyFlagTitleAndPortsLayout = 1 << 2,
  DEPatchViewDirtyFlagAll = UINT32_MAX,
};

@interface DEDefaultPatchView : DEPatchView <DEPortValueObserver> {
@protected
  NSTextField *_headerTextField;
}

D_INIT_AND_NEW_UNAVAILABLE

- (void)recreateInputPortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout;
- (void)recreateOutputPortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout;
- (void)updateAllViewContentsScale;
- (void)remeasureTitleAndBackground:(DEDefaultPatchViewLayout *)patchLayout;
- (void)changeHeaderEditableIfNecessary;
- (void)updateTitleAndSubtitleIfNecessary:(DEDefaultPatchViewLayout *)patchLayout;
- (void)updateInfoDrawerVisibility;

@property (nonatomic, readonly) CALayer *headerBackgroundLayer;
@property (nonatomic, readonly) CALayer *previewLayer;
@property (nonatomic, readonly) CGFloat maxPortPairWidth;
@property (nonatomic, readonly) CGFloat totalPortHeights;
@property (nonatomic, readonly, assign) DEPatchViewDirtyFlag howDirtyAmI;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DEDefaultPatchView_h
