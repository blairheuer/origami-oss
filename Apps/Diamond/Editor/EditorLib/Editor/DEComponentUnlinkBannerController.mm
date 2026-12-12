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

#import "DEComponentUnlinkBannerController.h"

#import <DEView/DESafeAreaContainerView.h>

@implementation DEComponentUnlinkBannerController {
  DEComponentUnlinkBannerView *_bannerView;
  __weak id<DEComponentUnlinkBannerViewDelegate> _delegate;
}

- (instancetype)initWithDelegate:(id<DEComponentUnlinkBannerViewDelegate>)delegate
{
  if (self = [super initWithNibName:nil bundle:nil]) {
    _delegate = delegate;
    _bannerView = [[DEComponentUnlinkBannerView alloc] initWithDelegate:_delegate];
  }
  return self;
}

- (void)loadView
{
  if (@available(macOS 26.0, *)) {
    // On Tahoe+ we need to wrap this in our safe area container
    self.view = [DESafeAreaContainerView new];
    [self.view addSubview:_bannerView];
  } else {
    self.view = _bannerView;
  }
}

- (void)setLibraryName:(NSString *)libraryName
{
  _bannerView.libraryName = libraryName;
}

- (void)shakeBanner:(SEL)sender
{
  [_bannerView shakeBanner];
}

- (void)dealloc
{
}

#pragma mark DEModelObserver

- (void)modelController:(DEModelController *)modelController
  didCommitValueForPortId:(DEIdentifier)portID
              commitValue:(nullable DEValue *)value
                 oldValue:(nullable DEValue *)oldValue
{
}

- (void)modelController:(DEModelController *)modelController
      didLoadSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController
   didUpdateComposition:(DEComposition *)updatedComposition
               withDiff:(DECompositionDiff *)diff
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateLayerLoopCounts:(DIdentifierDictionary<NSNumber *> *)layerLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdatePatchLoopCounts:(DIdentifierDictionary<NSNumber *> *)patchLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController didUpdateResources:(DEResourceManager *)resourceManager
{
}

- (void)modelController:(DEModelController *)modelController
    didUpdateSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelControllerDidAttemptToEditExternalComponent:(DEModelController *)modelController
{
  [_bannerView shakeBanner];
}

- (void)modelControllerDidUpdateExecutionContext:(DEModelController *)modelController
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateBackwardsEdges:(NSArray<DEConnectionModel *> *)backwardsEdges
{
}

- (void)modelController:(DEModelController *)modelController didUpdateErrorPatches:(NSArray<NSNumber *> *)errorPatches
{
}

- (void)modelController:(DEModelController *)modelController didUpdateLoopedPorts:(NSSet<NSNumber *> *)loopedPorts
{
}

- (void)modelController:(DEModelController *)modelController
      didAddConnections:(NSArray<DEConnectionModel *> *)connections
{
}

- (void)modelController:(DEModelController *)modelController
   didRemoveConnections:(NSArray<DEConnectionModel *> *)connections
{
}

#pragma mark - DEEditorBannerController

- (void)setBannerInterface:(id<DEEditorBannerControllerInterface>)interface
{
  // We don't need this yet
}

- (CGFloat)bannerHeightForWidth:(CGFloat)width
{
  return _bannerView.calculatedHeight;
}

@end
