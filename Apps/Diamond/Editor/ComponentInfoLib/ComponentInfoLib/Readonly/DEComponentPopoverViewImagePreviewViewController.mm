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

#import "DEComponentPopoverViewImagePreviewViewController.h"

#import <EditorLib/DEResourceManager.h>
#import <Model/DEValue.h>

@interface DEComponentPopoverViewImagePreviewViewController () {
  DEValue *_value;
  DEResourceManager *_resourceManager;
}
@property (nonatomic, strong) NSImageView *view;
@end

@implementation DEComponentPopoverViewImagePreviewViewController
@dynamic view;
@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

- (instancetype)initWithImageValue:(DEValue *)value resourceManager:(DEResourceManager *)resourceManager
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _value = value;
  _resourceManager = resourceManager;

  return self;
}

- (void)loadView
{
  self.view =
    [[NSImageView alloc] initWithFrame:{.size = [_resourceManager aspectRatioPreviewSizeForOpaque:_value.opaqueValue]}];
  self.view.imageScaling = NSImageScaleProportionallyDown;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  self.view.image = [_resourceManager blockMainThreadImageForResourceID:_value.opaqueValue
                                                            previewType:DEResourceManagerImagePreviewTypeFull];
}

@end
