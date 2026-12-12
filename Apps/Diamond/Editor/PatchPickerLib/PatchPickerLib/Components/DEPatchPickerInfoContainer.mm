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

#import "DEPatchPickerInfoContainer.h"

#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <EditorLib/DEPatchInfoDescriptionWebView.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEBirdLoadingIndicator.h>

@interface DEPatchPickerInfoContainer ()
@end

@implementation DEPatchPickerInfoContainer {
  DEPatchInfoDescriptionWebView *_webView;
  DYContainer *_asyncLoadingContainer;
  DEBirdLoadingIndicator *_birdLoader;
}

- (instancetype)init
{
  return [self initWithFrame:NSZeroRect];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.backgroundColor = [NSColor deWashLightest];

  // Configure the root container's layout
  self.root.alignment = DYAlignmentLeft;
  self.root.direction = DYContainerDirectionHorizontal;

  _webView = [DEPatchInfoDescriptionWebView new];

  _webView.root.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  [self.root addChild:_webView.root];

  // Our async loading container floats and centers content
  DYView *const loadingContainerView = [DYView new];
  loadingContainerView.userInteractionEnabled = NO;
  _asyncLoadingContainer = [DYContainer newWithView:loadingContainerView];
  _asyncLoadingContainer.alignment = DYAlignmentCenter;
  _asyncLoadingContainer.origin = DYPosition.Zero;
  _asyncLoadingContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:_asyncLoadingContainer];
  DYContainer *const contentContainer = [DYContainer newWithView:[DYView new]];
  contentContainer.direction = DYContainerDirectionVertical;
  contentContainer.alignment = DYAlignmentCenter;
  contentContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [_asyncLoadingContainer addChild:contentContainer];
  // Loading icon and label
  _birdLoader = [DEBirdLoadingIndicator new];
  _birdLoader.isDarkMode = NO;
  _birdLoader.useSmallAsset = YES;
  _birdLoader.showWhenNotLoading = YES;
  _birdLoader.size = {32, 32};
  [_birdLoader animateToTintColor:NSColor.systemIndigoColor duration:0];
  [contentContainer addChild:_birdLoader.layoutNode];
  // Label
  DYLabel *const label = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Finding related layers and patches...",
                                                                @"Loading text for AI search")
                                   attributes:@{
                                     NSFontAttributeName : [NSFont systemFontOfSize:NSFont.systemFontSize],
                                     NSForegroundColorAttributeName : NSColor.textColor
                                   }]];
  DYNode *const labelNode = [DYNode newWithView:label];
  // A little hacky but icon size + padding
  labelNode.margins = [DYEdgeInsets Top:48];
  labelNode.size = [DYSize Same:DYDimension.Auto];
  [contentContainer addChild:labelNode];

  return self;
}

- (void)updateWithLibraryInfo:(DEPatchLibraryInfo *)info
                       patchType:(DEPatchType)patchType
                    patchLibrary:(DEPatchLibrary *)patchLibrary
           imagesReadyForDisplay:(BOOL)imagesReadyForDisplay
  pixelcloudLinksReadyForDisplay:(BOOL)pixelcloudLinksReadyForDisplay
                  pixelcloudURLs:(NSDictionary<NSString *, NSString *> *)pixelcloudURLs
                          device:(DEDeviceInfo *)device
{
  _webView.info = info;
  _webView.patchType = patchType;
  _webView.patchLibrary = patchLibrary;
  _webView.imagesReadyForDisplay = imagesReadyForDisplay;
  _webView.pixelcloudLinksReadyForDisplay = pixelcloudLinksReadyForDisplay;
  _webView.pixelcloudURLs = pixelcloudURLs;
  _webView.device = device;
  [self _invalidateLoadingIndicator];
}

- (void)setLoadingAsyncResults:(BOOL)asyncResults
{
  _webView.loadingAsyncResults = asyncResults;
  [self _invalidateLoadingIndicator];
}

- (void)_invalidateLoadingIndicator
{
  _asyncLoadingContainer.enable = _webView.loadingAsyncResults && _webView.info == nil;
  [_birdLoader setLoading:_asyncLoadingContainer.enable];
  [self.root setNeedsLayout];
}

- (void)clear
{
  _webView.info = nil;
  [self _invalidateLoadingIndicator];
}

@end
