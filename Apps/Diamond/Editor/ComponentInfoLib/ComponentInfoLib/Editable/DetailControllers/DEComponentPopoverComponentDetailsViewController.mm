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

#import "DEComponentPopoverComponentDetailsViewController.h"

#import <Common/DPlatforms.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYDesktop/DYView.h>
#import <JSONSourceEditor/DEJSONSourceEditor.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <ViewUtils/DEFormCheckboxField.h>
#import <ViewUtils/DEFormDropdownField.h>
#import <ViewUtils/DEFormEditableTitleField.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DEFormTextView.h>
#import <ViewUtils/DEFormTokenField.h>
#import <ViewUtils/DYFormRowField.h>
#import <ViewUtils/DYFormTextView.h>
#import <VisualJSONEditor/DEJVisualJSONEditorController.h>
#import <diamond/core/gated_defines.h>

#import "DEComponentPopoverDetailsViewController+DYLayout.h"
#import "DEComponentPopoverMutationController.h"
#import "DEEditableComponentWrapper.h"
#import "DEInspectorFieldHostView.h"

#if BUILD_SUPPORTS_USER_COMPONENT_PREVIEW_SEMAPHORE
@interface DEComponentPopoverComponentDetailsViewController () <DEJSONSourceEditorDelegate, DEJVisualJSONEditorDelegate>
@end
#endif

@implementation DEComponentPopoverComponentDetailsViewController {
  DEComponentPopoverMutationController *_mutationController;
  DEValueFormatter *_valueFormatter;
  DEResourceManager *_resourceManager;
  DEStyleLibrary *_styleLibrary;
  __weak id<DEExternalMediaCoordinator> _mediaCoordinator;
#if BUILD_SUPPORTS_USER_COMPONENT_PREVIEW_SEMAPHORE
  NSScrollView *_jsonScrollView;
  DEJSONSourceEditor *_jsonView;
  id _scrollObserver;
  DEJVisualJSONEditorController *_visualJSONEditorController;
#endif
}

