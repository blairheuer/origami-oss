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

#import "DEComponentPopoverEditableViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPastePortInfo.h>
#import <Model/DECompositionDiff.h>
#import <Model/DEContainerDiff.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DPair.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEComponentDetailViewController.h>

#import "DEComponentPopoverAddPortMenuController.h"
#import "DEComponentPopoverCategoryDetailsViewController.h"
#import "DEComponentPopoverComponentDetailsViewController.h"
#import "DEComponentPopoverComponentExamplesViewController.h"
#import "DEComponentPopoverDetailsSection.h"
#import "DEComponentPopoverExamplesSection.h"
#import "DEComponentPopoverMutationController.h"
#import "DEComponentPopoverPortCategorySection.h"
#import "DEComponentPopoverPortCreator.h"
#import "DEComponentPopoverPortDetailsViewController.h"
#import "DEComponentPopoverPortSection.h"
#import "DEEditableComponentWrapper.h"

@interface DEComponentPopoverEditableViewController () <DEComponentDetailViewAndDragDelegate,
                                                        DEComponentPopoverMutationObserver,
                                                        DEEditorObserver,
                                                        NSPopoverDelegate,
                                                        NSToolbarDelegate> {
  DEComponentDetailViewController *_componentDetailController;

  // Sections
  DEComponentPopoverDetailsSection *_detailsSection;
  DEComponentPopoverPortSection *_portInputsSection;
  DEComponentPopoverPortSection *_portOutputsSection;
  DEComponentPopoverExamplesSection *_examplesSection;

  // Mutation Controller
  // This is the source of truth of everything. Controllers should always get data
  // out of this vs caching local instances which may become stale
  DEComponentPopoverMutationController *_mutationController;

  // This gets to worry about state because of the limitations of NS. Awesome!
  NSArray<NSNumber *> *_initialExpandedRows;
  NSInteger _initialSelection;
  NSUInteger _currentSelection;
  DEComponentDetailSection *_currentSection;

  DYContainer *_rootContainer;
  DYContainer *_detatchedToolbarContainer;
  BOOL _isInDetachedWindow;

  DEEditableComponentWrapper *_component;

  NSWindow *_detachedWindow;
}

@property (nonatomic, strong) DEView *view;
@property (nonatomic, weak) NSWindow *container;

- (instancetype)initForDetachedWindowWithEditableComponent:(DEEditableComponentWrapper *)component
  NS_DESIGNATED_INITIALIZER;

@end

@implementation DEComponentPopoverEditableViewController

@dynamic view;

@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

- (instancetype)initWithComponent:(DEComponent *)component
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _component = [[DEEditableComponentWrapper alloc] initWithWithComponent:component customInsertionModel:nil];
  _isInDetachedWindow = NO;

  return self;
}

- (instancetype)initForDetachedWindowWithEditableComponent:(DEEditableComponentWrapper *)component
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _component = component;
  _isInDetachedWindow = YES;

  return self;
}

- (DEIdentifier)componentIdentifier
{
  return _component.identifier;
}

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:{.size = {640, 400}}];
  self.view.backgroundColor = [NSColor deWashLightest];
  self.view.layer.cornerRadius = 10;
  self.view.layer.masksToBounds = YES;
  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  // The order here matters, we need to make our DEComponentDetailViewController
  // which happens in _prepareLayout before we load and set our data
  [self _prepareLayout];
  [self _prepareData];
}

- (void)_prepareData
{
  _mutationController = [[DEComponentPopoverMutationController alloc] initWithEditableComponent:_component
                                                                                         editor:_editor];
  [_mutationController addObserver:self];

  [_editor addEditorObserver:self];

  // Build sections
  if ([self _usesDetailsSection]) {
    _detailsSection = [DEComponentPopoverDetailsSection new];
  }
  [self _rebuildPortSections];

  NSMutableArray<DEComponentDetailSection *> *sections = [NSMutableArray new];
  if ([self _usesDetailsSection]) {
    [sections addObject:_detailsSection];
  }
  if ([self _usesInputsSection]) {
    [sections addObject:_portInputsSection];
  }
  if ([self _usesOutputsSection]) {
    [sections addObject:_portOutputsSection];
  }
  if ([self _usesExamplesSection]) {
    [sections addObject:_examplesSection];
  }
  DEReportMustFixIfNil(_componentDetailController,
                       @"This shouldn't be nil here, ensure it is created before calling _prepareData");
  _componentDetailController.sections = sections;
  if (_initialExpandedRows) {
    [_componentDetailController initStateWithExpandedRows:_initialExpandedRows selection:_initialSelection];
    _initialExpandedRows = nil;
  }
}

