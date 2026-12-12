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

#import "DEComponentPopoverCategoryDetailsViewController.h"

#import <AppKit/AppKit.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYDesktop/DYView.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DYFormRowField.h>
#import <ViewUtils/DYFormTextView.h>

#import "DEComponentPopoverDetailsViewController+DYLayout.h"
#import "DEComponentPopoverMutationController.h"

@implementation DEComponentPopoverCategoryDetailsViewController {
  NSArray<DEPortModel *> *_ports;
  DEComponentPopoverMutationController *_mutationController;
}

- (instancetype)initWithMutationController:(DEComponentPopoverMutationController *)mutationController
                                     ports:(NSArray<DEPortModel *> *)ports
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _ports = ports;
  _mutationController = mutationController;

  return self;
}

- (void)viewDidLoad
{
  auto __weak weakSelf = self;

  self.root.direction = DYContainerDirectionVertical;
  self.mainView.backgroundColor = [NSColor deWashLightest];
  DYConfigureContainerForComponentPopoverDetails(self.root);

  // This is a simple view where you can just edit the name
  DEFormTextField *const textView = [[DEFormTextField alloc]
      initWithTitle:_ports.firstObject.editorData.category
        placeholder:NSLocalizedString(@"Category Name", @"The placeholder text to rename a component port category")
    onTextDidChange:nil
    onDidEndEditing:^(NSString *category) {
      if (auto strongSelf = weakSelf) {
        [strongSelf->_mutationController mutatePorts:strongSelf->_ports byUpdatingCategory:category notify:YES];
      }
    }];
  DYNode *const textViewNode = [DYNode newWithView:textView];
  textViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  // Make a form row container
  DYContainer *const container =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Category", @"Category for a group of components"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                textViewNode);
  container.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [self.root addChild:container];
}

@end
