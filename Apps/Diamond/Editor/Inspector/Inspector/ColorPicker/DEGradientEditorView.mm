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

#import "DEGradientEditorView.h"

#import <DYDesktop/DYDividerNode.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYLayout.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Inspector/DEDocumentSwatchGridView.h>
#import <Inspector/DEGradientBarView.h>
#import <Inspector/DEInspectorAnchorView.h>
#import <Inspector/DEInspectorColorWell.h>
#import <Inspector/DEInspectorPopupButton.h>
#import <Inspector/DEInspectorTextField.h>
#import <Inspector/DEInspectorTextField+Subclass.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/color_utils.h>
#import <diamond/foundation/gradient_color_utils.h>

using namespace diamond;

using namespace diamond::engine;

static const CGFloat kHorizontalPadding = 8.0;
static const CGFloat kGradientBarHeight = 40.0;
static const CGFloat kDropdownLeftMargin = 10.0;
static const CGFloat kFieldHeight = 22.0;
static const CGFloat kFieldWidth = 60.0;
static const CGFloat kSmallFieldWidth = 50.0;
static const CGFloat kFieldSpacing = 8.0;
static const CGFloat kLabelToAnchorSpacing = 18.0;
static const CGFloat kLabelWidth = 32.0;
static const CGFloat kAnchorWidth = 75.0;
static const CGFloat kAnchorHeight = 27.0;
static const CGFloat kStopRowHeight = 32.0;
static const CGFloat kColorWellSize = 27.0;

#pragma mark - Gradient Stop Text Field

@interface _DEGradientStopTextField : DEInspectorTextField
@property (nonatomic, copy) void (^onFocus)(_DEGradientStopTextField *);
@end

@implementation _DEGradientStopTextField

- (void)textFieldDidBecomeFirstResponder:(NSTextField *)field
{
  [super textFieldDidBecomeFirstResponder:field];
  if (_onFocus) {
    _onFocus(self);
  }
}

@end

#pragma mark - Stop Row Model

@interface _DEGradientStopRow : NSObject
@property (nonatomic, strong) _DEGradientStopTextField *positionField;
@property (nonatomic, strong) DEInspectorColorWell *colorWell;
@property (nonatomic, strong) _DEGradientStopTextField *hexField;
@property (nonatomic, strong) _DEGradientStopTextField *alphaField;
@end

@implementation _DEGradientStopRow
@end

@interface DEGradientEditorView () <DEGradientBarViewDelegate, DEDocumentSwatchGridViewDelegate, NSTextFieldDelegate>
@end

@implementation DEGradientEditorView {
  DYContainer *_root;
  GradientColor _gradientColor;

  // Gradient type dropdown
  DEInspectorPopupButton *_typeDropdown;

  // Draggable gradient bar
  DEGradientBarView *_gradientBarView;

  // Position
  DYLabel *_positionHeaderLabel;
  DEInspectorAnchorView *_startAnchorView;
  DEInspectorAnchorView *_endAnchorView;
  DEInspectorTextField *_startXField;
  DEInspectorTextField *_startYField;
  DEInspectorTextField *_endXField;
  DEInspectorTextField *_endYField;

  // Stops
  DYLabel *_stopsHeaderLabel;
  DYPushButton *_minusStopButton;
  DYPushButton *_plusStopButton;
  DYContainer *_stopsContainer;
  NSMutableArray<_DEGradientStopRow *> *_stopRows;
  NSUInteger _selectedStopIndex;

  // Document gradients
  DYLabel *_documentGradientsHeaderLabel;
  DEDocumentSwatchGridView *_documentSwatchGrid;
  DYNode *_documentSwatchGridNode;

  DEInspectorTextField *_ratioField;
  DYContainer *_ratioRow;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  _root = [DYContainer newWithView:self];
  _root.size = [DYSize fromCGSize:frameRect.size];
  _root.direction = DYContainerDirectionVertical;
  _root.paddings = [DYEdgeInsets T:12 R:0 B:16 L:0];
  _root.verticalSpacing = [DYSpacing Fixed:12];

  // Type dropdown
  _typeDropdown = [[DEInspectorPopupButton alloc] initWithFrame:NSMakeRect(0, 0, 100, 22)];
  [_typeDropdown addItemsWithTitles:@[ @"Linear", @"Radial" ]];
  [_typeDropdown selectItemAtIndex:0];
  [_typeDropdown addTarget:self action:@selector(_typeChanged:) forControlEvents:DEControlEventValueChanged];

  DYNode *dropdownNode = [DYNode newWithView:(id<DYViewProtocol>)_typeDropdown];
  dropdownNode.size = [DYSize W:[DYDimension Fixed:100] H:[DYDimension Fixed:22]];
  dropdownNode.margins = [DYEdgeInsets T:0 R:0 B:0 L:kDropdownLeftMargin];
  [_root addChild:dropdownNode];

  // Gradient bar
  _gradientBarView = [[DEGradientBarView alloc] initWithFrame:NSMakeRect(0, 0, 280, kGradientBarHeight)];
  _gradientBarView.delegate = self;

  DYNode *barNode = [DYNode newWithView:_gradientBarView];
  barNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kGradientBarHeight]];
  barNode.margins = [DYEdgeInsets T:-2 R:kHorizontalPadding B:0 L:kHorizontalPadding];
  [_root addChild:barNode];

  // Default gradient
  _gradientColor.type = GradientColorType::LINEAR;
  _gradientColor.startPosition = {0, 0};
  _gradientColor.endPosition = {1, 1};
  _gradientColor.gradientStops = {
    {0.0, {1, 1, 1, 1}},
    {1.0, {0, 0, 0, 1}},
  };

  // Position
  [self _createPositionSection];

  // Stops
  [self _createStopsSection];

  // Document gradients
  [self _createDocumentGradientsSection];

  [self _syncUI];
  _selectedStopIndex = 0;

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root layoutIfNeeded];
}