- (void)_prepareLayout
{
  // Set up our main layout:
  //+-----------------------------------++
  //| .-.   +-------------------------+ ||
  //|( x )  |Component Name           | || Toolbar (when detatched)
  //| `-'   +-------------------------+ ||
  //+-----------------------------------+|
  //|                                    |
  //|                                    |
  //|                                    | Content Area
  //|                                    |
  //|                                    |
  //+------------------------------------+

  // Configure our container
  DYView *const rootLayoutView = [DYView new];
  _rootContainer = [DYContainer newWithView:rootLayoutView];
  _rootContainer.direction = DYContainerDirectionVertical;
  [self.view addSubview:rootLayoutView];

  // Detatched Toolbar (if needed)
  if (_isInDetachedWindow) {
    DYView *const detatchedToolbarView = [DYView new];
    detatchedToolbarView.backgroundColor = [NSColor deWashLight];
    _detatchedToolbarContainer = [DYContainer newWithView:detatchedToolbarView];
    _detatchedToolbarContainer.alignment = DYAlignmentLeft;
    _detatchedToolbarContainer.direction = DYContainerDirectionHorizontal;
    _detatchedToolbarContainer.horizontalSpacing = [DYSpacing Fixed:14];
    _detatchedToolbarContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:52]];
    _detatchedToolbarContainer.paddings = [DYEdgeInsets Horizontal:17];
    // Close button
    NSImage *const image = [NSImage imageNamed:@"close_circle"] ?: [NSImage new];
    DYImageButton *const closeButton = [DYImageButton buttonWithImage:image
                                                               target:self
                                                               action:@selector(closeContainingWindow)];
    [closeButton.image setTemplate:YES];
    closeButton.imagePosition = NSImageOnly;
    closeButton.bordered = NO;
    DYNode *const closeButtonNode = [DYNode newWithView:closeButton];
    closeButtonNode.size = [DYSize fromCGSize:{12, 12}];
    [_detatchedToolbarContainer addChild:closeButtonNode];
    // Title Label
    NSAttributedString *title =
      [[NSAttributedString alloc] initWithString:_component.name ?: @""
                                      attributes:@{
                                        NSFontAttributeName : [NSFont fbeComponentInfoDetachedTitle],
                                        NSForegroundColorAttributeName : [NSColor deTextSecondary]
                                      }];
    DYLabel *const titleField = [[DYLabel alloc] initWithAttributedString:title];
    DYNode *const titleFieldNode = [DYNode newWithView:titleField];
    titleFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [_detatchedToolbarContainer addChild:titleFieldNode];
    [_rootContainer addChild:_detatchedToolbarContainer];

    // Spacer
    DYView *const spacerView = [DYView new];
    spacerView.backgroundColor = [NSColor deUIBlack10];
    DYNode *const spacerViewNode = [DYNode newWithView:spacerView];
    spacerViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1]];
    [_rootContainer addChild:spacerViewNode];
  }

  DYView *const contentContainerView = [DYView new];
  DYContainer *const contentContainer = [DYContainer newWithView:contentContainerView];
  contentContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [_rootContainer addChild:contentContainer];

  // Content View
  _componentDetailController = [[DEComponentDetailViewController alloc] initWithDelegate:self];
  [self addChildViewController:_componentDetailController];
  // Add as a child view here vs adding our child VC node to our current layout.
  // This can cause issues with a root container being marked as grow
  [contentContainerView addSubview:(id<DYViewProtocol>)_componentDetailController.view];
}

- (void)closeContainingWindow
{
  [_container close];
}