- (instancetype)initWithMutationController:(DEComponentPopoverMutationController *)mutationController
                      showHiddenProperties:(BOOL)showHiddenProperties
                            valueFormatter:(DEValueFormatter *)valueFormatter
                           resourceManager:(DEResourceManager *)resourceManager
                          mediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                              styleLibrary:(DEStyleLibrary *)styleLibrary
{
  self = [super initWithNibName:nil bundle:nil];
  if (self) {
    _mutationController = mutationController;
    _showHiddenProperties = showHiddenProperties;
    _valueFormatter = valueFormatter;
    _resourceManager = resourceManager;
    _styleLibrary = styleLibrary;
    _mediaCoordinator = mediaCoordinator;
  }
  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  // Make a weak reference to this so we can reference in some callbacks below
  __weak DEComponentPopoverMutationController *mutationController = _mutationController;
  // Some callbacks below will use weakSelf
  auto __weak weakSelf = self;

  // Set up our layout and make a form of controls
  self.root.direction = DYContainerDirectionVertical;
  self.mainView.backgroundColor = [NSColor deWashLightest];

  // The form will be wrapped in a scroll container
  DYView *const formView = [DYView new];
  DYContainer *const formContent = [DYContainer newWithView:formView];
  formContent.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  DYConfigureContainerForComponentPopoverDetails(formContent);

  const CGFloat defaultControlHeight = DYDefaultControlHeight();

  // Title Field
  DEFormEditableTitleField *titleField = [[DEFormEditableTitleField alloc] initWithFrame:NSZeroRect];
  titleField.stringValue = mutationController.currentComponent.name ?: @"";
  titleField.rejectEmptyValues = YES;
  [titleField setFinishedEditing:^(NSString *_Nonnull value) {
    [mutationController mutateByUpdatingName:value];
  }];
  DYNode *const titleNode = [DYNode newWithView:(id<DYViewProtocol>)titleField];
  titleNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:38]];
  titleNode.margins = [DYEdgeInsets Bottom:30];
  [formContent addChild:titleNode];

  // Platform field
  DEFormDropdownField *const platformDropDown = [[DEFormDropdownField alloc]
    initWithOptions:[@[ DRPlatformAny ] arrayByAddingObjectsFromArray:DAllPlatforms()]
           selected:mutationController.currentComponent.editorData.libraryInfo.platform ?: DRPlatformAny
           onChange:^(NSString *platform, NSUInteger index) {
             if (index == 0) {
               // Any platform - means we should remove the platform entirely!
               [mutationController mutateByUpdatingPlatform:nil /* Clear out the platform */];
             } else {
               [mutationController mutateByUpdatingPlatform:platform];
             }
           }];
  DYNode *const dropDownNode = [DYNode newWithView:(id<DYViewProtocol>)platformDropDown];
  dropDownNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight]];
  DYContainer *const dropDownFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Platform", @"Title for platform of component"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                dropDownNode);
  dropDownFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:dropDownFormRow];

  // Category field
  DEFormTextField *const categoryField =
    [[DEFormTextField alloc] initWithTitle:mutationController.currentComponent.editorData.libraryInfo.category
                               placeholder:@"Category Name"
                           onTextDidChange:nil
                           onDidEndEditing:^(NSString *category) {
                             [mutationController mutateByUpdatingLibraryCategory:category];
                           }];
  DYNode *const categoryFieldNode = [DYNode newWithView:(id<DYViewProtocol>)categoryField];
  categoryFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight]];
  DYContainer *const categoryFieldFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Category", @"Title for category of component"),
                                DYFormRowFieldTitlePositionLeft,
                                DYFormRowFieldStyleWide,
                                categoryFieldNode);
  categoryFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:categoryFieldFormRow];

  // Keywords (Aliases)
  DEFormTokenField *aliasesTokenField = [[DEFormTokenField alloc]
    initWithTokens:mutationController.currentComponent.editorData.libraryInfo.aliases
       placeholder:NSLocalizedString(@"Keywords separated by Enter key", @"Title for the keywords of a component")
          onChange:^(NSArray<NSString *> *tokens) {
            [mutationController mutateByUpdatingAliases:tokens];
          }];
  DYNode *const aliasesTokenFieldNode = [DYNode newWithView:(id<DYViewProtocol>)aliasesTokenField];
  aliasesTokenFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight]];
  DYContainer *const aliasesTokenFieldFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Keywords", @"Title for keywords associated to a component"),
                                DYFormRowFieldTitlePositionAbove,
                                DYFormRowFieldStyleWide,
                                aliasesTokenFieldNode);
  aliasesTokenFieldFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:aliasesTokenFieldFormRow];

  if (mutationController.currentComponent.isLayer) {
    // Static Preview Image
    DEValue *imageValue = [DEValue valueWithImage:DEIdentifierInvalid];
    NSDictionary<NSString *, NSArray<NSNumber *> *> *exampleImages =
      mutationController.currentComponent.editorData.libraryInfo.exampleImages;
    if (exampleImages != nil) {
      NSArray<NSNumber *> *defaultExampleImages = exampleImages[@"default"];
      if (defaultExampleImages.count > 0) {
        imageValue = [DEValue valueWithImage:defaultExampleImages.firstObject.deIdentifierValue];
      }
    }
    DEInspectorFieldHostView *const inspector =
      [[DEInspectorFieldHostView alloc] initWithTypeInfo:[DETypeInfo typeInfoWithType:DEValueType::IMAGE]
                                                   value:imageValue
                                          valueFormatter:self->_valueFormatter
                                         resourceManager:self->_resourceManager
                                        mediaCoordinator:self->_mediaCoordinator
                                            styleLibrary:self->_styleLibrary
                                                onChange:^(DEValue *_Nullable value) {
                                                  [mutationController mutateByUpdatingDefaultExampleImage:value];
                                                  return value;
                                                }];
    DYNode *const inspectorNode = [DYNode newWithView:(id<DYViewProtocol>)inspector];
    inspectorNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:24]];
    DYContainer *const inspectorFormRow =
      DYMakeFormRowFieldContainer(NSLocalizedString(@"Preview Image", @"Title for the static default preview image"),
                                  DYFormRowFieldTitlePositionLeft,
                                  DYFormRowFieldStyleWide,
                                  inspectorNode);
    inspectorFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:inspectorFormRow];

    // We make this here but add it later because we reference it from the control below
    DEFormCheckboxField *darkWashCheckbox = [[DEFormCheckboxField alloc]
      initWithInitialValue:mutationController.currentComponent.editorData.libraryInfo.previewImagesDarkWash
                  onChange:^(BOOL previewImageDarkWash) {
                    [mutationController mutateByUpdatingPreviewImagesDarkWash:previewImageDarkWash];
                  }];
    darkWashCheckbox.enabled =
      !mutationController.currentComponent.editorData.libraryInfo.disableGeneratedPreviewImages;

    DEFormCheckboxField *const autoPreviewCheckbox = [[DEFormCheckboxField alloc]
      initWithInitialValue:!mutationController.currentComponent.editorData.libraryInfo.disableGeneratedPreviewImages
                  onChange:^(BOOL generatePreviewImage) {
                    darkWashCheckbox.enabled = generatePreviewImage;
                    if (auto strongSelf = weakSelf) {
#if BUILD_SUPPORTS_USER_COMPONENT_PREVIEW_SEMAPHORE
                      strongSelf->_jsonView.editable = generatePreviewImage;
                      if (generatePreviewImage) {
                        strongSelf->_jsonView.backgroundColor = [NSColor deUIWhite100];
                        strongSelf->_jsonScrollView.layer.borderColor = [[NSColor deUIBlack25] CGColor];
                      } else {
                        strongSelf->_jsonView.backgroundColor = [NSColor deUIBlack04];
                        strongSelf->_jsonScrollView.layer.borderColor = [[NSColor deUIBlack10] CGColor];
                      }
#endif
                    }
                    [mutationController mutateByUpdatingDisableGeneratedPreviewImages:!generatePreviewImage];
                  }];
    DYNode *const autoPreviewCheckboxNode = [DYNode newWithView:(id<DYViewProtocol>)autoPreviewCheckbox];
    autoPreviewCheckboxNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight]];
    DYContainer *const autoPreviewCheckboxFormRow = DYMakeFormRowFieldContainer(
      NSLocalizedString(@"Auto Preview", @"A checkbox label for generating layer preview images"),
      DYFormRowFieldTitlePositionLeft,
      DYFormRowFieldStyleWide,
      autoPreviewCheckboxNode);
    autoPreviewCheckboxFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:autoPreviewCheckboxFormRow];

    DYNode *const darkWashCheckboxNode = [DYNode newWithView:(id<DYViewProtocol>)darkWashCheckbox];
    darkWashCheckboxNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight]];
    DYContainer *const darkWashCheckboxFormRow = DYMakeFormRowFieldContainer(
      NSLocalizedString(@"Dark Wash", @"A checkbox label for showing a dark wash behind preview images"),
      DYFormRowFieldTitlePositionLeft,
      DYFormRowFieldStyleWide,
      darkWashCheckboxNode);
    darkWashCheckboxFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:darkWashCheckboxFormRow];
  }

  if (_showHiddenProperties) {
    // TODO: We should eventually remove all this code once the existing documentation has been migrated
    // This includes potentially even removing the `_showHiddenProperties` var if no one else ends up using it.
    // Toggle new documentation
    DEFormCheckboxField *const toggleNewDocs = [[DEFormCheckboxField alloc]
      initWithInitialValue:mutationController.currentComponent.editorData.libraryInfo.useNewDocumentation
                  onChange:^(BOOL useNewDocumentation) {
                    [mutationController mutateByUpdatingUseNewDocumentation:useNewDocumentation];
                  }];
    DYNode *const toggleDocsNode = [DYNode newWithView:(id<DYViewProtocol>)toggleNewDocs];
    toggleDocsNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight]];
    DYContainer *const toggleDocsFormRow =
      DYMakeFormRowFieldContainer(NSLocalizedString(@"New Doc Format", @"A checkbox label for using new documentation"),
                                  DYFormRowFieldTitlePositionLeft,
                                  DYFormRowFieldStyleWide,
                                  toggleDocsNode);
    toggleDocsFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:toggleDocsFormRow];
  }