- (CGFloat)preferredHeight
{
  // Use DYLayout to compute the height of the view
  DYSize *originalSize = _root.size;
  _root.size = [DYSize W:originalSize.width H:DYDimension.Auto];
  CGSize computed = [_root rootSizeComputingIfNecessary];
  _root.size = originalSize;
  return computed.height;
}

- (void)_notifyPreferredHeightChanged
{
  [_delegate gradientEditorView:self didChangePreferredHeight:self.preferredHeight];
}

- (void)_applyGradientColor:(const GradientColor &)newGradient
{
  NSUInteger oldCount = _gradientColor.gradientStops.size();
  GradientColorType oldType = _gradientColor.type;
  _gradientColor = newGradient;
  [self _syncUI];
  if (_gradientColor.gradientStops.size() != oldCount || _gradientColor.type != oldType) {
    [self _notifyPreferredHeightChanged];
  }
}

#pragma mark - Public

- (void)updateWithGradientColor:(const GradientColor &)gradientColor
{
  _documentSwatchGrid.selectedIndex = NSNotFound;
  [self _applyGradientColor:gradientColor];
}

- (void)updateStopColor:(NSColor *)color atIndex:(NSUInteger)index
{
  auto &stops = _gradientColor.gradientStops;
  if (index >= stops.size()) {
    return;
  }

  CGFloat r = 0, g = 0, b = 0, a = 1;
  NSColor *srgbColor = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  [srgbColor getRed:&r green:&g blue:&b alpha:&a];
  stops[index].color = {r, g, b, a};

  [self _syncUI];
  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

- (void)resetGradientWithSolidColor:(NSColor *)color
{
  _documentSwatchGrid.selectedIndex = NSNotFound;

  CGFloat r = 0, g = 0, b = 0, a = 1;
  NSColor *srgbColor = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  [srgbColor getRed:&r green:&g blue:&b alpha:&a];

  GradientColor newGradient;
  newGradient.type = GradientColorType::LINEAR;
  newGradient.startPosition = {0, 0};
  newGradient.endPosition = {1, 1};
  newGradient.gradientStops = {
    {0.0, {static_cast<float>(r), static_cast<float>(g), static_cast<float>(b), static_cast<float>(a)}},
    {1.0, {0, 0, 0, 1}},
  };

  [self _applyGradientColor:newGradient];
  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

- (NSColor *)firstStopColor
{
  if (_gradientColor.gradientStops.empty()) {
    return nil;
  }

  const auto &firstStop = _gradientColor.gradientStops.front();
  return [NSColor colorWithSRGBRed:firstStop.color.x
                             green:firstStop.color.y
                              blue:firstStop.color.z
                             alpha:firstStop.color.w];
}

#pragma mark - Private

- (void)_syncUI
{
  switch (_gradientColor.type) {
    case GradientColorType::LINEAR:
      [_typeDropdown selectItemAtIndex:0];
      break;
    case GradientColorType::RADIAL:
      [_typeDropdown selectItemAtIndex:1];
      break;
    case GradientColorType::NONE:
    default:
      [_typeDropdown selectItemAtIndex:0];
      break;
  }

  // Update position fields
  _startXField.value = [NSString stringWithFormat:@"%.2f", _gradientColor.startPosition.x];
  _startYField.value = [NSString stringWithFormat:@"%.2f", _gradientColor.startPosition.y];
  _endXField.value = [NSString stringWithFormat:@"%.2f", _gradientColor.endPosition.x];
  _endYField.value = [NSString stringWithFormat:@"%.2f", _gradientColor.endPosition.y];

  // Update anchor views
  _startAnchorView.point = CGPointMake(_gradientColor.startPosition.x, _gradientColor.startPosition.y);
  _endAnchorView.point = CGPointMake(_gradientColor.endPosition.x, _gradientColor.endPosition.y);
  [_startAnchorView setNeedsDisplay:YES];
  [_endAnchorView setNeedsDisplay:YES];

  // Update stepper button state
  _minusStopButton.enabled = (_gradientColor.gradientStops.size() > 2);

  _ratioRow.enable = (_gradientColor.type == GradientColorType::RADIAL);
  _ratioField.value = [NSString stringWithFormat:@"%.2f", _gradientColor.ratio];

  // Update gradient bar
  [_gradientBarView updateWithGradientColor:_gradientColor];

  // Update stop rows
  [self _updateStopRows];
}

- (void)_typeChanged:(DEInspectorPopupButton *)sender
{
  GradientColorType newType = (sender.selectedIndex == 0) ? GradientColorType::LINEAR : GradientColorType::RADIAL;

  if (_gradientColor.type == newType) {
    return;
  }

  _gradientColor.type = newType;
  _ratioRow.enable = (newType == GradientColorType::RADIAL);
  [self _notifyPreferredHeightChanged];

  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

- (void)_createPositionSection
{
  // Header
  NSAttributedString *headerAttrString = [[NSAttributedString alloc]
    initWithString:NSLocalizedString(@"POSITION", @"Header for position section in gradient editor")
        attributes:@{
          NSFontAttributeName : [NSFont fbeAssetManagerDetailsSectionTitle],
          NSForegroundColorAttributeName : [NSColor deTextPrimary],
        }];
  _positionHeaderLabel = [[DYLabel alloc] initWithAttributedString:headerAttrString];

  DYNode *headerNode = [DYNode newWithView:_positionHeaderLabel];
  headerNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  headerNode.margins = [DYEdgeInsets T:4 R:0 B:0 L:kHorizontalPadding];
  [_root addChild:headerNode];

  auto createPositionField = ^DEInspectorTextField *(NSString *prefix) {
    DEInspectorTextField *field = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
    field.prefix = prefix;
    field.delegate = self;
    return field;
  };

  auto createPositionRow = ^DYContainer *(
    NSString *label, DEInspectorAnchorView *anchorView, DEInspectorTextField *xField, DEInspectorTextField *yField) {
    DYContainer *row = [DYContainer newWithView:[DYView new]];
    row.direction = DYContainerDirectionHorizontal;
    row.horizontalSpacing = [DYSpacing Fixed:kFieldSpacing];
    row.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kAnchorHeight]];
    row.alignment = DYAlignmentLeft;

    // Label
    NSAttributedString *labelAttrString =
      [[NSAttributedString alloc] initWithString:label
                                      attributes:@{
                                        NSFontAttributeName : [NSFont fbeSmallSystemControlFont],
                                        NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                      }];
    DYLabel *labelView = [[DYLabel alloc] initWithAttributedString:labelAttrString];
    DYNode *labelNode = [DYNode newWithView:labelView];
    labelNode.size = [DYSize W:[DYDimension Fixed:kLabelWidth] H:DYDimension.Auto];
    labelNode.margins = [DYEdgeInsets T:7 R:6 B:0 L:0];
    [row addChild:labelNode];

    // Anchor view
    DYNode *anchorNode = [DYNode newWithView:(id<DYViewProtocol>)anchorView];
    anchorNode.size = [DYSize W:[DYDimension Fixed:kAnchorWidth] H:[DYDimension Fixed:kAnchorHeight]];
    anchorNode.margins = [DYEdgeInsets T:0 R:0 B:0 L:kLabelToAnchorSpacing - kFieldSpacing];
    [row addChild:anchorNode];

    // X field
    DYNode *xNode = [DYNode newWithView:(id<DYViewProtocol>)xField];
    xNode.size = [DYSize W:[DYDimension Fixed:kFieldWidth] H:[DYDimension Fixed:kFieldHeight]];
    xNode.margins = [DYEdgeInsets T:3 R:0 B:0 L:0];
    [row addChild:xNode];

    // Y field
    DYNode *yNode = [DYNode newWithView:(id<DYViewProtocol>)yField];
    yNode.size = [DYSize W:[DYDimension Fixed:kFieldWidth] H:[DYDimension Fixed:kFieldHeight]];
    yNode.margins = [DYEdgeInsets T:3 R:0 B:0 L:0];
    [row addChild:yNode];

    return row;
  };

  // Start anchor view
  _startAnchorView = [[DEInspectorAnchorView alloc] initWithFrame:CGRectMake(0, 0, kAnchorWidth, kAnchorHeight)];
  [_startAnchorView addTarget:self action:@selector(_startAnchorChanged:) forControlEvents:DEControlEventValueChanged];
  _startAnchorView.borderColor = [NSColor secondaryLabelColor];
  _startAnchorView.selectedColor = [NSColor deTextPrimary];

  // End anchor view
  _endAnchorView = [[DEInspectorAnchorView alloc] initWithFrame:CGRectMake(0, 0, kAnchorWidth, kAnchorHeight)];
  [_endAnchorView addTarget:self action:@selector(_endAnchorChanged:) forControlEvents:DEControlEventValueChanged];
  _endAnchorView.borderColor = [NSColor secondaryLabelColor];
  _endAnchorView.selectedColor = [NSColor deTextPrimary];

  _startXField = createPositionField(@"X");
  _startYField = createPositionField(@"Y");
  _endXField = createPositionField(@"X");
  _endYField = createPositionField(@"Y");

  for (DEInspectorTextField *field in @[ _startXField, _startYField, _endXField, _endYField ]) {
    [field addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self
                                                                                   action:@selector(_onScrub:)]];
  }

  // Start row
  DYContainer *startRow = createPositionRow(
    NSLocalizedString(@"Start", @"Start position of gradient"), _startAnchorView, _startXField, _startYField);
  startRow.margins = [DYEdgeInsets T:0 R:kHorizontalPadding B:-4 L:kHorizontalPadding];
  [_root addChild:startRow];

  // End row
  DYContainer *endRow =
    createPositionRow(NSLocalizedString(@"End", @"End position of gradient"), _endAnchorView, _endXField, _endYField);
  endRow.margins = [DYEdgeInsets T:0 R:kHorizontalPadding B:0 L:kHorizontalPadding];
  [_root addChild:endRow];

  _ratioRow = [self _createRatioRow];
  _ratioRow.margins = [DYEdgeInsets T:0 R:kHorizontalPadding B:0 L:kHorizontalPadding];
  _ratioRow.enable = NO;
  [_root addChild:_ratioRow];
}

