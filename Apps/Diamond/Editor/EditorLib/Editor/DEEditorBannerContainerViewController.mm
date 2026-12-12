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

#import "DEEditorBannerContainerViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DEView.h>

@interface DEEditorBannerContainerViewController ()
@property DEView *view;
@end

@implementation DEEditorBannerContainerViewController {
  NSMapTable<id<DEEditorBannerController>, NSNumber *> *_visibleByControllerMap;
  NSMutableArray<NSViewController<DEEditorBannerController> *> *_allBannerControllers;
}
@dynamic view;

- (void)loadView
{
  self.view = [DEView new];
}

- (instancetype)init
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _allBannerControllers = [NSMutableArray new];
  _visibleByControllerMap = [NSMapTable weakToStrongObjectsMapTable];
  return self;
}

- (void)registerBannerViewController:(NSViewController<DEEditorBannerController> *)bannerVC
{
  if ([_visibleByControllerMap objectForKey:bannerVC] != nil) {
    DEReportMustFix(@"Banner controller %@ is already registered!", bannerVC);
    return;
  }
  [_allBannerControllers addObject:bannerVC];
  [_visibleByControllerMap setObject:@NO forKey:bannerVC];
  [self addChildViewController:bannerVC];
  [self.view addSubview:bannerVC.view];
  bannerVC.view.hidden = YES;
}

- (void)setBannerVisible:(BOOL)visible forController:(NSViewController<DEEditorBannerController> *)bannerVC
{
  [_visibleByControllerMap setObject:@(visible) forKey:bannerVC];
  bannerVC.view.hidden = !visible;
  [self.view setNeedsLayout];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
  CGFloat yOrigin = 0;
  for (NSViewController<DEEditorBannerController> *vc in _allBannerControllers) {
    // If not visible, skip
    if ([[_visibleByControllerMap objectForKey:vc] isEqualToNumber:@NO]) {
      continue;
    }
    CGFloat height = [vc bannerHeightForWidth:self.view.bounds.size.width];
    vc.view.frame = {{0, yOrigin}, {self.view.bounds.size.width, height}};
    yOrigin += height;
  }
  _calculatedBannerHeight = yOrigin;
  [_delegate bannerDidCalculateHeight:yOrigin];
}

@end