#if BUILD_SUPPORTS_USER_COMPONENT_PREVIEW_SEMAPHORE
  if (mutationController.currentComponent.isLayer) {
    BOOL useVisualEditor = DEPreferences.visualJSONEditor;
    BOOL isDisabled = mutationController.currentComponent.editorData.libraryInfo.disableGeneratedPreviewImages;
    NSString *semaphore = mutationController.currentComponent.editorData.libraryInfo.exampleImagesSemaphore;

    DYNode *editorNode = nil;

    if (useVisualEditor) {
      // Visual JSON Editor with Table + Text tabs
      _visualJSONEditorController = [[DEJVisualJSONEditorController alloc] init];
      _visualJSONEditorController.readOnly = isDisabled;
      if (semaphore) {
        _visualJSONEditorController.jsonString = semaphore;
      }
      _visualJSONEditorController.selectedTabIndex = DEPreferences.lastVisualJSONEditorTab;
      _visualJSONEditorController.delegate = self;

      // Embed as a child view controller
      [self addChildViewController:_visualJSONEditorController];
      _visualJSONEditorController.view.wantsLayer = YES;
      _visualJSONEditorController.view.layer.cornerRadius = 4.;
      _visualJSONEditorController.view.layer.borderColor =
        isDisabled ? [[NSColor deUIBlack10] CGColor] : [[NSColor deUIBlack25] CGColor];
      _visualJSONEditorController.view.layer.borderWidth = 1.;

      editorNode = [DYNode newWithView:(id<DYViewProtocol>)_visualJSONEditorController.view];
      editorNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight * 7]];
    } else {
      // Legacy text-only JSON editor
      _jsonView = [[DEJSONSourceEditor alloc] initWithFrame:CGRectZero];
      _jsonView.placeHolderString = @"[{\n\t\"component\": {\n\t\t\"props\": {\n\t\t\t...\n\t\t}\n\t}\n}]\n";
      if (semaphore) {
        _jsonView.textStorage.attributedString = [[NSAttributedString alloc] initWithString:semaphore];
      }
      _jsonView.sourceDelegate = self;
      _jsonView.backgroundColor = isDisabled ? [NSColor deUIBlack04] : [NSColor deUIWhite100];
      _jsonView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
      _jsonView.textContainerInset = CGSizeMake(0., 6.);
      _jsonView.editable = !isDisabled;
      _jsonView.desaturateOnReadOnly = YES;

      _jsonScrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
      _jsonScrollView.documentView = _jsonView;
      _jsonScrollView.hasVerticalScroller = YES;
      _jsonScrollView.autohidesScrollers = YES;
      _jsonScrollView.automaticallyAdjustsContentInsets = NO;
      _jsonScrollView.wantsLayer = YES;
      _jsonScrollView.borderType = NSLineBorder;
      _jsonScrollView.layer.cornerRadius = 4.;
      _jsonScrollView.layer.borderColor =
        isDisabled ? [[NSColor deUIBlack10] CGColor] : [[NSColor deUIBlack25] CGColor];
      _jsonScrollView.layer.borderWidth = 1.;

      editorNode = [DYNode newWithView:(id<DYViewProtocol>)_jsonScrollView];
      editorNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:defaultControlHeight * 7]];
    }

    DYContainer *const scrollNodeFormRow = DYMakeFormRowFieldContainer(
      NSLocalizedString(@"Preview Props", @"Title for the example images semaphore JSON of a component"),
      DYFormRowFieldTitlePositionAbove,
      DYFormRowFieldStyleWide,
      editorNode);
    scrollNodeFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [formContent addChild:scrollNodeFormRow];
  }