- (NSWindow *)detachableWindow
{
  if (_detachedWindow) {
    return _detachedWindow;
  }
  const NSWindowStyleMask styleMask =
    NSWindowStyleMaskTitled | NSWindowStyleMaskFullSizeContentView | NSWindowStyleMaskResizable;
  const NSRect rect = [NSWindow contentRectForFrameRect:self.view.bounds styleMask:styleMask];
  NSWindow *window = [[NSWindow alloc] initWithContentRect:rect
                                                 styleMask:styleMask
                                                   backing:NSBackingStoreBuffered
                                                     defer:YES];
  window.movableByWindowBackground = YES;
  window.titlebarAppearsTransparent = YES;
  window.releasedWhenClosed = NO;
  [window standardWindowButton:NSWindowMiniaturizeButton].hidden = YES;
  [window standardWindowButton:NSWindowZoomButton].hidden = YES;
  [window standardWindowButton:NSWindowCloseButton].hidden = YES;

  window.minSize = NSMakeSize(640, 400);

  window.opaque = NO;
  window.backgroundColor = [NSColor clearColor];

  DEComponentPopoverEditableViewController *copiedController = [self copyForDetachedView];
  copiedController.container = window;
  window.contentViewController = copiedController;
  _detachedWindow = window;
  return _detachedWindow;
}

- (id)copyForDetachedView
{
  auto controller =
    [[DEComponentPopoverEditableViewController alloc] initForDetachedWindowWithEditableComponent:_component];
  controller.mediaCoordinator = _mediaCoordinator;
  controller.editor = _editor;
  controller.editorInterface = _editorInterface;
  controller->_initialExpandedRows = [_componentDetailController expandedRows];
  controller->_initialSelection = [_componentDetailController currentSelection];
  return controller;
}

- (void)updateForDetachedWindow
{
  // Make this a child of the main window so that we will be contained in it.
  if (NSWindow *const potentialParent = [NSApplication sharedApplication].mainWindow) {
    if (NSWindow *const window = self.view.window) {
      [potentialParent addChildWindow:window ordered:NSWindowAbove];
    }
  }
}

- (void)viewWillLayout
{
  [super viewWillLayout];
  _rootContainer.size = [DYSize fromCGSize:self.view.bounds.size];
}

#pragma mark - Sections availability

- (BOOL)_usesDetailsSection
{
  return !_component.isVirtualLayer;
}

- (BOOL)_usesInputsSection
{
  return YES;
}

- (BOOL)_usesOutputsSection
{
  return YES;
}

- (BOOL)_usesExamplesSection
{
  return !_component.isVirtualLayer;
}

#pragma mark - Editable Form Controllers

- (nullable DYViewController *)_editableFormForItemAtIndex:(NSUInteger)index
                                                 inSection:(DEComponentDetailSection *)section
{
  auto inCategorySection = DESafeCastToClass(section, DEComponentPopoverPortCategorySection);
  if (section == _detailsSection) {
    return [[DEComponentPopoverComponentDetailsViewController alloc]
      initWithMutationController:_mutationController
            showHiddenProperties:_showHiddenProperties
                  valueFormatter:_editorInterface.valueFormatter
                 resourceManager:_editor.modelController.resourceManager
                mediaCoordinator:self.mediaCoordinator
                    styleLibrary:_editor.modelController.styleLibrary];
  } else if (auto categorySection = DESafeCastToClass([section representedObjectForRowAtIndex:index],
                                                      DEComponentPopoverPortCategorySection)) {
    NSArray<DEPortModel *> *componentSectionPorts = section.sectionIdentifier == _portInputsSection.sectionIdentifier
      ? _component.visibleInputs
      : _component.visibleOutputs;
    NSArray<DEPortModel *> *ports = [componentSectionPorts filter:^BOOL(DEPortModel *_Nonnull port) {
      if (categorySection.isDefaultCategory) {
        return port.editorData.category == nil;
      } else {
        return [port.editorData.category isEqualToString:categorySection.sectionTitle];
      }
    }];
    return [[DEComponentPopoverCategoryDetailsViewController alloc] initWithMutationController:_mutationController
                                                                                         ports:ports];
  } else if (inCategorySection != nil || section.sectionIdentifier == _portInputsSection.sectionIdentifier ||
             section.sectionIdentifier == _portOutputsSection.sectionIdentifier) {
    // Find the port, make it our mutation context and present a detail VC for this port
    const BOOL isInput = inCategorySection.isInput || section.sectionIdentifier == _portInputsSection.sectionIdentifier;

    DEPortModel *port;
    if (inCategorySection) {
      port = inCategorySection.ports[index];
    } else {
      port = isInput ? _component.visibleInputs[index] : _component.visibleOutputs[index];
    }

    // Create a block to get currently selected ports for multi-selection mutations
    __weak DEComponentDetailViewController *weakDetailController = _componentDetailController;
    DESelectedPortsProvider selectedPortsProvider = ^NSArray<DEPortModel *> *
    {
      NSMutableArray<DEPortModel *> *selectedPorts = [NSMutableArray array];
      if (weakDetailController) {
        auto selectedRows = [weakDetailController selectedRepresentedObjects];
        for (id obj in selectedRows) {
          DEPortModel *selectedPort = DESafeCastToClass(obj, DEPortModel);
          if (selectedPort) {
            [selectedPorts addObject:selectedPort];
          }
        }
      }
      // If no ports found in selection, default to the single port
      if (selectedPorts.count == 0) {
        [selectedPorts addObject:port];
      }
      return selectedPorts;
    };

    return [[DEComponentPopoverPortDetailsViewController alloc] initWithPort:port
                                                       selectedPortsProvider:selectedPortsProvider
                                                                     isInput:isInput
                                                          mutationController:_mutationController
                                                              valueFormatter:_editorInterface.valueFormatter
                                                             resourceManager:_editor.modelController.resourceManager
                                                            mediaCoordinator:self.mediaCoordinator
                                                                styleLibrary:_editor.modelController.styleLibrary];
  } else if (section == _examplesSection) {
    DEPatchEditorDataLibraryInfoExample *example = _component.editorData.libraryInfo.embeddedExamples[index];
    [_mutationController setExampleForEditing:example];
    return [[DEComponentPopoverComponentExamplesViewController alloc] initWithExample:example
                                                                   mutationController:_mutationController];
  }

  DEReportMustFix(@"Expected a detail controller to be returned for this selection!");
  return nil;
}