- (DYContainer *)_createRatioRow
{
  DYContainer *row = [DYContainer newWithView:[DYView new]];
  row.direction = DYContainerDirectionHorizontal;
  row.horizontalSpacing = [DYSpacing Fixed:kFieldSpacing];
  row.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kAnchorHeight]];
  row.alignment = DYAlignmentLeft;

  // Label
  NSAttributedString *labelAttrString =
    [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Ratio", @"Ratio of radial gradient")
                                    attributes:@{
                                      NSFontAttributeName : [NSFont fbeSmallSystemControlFont],
                                      NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                    }];
  DYLabel *labelView = [[DYLabel alloc] initWithAttributedString:labelAttrString];
  DYNode *labelNode = [DYNode newWithView:labelView];
  labelNode.size = [DYSize W:[DYDimension Fixed:kLabelWidth] H:DYDimension.Auto];
  labelNode.margins = [DYEdgeInsets T:7 R:6 B:0 L:0];
  [row addChild:labelNode];

  // Text field
  _ratioField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  _ratioField.delegate = self;
  [_ratioField addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self
                                                                                       action:@selector(_onScrub:)]];

  DYNode *fieldNode = [DYNode newWithView:static_cast<id<DYViewProtocol>>(_ratioField)];
  fieldNode.size = [DYSize W:[DYDimension Fixed:kFieldWidth] H:[DYDimension Fixed:kFieldHeight]];
  fieldNode.margins = [DYEdgeInsets T:3 R:0 B:0 L:kLabelToAnchorSpacing - kFieldSpacing];
  [row addChild:fieldNode];

  return row;
}