#endif

  // Documentation
  DYFormTextView *descriptionTextView =
    [[DYFormTextView alloc] initWithText:mutationController.currentComponent.editorData.libraryInfo.about
                             placeholder:@"Write description here\u2026"
                         onTextDidChange:nil
                         onDidEndEditing:^(NSString *about) {
                           [mutationController mutateByUpdatingDocumentation:about];
                         }];
  DYTextViewNode *const descriptionTextNode = [DYTextViewNode newWithTextView:descriptionTextView];
  descriptionTextNode.size = [DYSize W:DYDimension.Grow H:[DYDimension.Auto withMinValue:defaultControlHeight * 2]];
  DYContainer *descriptionFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Description", @"Title for the description of a component"),
                                DYFormRowFieldTitlePositionAbove,
                                DYFormRowFieldStyleWide,
                                descriptionTextNode);
  descriptionFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:descriptionFormRow];

  DYFormTextView *longFormTextView =
    [[DYFormTextView alloc] initWithText:mutationController.currentComponent.editorData.libraryInfo.details
                             placeholder:@"Write extended details here\u2026"
                         onTextDidChange:nil
                         onDidEndEditing:^(NSString *details) {
                           [mutationController mutateByUpdatingLongFormDocumentation:details];
                         }];
  DYTextViewNode *const longFormTextNode = [DYTextViewNode newWithTextView:longFormTextView];
  longFormTextNode.size = [DYSize W:DYDimension.Grow H:[DYDimension.Auto withMinValue:defaultControlHeight * 2]];
  DYContainer *longTextFormRow =
    DYMakeFormRowFieldContainer(NSLocalizedString(@"Details", @"Title for the details of a component"),
                                DYFormRowFieldTitlePositionAbove,
                                DYFormRowFieldStyleWide,
                                longFormTextNode);
  longTextFormRow.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [formContent addChild:longTextFormRow];

  // Finally, wrap in a scrolling container
  DYScrollContainer *const scrollContainer = [DYScrollContainer newWithContent:formContent];
  scrollContainer.scrollView.drawsBackground = NO;
  scrollContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:scrollContainer];
}

