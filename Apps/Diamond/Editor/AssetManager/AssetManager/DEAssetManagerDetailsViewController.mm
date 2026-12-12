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

#import "DEAssetManagerDetailsViewController.h"

#import <Model/DEResourceInfo.h>

#import "DEAssetManagerDetailsView.h"
#import "DEAssetManagerImageFetcher.h"

@interface DEAssetManagerDetailsViewController ()
@property (strong) DEAssetManagerDetailsView *view;
@end

@implementation DEAssetManagerDetailsViewController

@dynamic view;

- (instancetype)init
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  self.view = [[DEAssetManagerDetailsView alloc] initWithFrame:NSZeroRect];

  return self;
}

- (void)setDetailsForAssets:(NSArray<DEResourceInfo *> *)assets
          usingImageFetcher:(DEAssetManagerImageFetcher *)imgFetcher
         usingResourceUsage:(nullable DEResourceUsage *)usage
{
  [self.view setDetailsForAssets:assets usingImageFetcher:imgFetcher usingResourceUsage:usage];
}

@end