#pragma mark - Document Gradients section

- (void)_createDocumentGradientsSection
{
  DYDividerNode *dividerNode = [DYDividerNode horizontalDividerWithColor:[NSColor deUIBlack15]];
  [_root addChild:dividerNode];

  NSAttributedString *headerAttrString = [[NSAttributedString alloc]
    initWithString:NSLocalizedString(@"DOCUMENT GRADIENTS",
                                     @"Header for document gradients section in gradient picker tab")
        attributes:@{
          NSFontAttributeName : [NSFont fbeAssetManagerDetailsSectionTitle],
          NSForegroundColorAttributeName : [NSColor deTextPrimary],
        }];
  _documentGradientsHeaderLabel = [[DYLabel alloc] initWithAttributedString:headerAttrString];

  // Header
  DYNode *headerNode = [DYNode newWithView:_documentGradientsHeaderLabel];
  headerNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  headerNode.margins = [DYEdgeInsets Left:kHorizontalPadding];
  [_root addChild:headerNode];

  // Swatches
  _documentSwatchGrid = [[DEDocumentSwatchGridView alloc] initWithFrame:NSZeroRect];
  _documentSwatchGrid.delegate = self;

  _documentSwatchGridNode = [DYNode newWithView:_documentSwatchGrid];
  _documentSwatchGridNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:_documentSwatchGrid.preferredHeight]];
  [_root addChild:_documentSwatchGridNode];
}

- (void)setDocumentGradients:(NSArray<DEValue *> *)gradients
{
  [_documentSwatchGrid setSwatches:gradients];
  _documentSwatchGridNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:_documentSwatchGrid.preferredHeight]];
  [self _notifyPreferredHeightChanged];
}

- (void)refreshDocumentGradients
{
  NSArray<DEValue *> *gradients = [_delegate documentGradientsForGradientEditorView:self];
  [self setDocumentGradients:gradients ?: @[]];
}

#pragma mark - DEDocumentSwatchGridViewDelegate

- (void)swatchGridView:(DEDocumentSwatchGridView *)view didSelectSwatchAtIndex:(NSUInteger)index
{
  // Deselect any selected gradient stop since a swatch is now selected
  _gradientBarView.selectedStopIndex = NSNotFound;
  [self _updateColorWellSelectionForIndex:NSNotFound];
  [_delegate gradientEditorViewDidDeselectAllStops:self];

  NSArray<DEValue *> *gradients = [_delegate documentGradientsForGradientEditorView:self];
  if (index >= gradients.count) {
    return;
  }

  DEValue *gradientValue = gradients[index];
  GradientColor newGradient = gradientValue.gradientColorValue;

  if (newGradient.gradientStops.size() >= 2) {
    [self _applyGradientColor:newGradient];
    [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
  }
}

- (void)swatchGridView:(DEDocumentSwatchGridView *)view didRequestDeleteSwatchAtIndex:(NSUInteger)index
{
  [_delegate gradientEditorView:self didDeleteDocumentGradientAtIndex:index];
  // Reset selected index after deletion
  _documentSwatchGrid.selectedIndex = NSNotFound;
  // Refresh the swatch grid
  [self refreshDocumentGradients];
}

- (void)swatchGridViewDidRequestAddSwatch:(DEDocumentSwatchGridView *)view
{
  DEValue *gradientValue = [DEValue valueWithGradientColor:_gradientColor];
  [_delegate gradientEditorView:self didSaveDocumentGradient:gradientValue];

  // Refresh the swatch grid to show the newly saved gradient
  NSArray<DEValue *> *gradients = [_delegate documentGradientsForGradientEditorView:self];
  if (gradients == nil) {
    gradients = @[];
  }

  [self setDocumentGradients:gradients];
}

#pragma mark - Gradient Stops section

- (void)_createStopsSection
{
  _stopRows = [NSMutableArray new];
  DYContainer *stopsSection = [DYContainer newWithView:[DYView new]];
  stopsSection.direction = DYContainerDirectionVertical;
  stopsSection.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  stopsSection.verticalSpacing = [DYSpacing Fixed:8];

  // Header row
  DYContainer *headerRow = [DYContainer newWithView:[DYView new]];
  headerRow.direction = DYContainerDirectionHorizontal;
  headerRow.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kFieldHeight]];
  headerRow.margins = [DYEdgeInsets T:0 R:kHorizontalPadding B:0 L:kHorizontalPadding];
  headerRow.alignment = DYAlignmentCenter;

  NSAttributedString *headerAttrString =
    [[NSAttributedString alloc] initWithString:NSLocalizedString(@"STOPS", "Header for gradient stops section")
                                    attributes:@{
                                      NSFontAttributeName : [NSFont fbeAssetManagerDetailsSectionTitle],
                                      NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                    }];
  _stopsHeaderLabel = [[DYLabel alloc] initWithAttributedString:headerAttrString];

  DYNode *headerLabelNode = [DYNode newWithView:_stopsHeaderLabel];
  headerLabelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [headerRow addChild:headerLabelNode];

  // Stepper buttons
  DYContainer *stepperContainer = [DYContainer newWithView:[DYView new]];
  stepperContainer.direction = DYContainerDirectionHorizontal;
  stepperContainer.size = [DYSize W:[DYDimension Fixed:2 * kFieldHeight + 8] H:DYDimension.Auto];

  _minusStopButton = [[DYPushButton alloc] init];
  _minusStopButton.title = @"\u2212";
  _minusStopButton.target = self;
  _minusStopButton.action = @selector(_removeStopClicked:);

  DYNode *minusNode = DYPushButtonAdjustNode([DYNode newWithView:_minusStopButton]);
  minusNode.size = [DYSize W:[DYDimension Fixed:kFieldHeight] H:[DYDimension Fixed:kFieldHeight]];
  minusNode.margins = [DYEdgeInsets T:0 R:4 B:0 L:0];
  [stepperContainer addChild:minusNode];

  _plusStopButton = [[DYPushButton alloc] init];
  _plusStopButton.title = @"+";
  _plusStopButton.target = self;
  _plusStopButton.action = @selector(_addStopClicked:);

  DYNode *plusNode = DYPushButtonAdjustNode([DYNode newWithView:_plusStopButton]);
  plusNode.size = [DYSize W:[DYDimension Fixed:kFieldHeight] H:[DYDimension Fixed:kFieldHeight]];
  plusNode.margins = [DYEdgeInsets T:0 R:0 B:0 L:4];

  [stepperContainer addChild:plusNode];
  [headerRow addChild:stepperContainer];
  [stopsSection addChild:headerRow];

  // Gradient stop rows
  _stopsContainer = [DYContainer newWithView:[DYView new]];
  _stopsContainer.direction = DYContainerDirectionVertical;
  _stopsContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  _stopsContainer.verticalSpacing = [DYSpacing Fixed:4];
  _stopsContainer.margins = [DYEdgeInsets T:0 R:kHorizontalPadding B:0 L:kHorizontalPadding];
  [self _buildStopRows];

  [stopsSection addChild:_stopsContainer];
  [_root addChild:stopsSection];
}