#pragma mark - DEComponentDetailViewControllerDelegate

- (void)componentDetailViewController:(DEComponentDetailViewController *)controller
                      didInvokeAction:(DEComponentDetailAction *)action
{
  if (action.isSectionAction) {
    // Section action
    NSArray<NSString *> *inputCategories;
    NSArray<NSString *> *outputCategories;
    if (_portInputsSection.surfacePortCategories) {
      inputCategories = _portInputsSection.categories;
    }
    if (_portOutputsSection.surfacePortCategories) {
      outputCategories = _portOutputsSection.categories;
    }

    if (action.identifier == DEComponentPopoverPortSection.addPortActionIdentifier) {
      BOOL isInput = [action.section.sectionIdentifier isEqualToString:_portInputsSection.sectionIdentifier];
      __block NSArray<NSString *> *categories = isInput ? inputCategories : outputCategories;
      [DEComponentPopoverAddPortMenuController
        showAddPortMenuWithItemSelectedCallback:^(id<DEComponentPopoverPortCreator> creator) {
          [self->_mutationController mutateByAddingPortsFromCreator:creator
                                                            isInput:isInput
                                                           category:nil
                                                orderWithCategories:categories];
        }
        addCategoryCallback:^(id<DEComponentPopoverPortCreator> creator) {
          NSString *title =
            [action.section.sectionIdentifier isEqualToString:self->_portInputsSection.sectionIdentifier]
            ? [self->_portInputsSection uniqueNameForCategory]
            : [self->_portOutputsSection uniqueNameForCategory];
          [self->_mutationController mutateByAddingPortsFromCreator:creator
                                                            isInput:isInput
                                                           category:title
                                                orderWithCategories:categories];
          [self->_componentDetailController selectCategoryWithTitle:title section:action.section];
        }
        includeLayerAndLayoutPorts:isInput];
    } else if (action.identifier == DEComponentPopoverPortCategorySection.addPortWithCategoryActionIdentifier) {
      auto section = DESafeCastToClass(action.section, DEComponentPopoverPortCategorySection);
      // Here the sectionIdentifier is "New Category" which can be an input or output category, so instead compare to the section's default port name.
      BOOL isInput = [section.defaultPortName isEqualToString:_portInputsSection.defaultPortName];
      __block NSArray<NSString *> *categories = isInput ? inputCategories : outputCategories;
      [DEComponentPopoverAddPortMenuController
        showAddPortMenuWithItemSelectedCallback:^(id<DEComponentPopoverPortCreator> creator) {
          [self->_mutationController
            mutateByAddingPortsFromCreator:creator
                                   isInput:isInput
                                  category:section.isDefaultCategory ? nil : section.sectionTitle
                       orderWithCategories:categories];
        }
                            addCategoryCallback:nil
                     includeLayerAndLayoutPorts:isInput];
    } else if (action.identifier == DEComponentPopoverExamplesSection.addExampleActionIdentifier) {
      [self->_mutationController mutateByAddingExample];
    }
  } else if (action.identifier == DEComponentPopoverPortSection.showDuplicateDeleteMenuIdentifier) {
    if (DEPortModel *rowPort = DESafeCastToClass(action.representedObject, DEPortModel)) {
      [DEComponentPopoverAddPortMenuController showCopyOrDeletePortMenuWithPort:rowPort
        copySelectedCallback:^(DEPortModel *port) {
          [self duplicate:controller];
        }
        deleteCallback:^(DEPortModel *_Nonnull port) {
          [self->_mutationController mutateByDeletingPort:port];
        }];
    }
  } else {
    if (action.identifier == DEComponentPopoverPortSection.deleteActionIdentifier ||
        action.identifier == DEComponentPopoverPortCategorySection.deleteActionIdentifier) {
      [_mutationController mutateByDeletingPort:action.representedObject];
    } else if (action.identifier == DEComponentPopoverExamplesSection.deleteActionIdentifier) {
      [_mutationController mutateByDeletingExample:action.representedObject];
    }
  }
}

