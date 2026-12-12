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

#import "DEFontsHUDController.h"

#import "DEFontsViewController.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEFontsHUDController {
  DEFontsViewController *_fontsViewController;
}

- (instancetype)initWithDocument:(DEDocument *)document
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _fontsViewController = [[DEFontsViewController alloc] initWithDocument:document];
  return self;
}

- (void)loadView
{
  self.view = _fontsViewController.view;
}

#pragma mark - DEBottomHUDSurface

- (NSString *)title
{
  return NSLocalizedString(@"Fonts", @"Title of the Fonts tab in the bottom HUD");
}

- (NSImage *)tabIcon
{
  return [NSImage imageWithSystemSymbolName:@"textformat"
                   accessibilityDescription:@"Tab icon of the Fonts drawer in the bottom HUD"]
    ?: [NSImage new];
}

- (NSUInteger)assetsTotalSize
{
  return 0;
}

- (void)setHUDAPI:(id<DEBottomHUDSurfaceAPI>)HUDAPI
{
}

@end

NS_ASSUME_NONNULL_END