- (DYContainer *)_createStopRowWithPosition:(DEInspectorTextField *)positionField
                                  colorWell:(DEInspectorColorWell *)colorWell
                                   hexField:(DEInspectorTextField *)hexField
                                 alphaField:(DEInspectorTextField *)alphaField
{
  DYContainer *row = [DYContainer newWithView:[DYView new]];
  row.direction = DYContainerDirectionHorizontal;
  row.horizontalSpacing = [DYSpacing Fixed:kFieldSpacing];
  row.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kStopRowHeight]];
  row.alignment = DYAlignmentCenter;

  DYNode *positionNode = [DYNode newWithView:(id<DYViewProtocol>)positionField];
  positionNode.size = [DYSize W:[DYDimension Fixed:kSmallFieldWidth] H:[DYDimension Fixed:kFieldHeight]];
  [row addChild:positionNode];

  DYNode *colorWellNode = [DYNode newWithView:(id<DYViewProtocol>)colorWell];
  colorWellNode.size = [DYSize Same:[DYDimension Fixed:kColorWellSize]];
  [row addChild:colorWellNode];

  DYNode *hexNode = [DYNode newWithView:(id<DYViewProtocol>)hexField];
  hexNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kFieldHeight]];
  [row addChild:hexNode];

  DYNode *alphaNode = [DYNode newWithView:(id<DYViewProtocol>)alphaField];
  alphaNode.size = [DYSize W:[DYDimension Fixed:kSmallFieldWidth] H:[DYDimension Fixed:kFieldHeight]];
  [row addChild:alphaNode];

  return row;
}

- (void)_buildStopRows
{
  [_stopRows removeAllObjects];

  for (DYNode *child in [_stopsContainer.children copy]) {
    [_stopsContainer removeChild:child];
  }

  const auto &stops = _gradientColor.gradientStops;

  auto __weak weakSelf = self;
  void (^onFocus)(_DEGradientStopTextField *) = ^(_DEGradientStopTextField *field) {
    [weakSelf _stopFieldDidFocus:field];
  };

  for (const auto &stop : stops) {
    _DEGradientStopRow *stopRow = [_DEGradientStopRow new];
    stopRow.positionField = [[_DEGradientStopTextField alloc] initWithFrame:CGRectZero];
    stopRow.positionField.value = [NSString stringWithFormat:@"%.2f", stop.position];
    stopRow.positionField.delegate = self;

    stopRow.colorWell = [[DEInspectorColorWell alloc] initWithFrame:CGRectZero];
    stopRow.colorWell.color = [NSColor colorWithDeviceRed:stop.color.x
                                                    green:stop.color.y
                                                     blue:stop.color.z
                                                    alpha:stop.color.w];
    stopRow.colorWell.borderColor = [NSColor clearColor];
    [stopRow.colorWell setTarget:self forClickAction:@selector(_colorWellClicked:)];

    stopRow.hexField = [[_DEGradientStopTextField alloc] initWithFrame:CGRectZero];
    stopRow.hexField.prefix = @"#";
    stopRow.hexField.value =
      diamond::toNSString(RGBATOHEX(rgba {stop.color.x, stop.color.y, stop.color.z, stop.color.w}, true));
    stopRow.hexField.delegate = self;

    stopRow.alphaField = [[_DEGradientStopTextField alloc] initWithFrame:CGRectZero];
    stopRow.alphaField.prefix = @"A";
    stopRow.alphaField.value = [NSString stringWithFormat:@"%.0f", stop.color.w * 100];
    stopRow.alphaField.delegate = self;

    stopRow.positionField.onFocus = onFocus;
    stopRow.hexField.onFocus = onFocus;
    stopRow.alphaField.onFocus = onFocus;

    [stopRow.positionField
      addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(_onScrub:)]];
    [stopRow.alphaField
      addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(_onScrub:)]];

    DYContainer *row = [self _createStopRowWithPosition:stopRow.positionField
                                              colorWell:stopRow.colorWell
                                               hexField:stopRow.hexField
                                             alphaField:stopRow.alphaField];
    [_stopRows addObject:stopRow];
    [_stopsContainer addChild:row];
  }

  // Restore selection state
  if (_selectedStopIndex != NSNotFound && _selectedStopIndex < _stopRows.count) {
    _stopRows[_selectedStopIndex].colorWell.selected = YES;
  }

  [_stopsContainer layoutIfNeeded];
  [self _configureKeyViewLoop];
}