#pragma mark - DEComponentMutationControllerDelegate

- (void)componentPopoverDidMutateComponent:(DEEditableComponentWrapper *)component
                            insertionModel:(DEInsertionModel *)insertionModel
{
  // Save the identifiers of currently selected ports before reloading
  NSSet<NSNumber *> *selectedPortIdentifiers =
    [[_componentDetailController selectedRepresentedObjects] mapToSet:^id _Nullable(id _Nonnull obj) {
      DEPortModel *port = DESafeCastToClass(obj, DEPortModel);
      if (port) {
        return @(port.identifier);
      }
      return nil;
    }];

  _component = component;
  [self _reloadPortsSections];
  [_editor insertInsertionModel:insertionModel];

  // Restore selection by finding ports with the same identifiers
  if (selectedPortIdentifiers.count > 0) {
    NSMutableArray<DEPortModel *> *portsToSelect = [NSMutableArray array];
    // Search in inputs
    for (DEPortModel *port in _component.visibleInputs) {
      if ([selectedPortIdentifiers containsObject:@(port.identifier)]) {
        [portsToSelect addObject:port];
      }
    }
    // Search in outputs
    for (DEPortModel *port in _component.visibleOutputs) {
      if ([selectedPortIdentifiers containsObject:@(port.identifier)]) {
        [portsToSelect addObject:port];
      }
    }
    if (portsToSelect.count > 0) {
      [_componentDetailController selectRepresentedObjects:portsToSelect];
    }
  }
}

- (void)_rebuildPortSections
{
  if ([self _usesInputsSection]) {
    _portInputsSection = [[DEComponentPopoverPortSection alloc]
              initWithTitle:_component.isVirtualLayer ? NSLocalizedString(@"Bound Inputs", nil)
                                                      : NSLocalizedString(@"Inputs", nil)
                    isInput:YES
                      ports:_component.visibleInputs
            defaultPortName:NSLocalizedString(@"Input", nil)
      surfacePortCategories:!_component.isVirtualLayer && _component.isLayer];
    if (_portInputsSection.surfacePortCategories) {
      // Make the model match the UI off the bat by ordering ALL ports to match categories, rather than just the first.
      [_mutationController mutatePortsByOrderingPortsByCategories:_portInputsSection.categories isInput:true];
    }
  }
  if ([self _usesOutputsSection]) {
    _portOutputsSection =
      [[DEComponentPopoverPortSection alloc] initWithTitle:NSLocalizedString(@"Outputs", nil)
                                                   isInput:NO
                                                     ports:_component.visibleOutputs
                                           defaultPortName:NSLocalizedString(@"Output", nil)
                                     surfacePortCategories:!_component.isVirtualLayer && _component.isLayer];
    if (_portOutputsSection.surfacePortCategories) {
      // Make the model match the UI off the bat by ordering ALL ports to match categories, rather than just the first.
      [_mutationController mutatePortsByOrderingPortsByCategories:_portOutputsSection.categories isInput:false];
    }
  }
  if ([self _usesExamplesSection]) {
    _examplesSection =
      [[DEComponentPopoverExamplesSection alloc] initWithTitle:NSLocalizedString(@"Examples", nil)
                                                      examples:_component.editorData.libraryInfo.embeddedExamples
                                            defaultExampleName:NSLocalizedString(@"Example", nil)];
  }
}

