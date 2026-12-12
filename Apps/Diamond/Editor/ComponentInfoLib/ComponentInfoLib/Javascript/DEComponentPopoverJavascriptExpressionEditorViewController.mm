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

#import "DEComponentPopoverJavascriptExpressionEditorViewController.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Log/DLog.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchInstance+JS.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEJavascriptExpressionEditorView.h"

@interface DEComponentPopoverJavascriptExpressionEditorViewController () <DEJavascriptExpressionEditorViewDelegate> {
  NSString *_expression;
  DEPatchInstance *_instance;
}
@end

@implementation DEComponentPopoverJavascriptExpressionEditorViewController
@dynamic view;
@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

- (instancetype)initWithJavaScriptPatchInstance:(DEPatchInstance *)instance
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _instance = instance;
  _expression = instance.editorData.javascriptExpression;

  return self;
}

- (void)loadView
{
  [super loadView];

  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self setBackgroundColor:[NSColor whiteColor]];
  self.root.identifier = NSStringFromClass(self.class);
  // self.root.paddings = [DYEdgeInsets Top:8.0f];
  self.root.direction = DYContainerDirectionVertical;

  // Editor
  DEJavascriptExpressionEditorView *editorView = [[DEJavascriptExpressionEditorView alloc] initWithFrame:CGRectZero];
  editorView.expression = _expression ?: @"";
  editorView.delegate = self;

  DYNode *editorNode = [DYNode newWithView:(id<DYViewProtocol>)editorView];
  editorNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:48.0f]];
  [self.root addChild:editorNode];

  // Divider
  DYView *dividerView = [DYView new];
  dividerView.backgroundColor = [NSColor deUIBlack05];

  DYNode *dividerNode = [DYNode newWithView:dividerView];
  dividerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1.0f]];
  [self.root addChild:dividerNode];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
}

- (NSSize)preferredContentSize
{
  return {400, 88.f};
}

- (void)_updateJSPatch:(DEPatchInstance *)current
        withExpression:(NSString *)expression
          fileContents:(NSData *)fileContents
{
  DEProspectiveResource *resource = [DEProspectiveResource resourceWithData:fileContents
                                                                   fileName:@"jsExpression.js"
                                                                     ofType:DEResourceTypeScript];

  [self.editorInterface updateResource:resource ports:@[ @(_instance.firstInputPortID) ]];

  DEPatchEditorData *data = [current.editorData modelWithJavascriptExpression:expression];
  NSString *name = expression;
  if (name.length == 0) {
    name = [[DEPatchLibrary sharedLibrary] patchInfoForPrototype:DEPatchPrototypeJavascriptExpression].name;
  }
  current = [[current modelByApplyingEditorData:data] modelByChangingName:name];

  // Make sure we use the container for the insertion model here as this is not a main component
  DEInsertionModel *im = [_editor currentContainerInsertionModel];
  im = [im insertionModelWithPatch:[im.patch modelWithUpdate:current]];
  [_editor insertInsertionModel:im];
}

#pragma mark - DEJavascriptExpressionEditorViewDelegate
- (void)endEditingJavascriptExpression:(NSString *)expression withResult:(NSString *)code
{
  NSData *fileContents = [code dataUsingEncoding:NSASCIIStringEncoding];
  if (fileContents) {
    DEPatchInstance *current = _instance;
    NSString *error;
    current = [current modelWithPortsFromScript:code
                              preferredTypeInfo:[current javaScriptSelectedVariantTypeInfo]
                                          error:&error];
    if (!current) {
      DLogError(@"Error loading the JavaScript expression: %@", error);
      return;
    }
    [self _updateJSPatch:current withExpression:expression fileContents:fileContents];
  }
  [self.editorInterface dismissPatchInfoPopover];
}

@end