#pragma mark - Tab Navigation

- (void)_configureKeyViewLoop
{
  NSArray<NSView *> *views = [self _tabbableViews];
  for (NSUInteger i = 0; i < views.count; i++) {
    views[i].nextKeyView = views[(i + 1) % views.count];
  }
}

- (NSArray<NSView *> *)_tabbableViews
{
  NSMutableArray<NSView *> *views = [NSMutableArray array];

  [views addObject:_startAnchorView];
  [views addObject:_startXField.viewForKeyViewLoop];
  [views addObject:_startYField.viewForKeyViewLoop];
  [views addObject:_endAnchorView];
  [views addObject:_endXField.viewForKeyViewLoop];
  [views addObject:_endYField.viewForKeyViewLoop];

  for (_DEGradientStopRow *row in _stopRows) {
    [views addObject:row.positionField.viewForKeyViewLoop];
    [views addObject:row.hexField.viewForKeyViewLoop];
    [views addObject:row.alphaField.viewForKeyViewLoop];
  }

  return views;
}

- (void)_tabFromView:(NSView *)currentView forward:(BOOL)forward
{
  NSArray<NSView *> *views = [self _tabbableViews];
  NSUInteger index = [views indexOfObject:currentView];
  if (index == NSNotFound) {
    return;
  }

  NSUInteger nextIndex;
  if (forward) {
    nextIndex = (index + 1) % views.count;
  } else {
    nextIndex = (index == 0) ? views.count - 1 : index - 1;
  }

  // Ending editing may rebuild stop rows, invalidating view references.
  [self.window makeFirstResponder:nil];

  NSArray<NSView *> *updatedViews = [self _tabbableViews];
  if (nextIndex < updatedViews.count) {
    [self.window makeFirstResponder:updatedViews[nextIndex]];
  }
}

- (void)_updateStopRows
{
  const auto &stops = _gradientColor.gradientStops;
  if (stops.size() != _stopRows.count) {
    [self _buildStopRows];
    return;
  }

  for (NSUInteger i = 0; i < stops.size(); i++) {
    const auto &stop = stops[i];
    _DEGradientStopRow *row = _stopRows[i];
    row.positionField.value = [NSString stringWithFormat:@"%.2f", stop.position];
    row.colorWell.color = [NSColor colorWithDeviceRed:stop.color.x
                                                green:stop.color.y
                                                 blue:stop.color.z
                                                alpha:stop.color.w];
    row.hexField.value =
      diamond::toNSString(RGBATOHEX(rgba {stop.color.x, stop.color.y, stop.color.z, stop.color.w}, true));
    row.alphaField.value = [NSString stringWithFormat:@"%.0f", stop.color.w * 100];
  }
}

- (void)_updateColorWellSelectionForIndex:(NSUInteger)index
{
  _selectedStopIndex = index;
  for (NSUInteger i = 0; i < _stopRows.count; i++) {
    _stopRows[i].colorWell.selected = (i == index);
  }
}

- (void)_colorWellClicked:(DEInspectorColorWell *)colorWell
{
  NSUInteger index = [self _indexOfStopRowWithColorWell:colorWell];
  if (index == NSNotFound) {
    return;
  }

  [self _selectStopAtIndex:index];

  const auto &stops = _gradientColor.gradientStops;
  if (index < stops.size()) {
    const auto &stop = stops[index];
    NSColor *color = [NSColor colorWithDeviceRed:stop.color.x green:stop.color.y blue:stop.color.z alpha:stop.color.w];
    [_delegate gradientEditorView:self didClickColorWellAtIndex:index withColor:color fromView:colorWell];
  }
}

- (NSUInteger)_indexOfStopRowWithColorWell:(DEInspectorColorWell *)colorWell
{
  for (NSUInteger i = 0; i < _stopRows.count; i++) {
    if (_stopRows[i].colorWell == colorWell) {
      return i;
    }
  }
  return NSNotFound;
}

#pragma mark - Stop Button Actions

- (void)_addStopClicked:(DYPushButton *)sender
{
  const auto &stops = _gradientColor.gradientStops;
  NSUInteger selected = _gradientBarView.selectedStopIndex;
  if (selected >= stops.size()) {
    selected = stops.size() - 1;
  }

  CGFloat newPosition;
  if (selected < stops.size() - 1) {
    // For all stops except the last one, we add a new stop between the selected stop and the one above it.
    newPosition = (stops[selected + 1].position + stops[selected].position) / 2.0;
  } else {
    // For the last stop, we add a new stop between the selected stop and the one below it.
    newPosition = (stops[selected - 1].position + stops[selected].position) / 2.0;
  }

  [self gradientBarView:_gradientBarView didAddStopAtPosition:newPosition];
  [self _notifyPreferredHeightChanged];
}

- (void)_removeStopClicked:(DYPushButton *)sender
{
  auto &stops = _gradientColor.gradientStops;
  if (stops.size() <= 2) {
    return;
  }

  NSUInteger index = _gradientBarView.selectedStopIndex;
  if (index >= stops.size()) {
    return;
  }

  stops.erase(stops.begin() + index);

  NSUInteger newSelection = (index >= stops.size()) ? stops.size() - 1 : index;
  [self _selectStopAtIndex:newSelection];

  [self _syncUI];
  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
  [self _notifyPreferredHeightChanged];
}