- (void)componentPopoverReloadData
{
  // Reload our port sections to ensure data is correct!
  [self _reloadPortsSections];
}

- (void)componentPopoverDidUpdatePortAfterMutations:(DEPortModel *)port
{
}

- (void)componentPopoverDidChangeCategory:(NSString *)newCategory
{
  [_componentDetailController selectCategoryWithTitle:newCategory section:[_componentDetailController selectedSection]];
}

- (void)componentPopoverDidAddInputPorts:(NSArray<DEPortModel *> *)inputPorts
{
  // Reload our port sections to ensure data is correct!
  [self _reloadPortsSections];

  DEPortModel *portToSelect = inputPorts.firstObject;
  if (portToSelect) {
    [_componentDetailController selectRepresentedObject:portToSelect];
  }
}

- (void)_reloadPortsSections
{
  [self _rebuildPortSections];
  NSMutableArray<DEComponentDetailSection *> *sections = [NSMutableArray new];
  if ([self _usesInputsSection]) {
    [sections addObject:_portInputsSection];
  }
  if ([self _usesOutputsSection]) {
    [sections addObject:_portOutputsSection];
  }
  if ([self _usesExamplesSection]) {
    [sections addObject:_examplesSection];
  }
  [_componentDetailController reloadSections:sections];
}

- (void)componentPopoverDidAddOutputPorts:(NSArray<DEPortModel *> *)outputPorts
{
  // Reload our port sections to ensure data is correct!
  [self _rebuildPortSections];
  NSMutableArray<DEComponentDetailSection *> *sections = [NSMutableArray new];
  if ([self _usesInputsSection]) {
    [sections addObject:_portInputsSection];
  }
  if ([self _usesOutputsSection]) {
    [sections addObject:_portOutputsSection];
  }
  if ([self _usesExamplesSection]) {
    [sections addObject:_examplesSection];
  }
  [_componentDetailController reloadSections:sections];

  if (outputPorts.count) {
    [_componentDetailController selectRepresentedObject:outputPorts.lastObject];
  }
}

- (void)componentPopoverDidAddExample:(DEPatchEditorDataLibraryInfoExample *)example
{
  [_componentDetailController selectRepresentedObject:example];
}

#pragma mark - DEComponentDetailViewControllerDragDropDelegate

- (BOOL)canItemsBeSelected:(NSArray *)items
{
  if (!items.count) {
    return NO;
  }
  if (items.count == 1) {
    if (DESafeCastToClass(items.firstObject, DEPortModel) ||
        DESafeCastToClass(items.firstObject, DEComponentPopoverPortCategorySection) ||
        DESafeCastToClass(items.firstObject, DEPatchEditorDataLibraryInfoExample)) {
      return YES;
    }
  } else if (auto firstPort = DESafeCastToClass(items.firstObject, DEPortModel)) {
    const BOOL isInput = [_component.visibleInputs containsObject:firstPort];
    if (!isInput && ![_component.visibleOutputs containsObject:firstPort]) {
      DEReportMustFix(@"This method is being called on a port that is not in the current component");
      return NO;
    }
    for (NSUInteger i = 1; i < items.count; ++i) {
      if (auto port = DESafeCastToClass(items[i], DEPortModel)) {
        if (isInput) {
          if (![_component.visibleInputs containsObject:port]) {
            return NO;
          }
        } else {
          if (![_component.visibleOutputs containsObject:port]) {
            return NO;
          }
        }
      } else {
        return NO;
      }
    }
    return YES;
  }
  return NO;
}

- (BOOL)canDragItemInSection:(DEComponentDetailSection *)section
{
  // Can only drag ports and examples!
  return section.sectionIdentifier != DEComponentPopoverDetailsSection.sectionIdentifier;
}

- (BOOL)canMoveItemsInSections:(NSArray<DEComponentDetailSection *> *)sources
                     toSection:(DEComponentDetailSection *)destination
{
  if (DESafeCastToClass(destination, DEComponentPopoverPortCategorySection)) {
    for (DEComponentDetailSection *section in sources) {
      if (DESafeCastToClass(section, DEComponentPopoverPortCategorySection) == nil) {
        return NO;
      }
    }
  } else {
    for (DEComponentDetailSection *section in sources) {
      if (![section.sectionIdentifier isEqualToString:destination.sectionIdentifier]) {
        return NO;
      }
    }
  }
  return YES;
}

