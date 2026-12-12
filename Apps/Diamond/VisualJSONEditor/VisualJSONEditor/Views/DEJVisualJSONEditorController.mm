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

#import "DEJVisualJSONEditorController.h"

#import "DEJColorPlugin.h"
#import "DEJDocument.h"
#import "DEJImagePlugin.h"
#import "DEJNode.h"
#import "DEJOutlineViewController.h"
#import "DEJPluginRegistry.h"

@implementation DEJVisualJSONEditorController {
  DEJOutlineViewController *_outlineViewController;
}

+ (void)registerBuiltInPlugins
{
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
    [registry registerPlugin:[[DEJColorPlugin alloc] init]];
    [registry registerPlugin:[[DEJImagePlugin alloc] init]];
  });
}

- (instancetype)initWithNibName:(NSNibName)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil
{
  if (self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil]) {
    [DEJVisualJSONEditorController registerBuiltInPlugins];
    _outlineViewController = [[DEJOutlineViewController alloc] init];

    auto __weak weakSelf = self;
    _outlineViewController.tabIndexDidChange = ^(NSUInteger index) {
      [weakSelf _handleTabIndexDidChange:index];
    };
  }
  return self;
}

- (void)loadView
{
  self.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 600, 400)];

  [self addChildViewController:_outlineViewController];
  _outlineViewController.view.frame = self.view.bounds;
  _outlineViewController.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self.view addSubview:_outlineViewController.view];
}

#pragma mark - Properties

- (void)setSelectedTabIndex:(NSUInteger)selectedTabIndex
{
  _selectedTabIndex = selectedTabIndex;
  _outlineViewController.initialTabIndex = selectedTabIndex;
}

- (void)_handleTabIndexDidChange:(NSUInteger)index
{
  _selectedTabIndex = index;
  [self.delegate visualJSONEditor:self didSelectTabAtIndex:index];
}

- (void)setReadOnly:(BOOL)readOnly
{
  _outlineViewController.readOnly = readOnly;
}

- (BOOL)isReadOnly
{
  return _outlineViewController.isReadOnly;
}

- (void)setOpaqueValueProvider:(id<DEJOpaqueValueProvider>)opaqueValueProvider
{
  _outlineViewController.opaqueValueProvider = opaqueValueProvider;
}

- (id<DEJOpaqueValueProvider>)opaqueValueProvider
{
  return _outlineViewController.opaqueValueProvider;
}

- (void)setJsonString:(NSString *)jsonString
{
  if (jsonString.length == 0) {
    _outlineViewController.document = [DEJDocument documentWithObject:[NSNull null]];
    return;
  }

  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];
  NSError *error = nil;
  DEJDocument *document = [DEJDocument documentWithData:data error:&error];
  if (document != nil) {
    _outlineViewController.document = document;
  }
}

- (NSString *)jsonString
{
  [_outlineViewController commitPendingEdits];
  return [_outlineViewController.document jsonString];
}

- (void)setJsonObject:(id)jsonObject
{
  if (jsonObject == nil) {
    _outlineViewController.document = [DEJDocument documentWithObject:[NSNull null]];
    return;
  }

  _outlineViewController.document = [DEJDocument documentWithObject:(id _Nonnull)jsonObject];
}

- (id)jsonObject
{
  [_outlineViewController commitPendingEdits];
  DEJNode *root = _outlineViewController.document.rootNode;
  if (root == nil || root.type == DEJNodeTypeNull) {
    return nil;
  }
  id result = [root jsonObject];
  return result;
}

#pragma mark - Undo

- (NSUndoManager *)undoManager
{
  return _outlineViewController.undoManager;
}

@end