#pragma mark - Stop Selection

- (void)_selectStopAtIndex:(NSUInteger)index
{
  const auto &stops = _gradientColor.gradientStops;
  if (index >= stops.size()) {
    return;
  }

  if (_gradientBarView.selectedStopIndex != index) {
    _gradientBarView.selectedStopIndex = index;
    [_gradientBarView setNeedsDisplay:YES];
  }

  [self _updateColorWellSelectionForIndex:index];

  const auto &stop = stops[index];
  NSColor *color = [NSColor colorWithDeviceRed:stop.color.x green:stop.color.y blue:stop.color.z alpha:stop.color.w];
  [_delegate gradientEditorView:self didSelectStopAtIndex:index withColor:color];
}

- (void)_applyStopPosition:(CGFloat)position atIndex:(NSUInteger)index
{
  auto &stops = _gradientColor.gradientStops;
  stops[index].position = position;

  std::sort(
    stops.begin(), stops.end(), [](const GradientStop &a, const GradientStop &b) { return a.position < b.position; });

  for (NSUInteger j = 0; j < stops.size(); j++) {
    if (diamond::math::FloatsEqual(stops[j].position, position)) {
      _selectedStopIndex = j;
      break;
    }
  }

  [self _buildStopRows];
  [_gradientBarView updateWithGradientColor:_gradientColor];
  _gradientBarView.selectedStopIndex = _selectedStopIndex;
  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

- (void)_stopFieldDidFocus:(_DEGradientStopTextField *)field
{
  for (NSUInteger i = 0; i < _stopRows.count; i++) {
    _DEGradientStopRow *row = _stopRows[i];
    if (row.positionField == field || row.hexField == field || row.alphaField == field) {
      [self _selectStopAtIndex:i];
      return;
    }
  }
}

#pragma mark - Anchor Actions

- (void)_startAnchorChanged:(DEInspectorAnchorView *)anchorView
{
  CGPoint point = anchorView.point;
  _gradientColor.startPosition.x = point.x;
  _gradientColor.startPosition.y = point.y;

  _startXField.value = [NSString stringWithFormat:@"%.2f", point.x];
  _startYField.value = [NSString stringWithFormat:@"%.2f", point.y];

  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

- (void)_endAnchorChanged:(DEInspectorAnchorView *)anchorView
{
  CGPoint point = anchorView.point;
  _gradientColor.endPosition.x = point.x;
  _gradientColor.endPosition.y = point.y;

  _endXField.value = [NSString stringWithFormat:@"%.2f", point.x];
  _endYField.value = [NSString stringWithFormat:@"%.2f", point.y];

  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSTextField *textField = notification.object;

  // Handle position fields (Start/End X/Y)
  if ([_startXField ownsTextField:textField] || [_startYField ownsTextField:textField] ||
      [_endXField ownsTextField:textField] || [_endYField ownsTextField:textField]) {
    CGFloat value = [textField.stringValue doubleValue];
    value = std::clamp(value, 0.0, 1.0);

    if ([_startXField ownsTextField:textField]) {
      _gradientColor.startPosition.x = value;
    } else if ([_startYField ownsTextField:textField]) {
      _gradientColor.startPosition.y = value;
    } else if ([_endXField ownsTextField:textField]) {
      _gradientColor.endPosition.x = value;
    } else if ([_endYField ownsTextField:textField]) {
      _gradientColor.endPosition.y = value;
    }

    [self _syncUI];
    [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
    return;
  }

  if ([_ratioField ownsTextField:textField]) {
    CGFloat value = std::clamp([textField.stringValue doubleValue], 0.01, 1.0);
    _gradientColor.ratio = value;
    [self _syncUI];
    [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
    return;
  }

  // Handle stop row fields (position, hex, alpha)
  auto &stops = _gradientColor.gradientStops;

  for (NSUInteger i = 0; i < _stopRows.count; i++) {
    _DEGradientStopRow *row = _stopRows[i];

    if ([row.positionField ownsTextField:textField]) {
      CGFloat newPosition = std::clamp([textField.stringValue doubleValue], 0.0, 1.0);
      [self _applyStopPosition:newPosition atIndex:i];
      return;
    }

    if ([row.hexField ownsTextField:textField]) {
      NSString *hexString = textField.stringValue;
      if ([hexString hasPrefix:@"#"]) {
        hexString = [hexString substringFromIndex:1];
      }

      if (hexString.length == 6 || hexString.length == 8) {
        rgba parsed = HEXTORGBA(diamond::fromNSString(hexString));
        stops[i].color.x = parsed.r;
        stops[i].color.y = parsed.g;
        stops[i].color.z = parsed.b;

        [self _updateStopRows];
        [_gradientBarView updateWithGradientColor:_gradientColor];
        [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
      } else {
        // Invalid hex, revert to current value
        row.hexField.value = diamond::toNSString(
          RGBATOHEX(rgba {stops[i].color.x, stops[i].color.y, stops[i].color.z, stops[i].color.w}, true));
      }
      return;
    }

    if ([row.alphaField ownsTextField:textField]) {
      CGFloat alphaPercent = [textField.stringValue doubleValue];
      alphaPercent = std::clamp(alphaPercent, 0.0, 100.0);
      stops[i].color.w = alphaPercent / 100.0;

      [self _updateStopRows];
      [_gradientBarView updateWithGradientColor:_gradientColor];
      [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
      return;
    }
  }
}

- (BOOL)_scrubView:(NSView *)view percentDelta:(CGFloat)percentDelta alphaDelta:(CGFloat)alphaDelta
{
  NSTextField *textField = DESafeCastToClass(view, NSTextField);
  BOOL handled = NO;

  if (view == _startXField || (textField && [_startXField ownsTextField:textField])) {
    _gradientColor.startPosition.x = std::clamp(_gradientColor.startPosition.x + percentDelta, 0.0, 1.0);
    handled = YES;
  } else if (view == _startYField || (textField && [_startYField ownsTextField:textField])) {
    _gradientColor.startPosition.y = std::clamp(_gradientColor.startPosition.y + percentDelta, 0.0, 1.0);
    handled = YES;
  } else if (view == _endXField || (textField && [_endXField ownsTextField:textField])) {
    _gradientColor.endPosition.x = std::clamp(_gradientColor.endPosition.x + percentDelta, 0.0, 1.0);
    handled = YES;
  } else if (view == _endYField || (textField && [_endYField ownsTextField:textField])) {
    _gradientColor.endPosition.y = std::clamp(_gradientColor.endPosition.y + percentDelta, 0.0, 1.0);
    handled = YES;
  } else if (view == _ratioField || (textField && [_ratioField ownsTextField:textField])) {
    _gradientColor.ratio = std::clamp(_gradientColor.ratio + percentDelta, 0.01, 1.0);
    handled = YES;
  } else {
    auto &stops = _gradientColor.gradientStops;
    for (NSUInteger i = 0; i < _stopRows.count; i++) {
      _DEGradientStopRow *row = _stopRows[i];
      if (view == row.positionField || (textField && [row.positionField ownsTextField:textField])) {
        stops[i].position = std::clamp(stops[i].position + percentDelta, 0.0, 1.0);
        handled = YES;
        break;
      }
      if (view == row.alphaField || (textField && [row.alphaField ownsTextField:textField])) {
        CGFloat pct = stops[i].color.w * 100.0;
        stops[i].color.w = std::clamp(pct + alphaDelta, 0.0, 100.0) / 100.0;
        handled = YES;
        break;
      }
    }
  }

  if (handled) {
    [self _syncUI];
    [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
  }
  return handled;
}

- (BOOL)_scrubControl:(NSControl *)control withSelector:(SEL)commandSelector
{
  const ScrubCommand command = scrubCommandForSelector(commandSelector, NO);
  if (command.size == ScrubSize::None) {
    return NO;
  }
  CGFloat percentDelta = scrubPercent(0, command.size, command.direction, nil);
  CGFloat alphaDelta = scrubFloat(0, command.size, command.direction, nil);
  return [self _scrubView:control percentDelta:percentDelta alphaDelta:alphaDelta];
}

- (void)_onScrub:(DEValueScrubbingGestureRecognizer *)recognizer
{
  if (recognizer.state != NSGestureRecognizerStateChanged) {
    return;
  }
  DEInspectorTextField *field = DESafeCastToClass(recognizer.view, DEInspectorTextField);
  if (!field) {
    return;
  }
  const CGFloat deltaX = floor([recognizer translationInView:field].x - [recognizer previousTranslationInView:field].x);
  if (deltaX == 0) {
    return;
  }
  NSEventModifierFlags flags = [NSEvent modifierFlags];
  CGFloat percentMultiplier = 0.01;
  CGFloat alphaMultiplier = 1.0;
  if (flags & NSEventModifierFlagShift) {
    percentMultiplier = 0.1;
    alphaMultiplier = 10.0;
  } else if (flags & NSEventModifierFlagOption) {
    percentMultiplier = 0.001;
    alphaMultiplier = 0.1;
  }
  [self _scrubView:field percentDelta:deltaX * percentMultiplier alphaDelta:deltaX * alphaMultiplier];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertTab:) || commandSelector == @selector(insertBacktab:)) {
    BOOL forward = (commandSelector == @selector(insertTab:));
    [self _tabFromView:control forward:forward];
    return YES;
  }

  if (commandSelector == @selector(moveUp:) || commandSelector == @selector(moveUpAndModifySelection:) ||
      commandSelector == @selector(moveDown:) || commandSelector == @selector(moveDownAndModifySelection:)) {
    return [self _scrubControl:control withSelector:commandSelector];
  }

  return NO;
}

#pragma mark - DEGradientBarViewDelegate

- (void)gradientBarView:(DEGradientBarView *)view didClickOnStopAtIndex:(NSUInteger)index
{
  _documentSwatchGrid.selectedIndex = NSNotFound;

  [self _selectStopAtIndex:index];

  const auto &stops = _gradientColor.gradientStops;
  if (index < stops.size()) {
    const auto &stop = stops[index];
    NSColor *color = [NSColor colorWithDeviceRed:stop.color.x green:stop.color.y blue:stop.color.z alpha:stop.color.w];
    [_delegate gradientEditorView:self didClickColorWellAtIndex:index withColor:color fromView:_gradientBarView];
  }
}

- (void)gradientBarView:(DEGradientBarView *)view didDragStopAtIndex:(NSUInteger)index toPosition:(CGFloat)position
{
  if (index >= _gradientColor.gradientStops.size()) {
    return;
  }

  [self _applyStopPosition:position atIndex:index];
}

- (void)gradientBarView:(DEGradientBarView *)view didAddStopAtPosition:(CGFloat)position
{
  auto &stops = _gradientColor.gradientStops;

  GradientStop newStop;
  newStop.position = position;
  newStop.color = interpolateColorAtPosition(stops, position);

  stops.push_back(newStop);
  std::sort(
    stops.begin(), stops.end(), [](const GradientStop &a, const GradientStop &b) { return a.position < b.position; });

  // Select the new stop
  for (NSUInteger i = 0; i < stops.size(); i++) {
    if (stops[i].position == newStop.position) {
      [self _selectStopAtIndex:i];
      break;
    }
  }

  [self _syncUI];
  [_delegate gradientEditorView:self didUpdateGradient:_gradientColor];
}

@end