+ (NSIndexSet *)indexSetFromSectionIndexPairs:(DEComponentDetailSectionIndexPairCollection *)sectionIndexPairs
{
  NSMutableIndexSet *idxSet = [NSMutableIndexSet new];
  for (DEComponentDetailSectionIndexPair *sectionIndexPair in sectionIndexPairs) {
    [idxSet addIndex:sectionIndexPair.second.unsignedIntValue];
  }
  return [idxSet copy];
}

- (BOOL)moveItemsInSectionsAndIndexes:(DEComponentDetailSectionIndexPairCollection *)sources
                            toSection:(DEComponentDetailSection *)destination
                                index:(NSUInteger)toIndex
                       updatedSection:(void (^NS_NOESCAPE)(DEComponentDetailSection *))updatedSection
{
  // Use the first object, because the type of all detail sections have to be the same.
  DEComponentDetailSection *source = sources.firstObject.first;
  if (DESafeCastToClass(source, DEComponentPopoverPortCategorySection) == nil ||
      DESafeCastToClass(destination, DEComponentPopoverPortCategorySection) == nil) {
    DEReportMustFixIfNot(
      [source.sectionIdentifier isEqualToString:destination.sectionIdentifier],
      @"We only support reordering items within each section - this should have been caught in the -canMoveItemInSection callback");
  }

  DEComponentDetailSection *newSection;
  if ([source.sectionIdentifier isEqualToString:_portInputsSection.sectionIdentifier] ||
      [source.sectionIdentifier isEqualToString:_portOutputsSection.sectionIdentifier]) {
    BOOL isInput = [source.sectionIdentifier isEqualToString:_portInputsSection.sectionIdentifier];
    auto portSource = DESafeCastToClass(source, DEComponentPopoverPortSection);
    NSUInteger fromIndex = sources.firstObject.second.unsignedIntValue;
    /**
     Just reorder all the ports. It's much more consistent.
     */
    if (portSource.surfacePortCategories) {
      NSMutableArray *categories = [portSource.categories mutableCopy];

      if (portSource.defaultCategoryExists) {
        // Default category is not included in categories, so bump the indexes down.
        fromIndex -= 1;
        toIndex -= 1;
      }

      NSString *category = categories[fromIndex];
      [categories removeObjectAtIndex:fromIndex];
      // Adjust index from the remove operation
      if (toIndex > fromIndex) {
        toIndex -= 1;
      }
      [categories insertObject:category atIndex:toIndex];
      [_mutationController mutatePortsByOrderingPortsByCategories:[categories copy] isInput:isInput];
    } else {
      NSIndexSet *portIndexes = [self.class indexSetFromSectionIndexPairs:sources];
      if (isInput) {
        [_mutationController mutateByMovingInputsFrom:portIndexes to:toIndex];
      } else {
        [_mutationController mutateByMovingOutputsFrom:portIndexes to:toIndex];
      }
    }
    // Move inputs
    [self _rebuildPortSections];
    newSection = isInput ? _portInputsSection : _portOutputsSection;
  } else if (DESafeCastToClass(source, DEComponentPopoverPortCategorySection)) {
    // Move inputs/outputs in a category, or between two categories
    auto inputCategoryDest = DESafeCastToClass(destination, DEComponentPopoverPortCategorySection);
    BOOL isInput = [inputCategoryDest.defaultPortName isEqualToString:_portInputsSection.defaultPortName];
    // Slightly alter the pairs. The categories will have to be transformed to their titles.
    NSMutableArray<DPair<NSString *, NSNumber *> *> *categoryIndexPairs = [NSMutableArray new];
    for (DPair<DEComponentDetailSection *, NSNumber *> *categoryIndexPair in sources) {
      if (auto category = DESafeCastToClass(categoryIndexPair.first, DEComponentPopoverPortCategorySection)) {
        [categoryIndexPairs addObject:[DPair newWithFirst:category.isDefaultCategory ? nil : category.sectionTitle
                                                   second:categoryIndexPair.second]];
      }
    }

    [_mutationController
      mutateByMovingPortsFromCategoryIndexes:categoryIndexPairs
                                  toCategory:inputCategoryDest.isDefaultCategory ? nil : inputCategoryDest.sectionTitle
                               categoryIndex:toIndex
                                     isInput:isInput];

    // reload entire top level inputs section for category changes
    [self _rebuildPortSections];
    newSection = isInput ? _portInputsSection : _portOutputsSection;
  } else {
    [_mutationController mutateByMovingExampleFrom:sources.firstObject.second.unsignedIntValue to:toIndex];
    [self _rebuildPortSections];
    newSection = _examplesSection;
  }

  updatedSection(newSection);
  return YES;
}

