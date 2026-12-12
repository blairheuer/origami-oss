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

#import "DEComponentPopoverComponentExamplesViewController.h"

#import <Common/DPlatforms.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYDesktop/DYView.h>
#import <JSONSourceEditor/DEJSONSourceEditor.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPatchModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEFormCheckboxField.h>
#import <ViewUtils/DEFormDropdownField.h>
#import <ViewUtils/DEFormEditableTitleField.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DYFormRowField.h>
#import <ViewUtils/DYFormTextView.h>
#import <diamond/core/gated_defines.h>

#import "DEComponentPopoverDetailsViewController+DYLayout.h"
#import "DEComponentPopoverMutationController.h"
#import "DEInspectorFieldHostView.h"

@implementation DEComponentPopoverComponentExamplesViewController {
  DEPatchEditorDataLibraryInfoExample *_example;
  DEComponentPopoverMutationController *_mutationController;
}

- (instancetype)initWithExample:(DEPatchEditorDataLibraryInfoExample *)example
             mutationController:(DEComponentPopoverMutationController *)mutationController
{
  self = [super initWithNibName:nil bundle:nil];
  if (self) {
    _example = example;
    _mutationController = mutationController;
  }
  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  __weak DEPatchEditorDataLibraryInfoExample *example = _example;
  __weak DEComponentPopoverMutationController *mutationController = _mutationController;

  self.root.direction = DYContainerDirectionVertical;
  self.mainView.backgroundColor = [NSColor deWashLightest];

  // This form will be wrapped in a scroll container
  DYContainer *const formContent = [DYContainer newWithView:[DYView new]];
  formContent.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  DYConfigureContainerForComponentPopoverDetails(formContent);

  // Title Field (full width)
  DEFormEditableTitleField *const titleField = [[DEFormEditableTitleField alloc] initWithFrame:NSZeroRect];
  titleField.stringValue = example.name ?: @"";
  [titleField setFinishedEditing:^(NSString *_Nonnull value) {
    [mutationController mutateExampleByUpdatingName:value];
  }];
  DYNode *const titleFieldNode = [DYNode newWithView:(id<DYViewProtocol>)titleField];
  titleFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:38]];
  [formContent addChild:titleFieldNode];

  // Video Preview URL
  DEFormTextField *const previewURLField =
    [[DEFormTextField alloc] initWithTitle:example.video
                               placeholder:@"Video Preview URL"
                           onTextDidChange:nil
                           onDidEndEditing:^(NSString *video) {
                             [mutationController mutateExampleByUpdatingVideo:video];
                           }];
  DYNode *const previewURLFieldNode = [DYNode newWithView:(id<DYViewProtocol>)previewURLField];
  previewURLFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  DYContainer *const previewURLFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Video Preview", @"Title for video preview of component example"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                previewURLFieldNode);
  previewURLFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:previewURLFormRow];

  // Origami File URL
  DEFormTextField *const fileURLField = [[DEFormTextField alloc] initWithTitle:example.file
                                                                   placeholder:@"Origami File URL"
                                                               onTextDidChange:nil
                                                               onDidEndEditing:^(NSString *file) {
                                                                 [mutationController mutateExampleByUpdatingFile:file];
                                                               }];
  DYNode *const fileURLFieldNode = [DYNode newWithView:(id<DYViewProtocol>)fileURLField];
  fileURLFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  DYContainer *const fileURLFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Origami File", @"Title for origami file of component example"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                fileURLFieldNode);
  fileURLFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:fileURLFormRow];

  // CSS Contain vs Cover
  DEFormCheckboxField *const cssCoverCheckbox =
    [[DEFormCheckboxField alloc] initWithInitialValue:example.cssCover
                                             onChange:^(BOOL cssCover) {
                                               [mutationController mutateExampleByUpdatingCssCover:cssCover];
                                             }];
  DYNode *const cssCoverCheckboxNode = [DYNode newWithView:(id<DYViewProtocol>)cssCoverCheckbox];
  cssCoverCheckboxNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DYDefaultControlHeight()]];
  DYContainer *const cssCoverFormRow = DYMakeFormRowFieldContainer(
    NSLocalizedString(@"CSS Cover",
                      @"A checkbox label for using CSS cover instead of CSS contain with component example"),
    DYFormRowFieldTitlePositionLeft,
    DYFormRowFieldStyleWide,
    cssCoverCheckboxNode);
  cssCoverFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:cssCoverFormRow];

  // Documentation
  DYFormTextView *const documentationTextView =
    [[DYFormTextView alloc] initWithText:example.heading
                             placeholder:@"Write heading here (1 to 2 lines)\u2026"
                         onTextDidChange:nil
                         onDidEndEditing:^(NSString *heading) {
                           [mutationController mutateExampleByUpdatingHeading:heading];
                         }];
  DYTextViewNode *const documentationTextViewNode = [DYTextViewNode newWithTextView:documentationTextView];
  documentationTextViewNode.size = [DYSize W:DYDimension.Grow
                                           H:[DYDimension.Auto withMinValue:DYDefaultControlHeight() * 2]];
  DYContainer *const documentationFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Heading", @"Title for the heading of a component example"),
                                DYFormRowFieldTitlePositionAbove,
                                DYFormRowFieldStyleWide,
                                documentationTextViewNode);
  documentationFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:documentationFormRow];

  // Finally make our scroll container
  DYScrollContainer *const scrollContainer = [DYScrollContainer newWithContent:formContent];
  scrollContainer.scrollView.drawsBackground = NO;
  scrollContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:scrollContainer];
}

@end