#if BUILD_SUPPORTS_USER_COMPONENT_PREVIEW_SEMAPHORE

- (void)viewDidAppear
{
  if (_jsonView != nil) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (auto strongSelf = weakSelf) {
        [strongSelf activateSyntaxHighlight];
      }
    });
  }
}

- (void)viewWillDisappear
{
  [self unregisterScrollUpdates];
}

#pragma mark - DEJSONSourceEditorDelegate

- (void)JSONSourceEditorDidBeginEditing:(DEJSONSourceEditor *)editor
{
}

- (void)JSONSourceEditorDidEdit:(DEJSONSourceEditor *)editor
{
}

- (void)JSONSourceEditorDidEndEditing:(DEJSONSourceEditor *)editor
{
  [_mutationController mutateByUpdatingExampleImagesSemaphore:editor.string];
}

#pragma mark - DEJVisualJSONEditorDelegate

- (void)visualJSONEditorDidBeginEditing:(DEJVisualJSONEditorController *)editor
{
}

- (void)visualJSONEditorDidEdit:(DEJVisualJSONEditorController *)editor
{
}

- (void)visualJSONEditor:(DEJVisualJSONEditorController *)editor didSelectTabAtIndex:(NSUInteger)index
{
  DEPreferences.lastVisualJSONEditorTab = index;
}

- (void)visualJSONEditorDidEndEditing:(DEJVisualJSONEditorController *)editor
{
  [_mutationController mutateByUpdatingExampleImagesSemaphore:editor.jsonString];
}

#pragma mark - Syntax Highlight

- (void)activateSyntaxHighlight
{
  [self registerScrollUpdates];
  [_jsonView performSyntaxHighlight];
}

- (void)registerScrollUpdates
{
  auto __weak weakSelf = self;
  _scrollObserver = [[NSNotificationCenter defaultCenter] addObserverForName:NSScrollViewDidLiveScrollNotification
                                                                      object:_jsonScrollView
                                                                       queue:[NSOperationQueue mainQueue]
                                                                  usingBlock:^(NSNotification *_Nonnull note) {
                                                                    auto strongSelf = weakSelf;
                                                                    if (!strongSelf) {
                                                                      return;
                                                                    }
                                                                    [strongSelf->_jsonView performSyntaxHighlight];
                                                                  }];
}

- (void)unregisterScrollUpdates
{
  if (_scrollObserver) {
    [[NSNotificationCenter defaultCenter] removeObserver:_scrollObserver];
    _scrollObserver = nil;
  }
}

#endif

@end