- (BOOL)isDefaultSection:(DEComponentDetailSection *)section
{
  if (auto portCategorySection = DESafeCastToClass(section, DEComponentPopoverPortCategorySection)) {
    return portCategorySection.isDefaultCategory;
  } else {
    return NO;
  }
}

- (BOOL)defaultSectionExists
{
  return [_portInputsSection defaultCategoryExists];
}

- (void)didSelectItemAtIndex:(NSUInteger)index inSection:(DEComponentDetailSection *)section
{
  // Since we actually always build new instances of the detail controller
  // we should short-circuit if we detect that we're trying to select the same index
  // in the same section otherwise things happen like scrolling back to the top.
  if (_currentSelection == index && [_currentSection isEqual:section]) {
    return;
  }
  _currentSelection = index;
  _currentSection = section;
  DYViewController *formController = [self _editableFormForItemAtIndex:index inSection:section];
  _componentDetailController.detailViewController = formController;
}

#pragma mark - DEEditorObserver

- (void)editor:(DEEditor *)editor
   didUpdateState:(DEEditorState *)editorState
             from:(DEEditorState *)oldEditorState
  compositionDiff:(nullable DECompositionDiff *)compositionDiff
{
  if (DEContainerDiff *containerDiff = [compositionDiff diffForChangedContainer:_component.identifier]) {
    _component = [[DEEditableComponentWrapper alloc]
      initWithWithComponent:static_cast<DEComponent *>(containerDiff.updatedContainer)
       customInsertionModel:nil];
  }
}

#pragma mark - Copy/Paste Ports

- (IBAction)duplicate:(id)sender
{
  [self copy:sender];
  [self paste:sender];
  [[NSPasteboard generalPasteboard] clearContents];
}

- (BOOL)_isCurrentSelectionAnInput
{
  auto currentSection = [_componentDetailController selectedSection];

  BOOL isInput = YES;
  if (_portOutputsSection == currentSection) {
    isInput = NO;
  } else if (auto category = DESafeCastToClass(currentSection, DEComponentPopoverPortCategorySection)) {
    auto testPort = category.ports.firstObject;
    auto foundPort = [_portInputsSection.ports
      de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull object, NSUInteger idx, BOOL *stop) {
        return testPort.identifier == object.identifier;
      }];

    isInput = (foundPort != nil);
  }

  return isInput;
}

- (void)copy:(id)sender
{
  NSMutableArray<DEPortModel *> *ports = [NSMutableArray array];
  auto selectedRows = [_componentDetailController selectedRepresentedObjects];
  for (id obj in selectedRows) {
    if (auto section = DESafeCastToClass(obj, DEComponentPopoverPortCategorySection)) {
      [ports addObjectsFromArray:section.ports];
      continue;
    }
    DEPortModel *port = DESafeCastToClass(obj, DEPortModel);
    if (port) {
      [ports addObject:port];
    }
  }

  // If we have ports selected. Write them to the pasteboard.
  if (ports.count) {
    DEPastePortInfo *pasteInfo = [self _isCurrentSelectionAnInput]
      ? [DEPastePortInfo pasteInfoWithInputPorts:ports outputPort:@[]]
      : [DEPastePortInfo pasteInfoWithInputPorts:@[] outputPort:ports];
    [pasteInfo writeToPasteboard:[NSPasteboard generalPasteboard]];
  }
}

- (void)paste:(id)sender
{
  NSPasteboard *p = [NSPasteboard generalPasteboard];
  if (![DEPastePortInfo pasteboardContainsUsableData:p]) {
    return;
  }

  auto pasteInfo = [DEPastePortInfo pasteInfoFromPasteboard:p];

  if (pasteInfo.inputPorts.count) {
    [_mutationController mutateByAddingPorts:pasteInfo.inputPorts isInput:YES];
  }

  if (pasteInfo.outputPorts.count) {
    [_mutationController mutateByAddingPorts:pasteInfo.outputPorts isInput:NO];
  }
}

@end
