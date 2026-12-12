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

#import "DEJCellViews.h"

#import <objc/runtime.h>

#import "DEJNode.h"
#import "DEJNodeType.h"
#import "DEJOpaqueValueProvider.h"
#import "DEJPluginRegistry.h"
#import "DEJTypePlugin.h"

static const CGFloat kCellPadding = 4.0;

#pragma mark - Key Cell View

@interface DEJKeyCellView ()
@property (nonatomic, strong) NSTextField *editableTextField;
@end

@implementation DEJKeyCellView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    [self setupViews];
  }
  return self;
}

- (void)setupViews
{
  _editableTextField = [[NSTextField alloc] initWithFrame:NSZeroRect];
  _editableTextField.font = [NSFont systemFontOfSize:12.0];
  _editableTextField.lineBreakMode = NSLineBreakByTruncatingTail;
  _editableTextField.translatesAutoresizingMaskIntoConstraints = NO;
  _editableTextField.delegate = self;
  _editableTextField.bezeled = NO;
  _editableTextField.drawsBackground = NO;
  _editableTextField.focusRingType = NSFocusRingTypeNone;
  _editableTextField.allowsEditingTextAttributes = NO;

  // Disable text field's built-in undo to use our document's undo manager instead
  _editableTextField.cell.allowsUndo = NO;

  [self addSubview:_editableTextField];
  self.textField = _editableTextField;

  [NSLayoutConstraint activateConstraints:@[
    [_editableTextField.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
    [_editableTextField.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
    [_editableTextField.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
  ]];
}

- (void)configureWithNode:(DEJNode *)node
{
  self.node = node;

  // Display key or array index
  NSString *displayKey;
  if (node.key != nil) {
    displayKey = node.key;
  } else if (node.parent != nil && node.parent.type == DEJNodeTypeArray) {
    displayKey = [NSString stringWithFormat:@"%lu", (unsigned long)node.indexInParent];
  } else {
    displayKey = @"Root";
  }

  _editableTextField.stringValue = displayKey;

  // In read-only mode, always disable editing
  // Otherwise, check if the key is editable
  _editableTextField.editable = !self.readOnly && node.isKeyEditable;

  // Style: array indices are gray and non-editable
  if (node.parent != nil && node.parent.type == DEJNodeTypeArray) {
    _editableTextField.textColor = [NSColor secondaryLabelColor];
  } else {
    _editableTextField.textColor = [NSColor labelColor];
  }
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  NSString *newKey = _editableTextField.stringValue;
  DEJNode *node = self.node;

  if (node == nil || !node.isKeyEditable) {
    return;
  }

  // Only notify delegate if key actually changed
  NSString *existingKey = node.key;
  if (existingKey == nil || ![newKey isEqualToString:existingKey]) {
    [self.delegate cellViewDidChangeKey:newKey forNode:node];
  }
}

@end

#pragma mark - Type Cell View

@interface DEJTypeCellView ()
@property (nonatomic, strong) NSPopUpButton *popUpButton;
@property (nonatomic, strong) NSTextField *readOnlyLabel;
@end

@implementation DEJTypeCellView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    [self setupViews];
  }
  return self;
}

- (void)setupViews
{
  // Popup button for type selection (editable mode)
  _popUpButton = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
  _popUpButton.translatesAutoresizingMaskIntoConstraints = NO;
  _popUpButton.font = [NSFont systemFontOfSize:11.0];
  _popUpButton.bordered = NO;
  _popUpButton.controlSize = NSControlSizeSmall;
  [_popUpButton setTarget:self];
  [_popUpButton setAction:@selector(typeChanged:)];

  // Add type options
  [_popUpButton addItemsWithTitles:@[
    DEJNodeTypeDisplayString(DEJNodeTypeObject),
    DEJNodeTypeDisplayString(DEJNodeTypeArray),
    DEJNodeTypeDisplayString(DEJNodeTypeString),
    DEJNodeTypeDisplayString(DEJNodeTypeNumber),
    DEJNodeTypeDisplayString(DEJNodeTypeBoolean),
    DEJNodeTypeDisplayString(DEJNodeTypeNull),
  ]];

  // Store type values as tags
  [_popUpButton itemAtIndex:0].tag = DEJNodeTypeObject;
  [_popUpButton itemAtIndex:1].tag = DEJNodeTypeArray;
  [_popUpButton itemAtIndex:2].tag = DEJNodeTypeString;
  [_popUpButton itemAtIndex:3].tag = DEJNodeTypeNumber;
  [_popUpButton itemAtIndex:4].tag = DEJNodeTypeBoolean;
  [_popUpButton itemAtIndex:5].tag = DEJNodeTypeNull;

  [self addSubview:_popUpButton];

  // Read-only label (read-only mode)
  _readOnlyLabel = [NSTextField labelWithString:@""];
  _readOnlyLabel.font = [NSFont systemFontOfSize:11.0];
  _readOnlyLabel.translatesAutoresizingMaskIntoConstraints = NO;
  _readOnlyLabel.textColor = [NSColor secondaryLabelColor];
  _readOnlyLabel.hidden = YES;
  [self addSubview:_readOnlyLabel];

  [NSLayoutConstraint activateConstraints:@[
    [_popUpButton.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_popUpButton.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [_popUpButton.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

    [_readOnlyLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
    [_readOnlyLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
    [_readOnlyLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
  ]];
}

- (void)configureWithNode:(DEJNode *)node
{
  self.node = node;

  if (node.type == DEJNodeTypeOpaque) {
    _popUpButton.hidden = YES;
    _readOnlyLabel.hidden = NO;
    id value = node.value;
    id<DEJOpaqueValueProvider> provider = self.opaqueValueProvider;
    if (value != nil && provider != nil && [provider canProvideDisplayForValue:value]) {
      _readOnlyLabel.stringValue = [provider displayLabelForValue:value];
    } else {
      _readOnlyLabel.stringValue = DEJNodeTypeDisplayString(DEJNodeTypeOpaque);
    }
    return;
  }

  if (self.readOnly) {
    // Read-only mode: show label instead of popup
    _popUpButton.hidden = YES;
    _readOnlyLabel.hidden = NO;
    _readOnlyLabel.stringValue = DEJNodeTypeDisplayString(node.type);
  } else {
    // Editable mode: show popup
    _popUpButton.hidden = NO;
    _readOnlyLabel.hidden = YES;
    [_popUpButton selectItemWithTag:node.type];
  }
}

- (void)typeChanged:(id)sender
{
  DEJNode *node = self.node;
  if (node == nil || self.readOnly) {
    return;
  }

  NSInteger newType = _popUpButton.selectedItem.tag;
  if (newType != node.type) {
    [self.delegate cellViewDidChangeType:newType forNode:node];
  }
}

@end

#pragma mark - Value Cell View

/// Size of the overflow indicator button.
static const CGFloat kOverflowIndicatorSize = 16.0;
/// Padding between the text and the overflow indicator.
static const CGFloat kOverflowIndicatorPadding = 2.0;
/// Preferred width for the popover text view.
static const CGFloat kPopoverWidth = 400.0;
/// Preferred height for the popover text view.
static const CGFloat kPopoverHeight = 200.0;

@interface DEJValueCellView () <NSPopoverDelegate>
@property (nonatomic, strong) NSTextField *textField_;
@property (nonatomic, strong) NSPopUpButton *boolPopUp;
@property (nonatomic, strong) NSTextField *readOnlyLabel;
@property (nonatomic, strong) NSView *pluginEditorView;
/// Button showing arrow.forward.circle SF Symbol when text is truncated.
@property (nonatomic, strong) NSButton *overflowIndicator;
/// Trailing constraint for the visible text view, adjusted when the overflow indicator shows.
@property (nonatomic, strong) NSLayoutConstraint *textFieldTrailingConstraint;
@property (nonatomic, strong) NSLayoutConstraint *readOnlyLabelTrailingConstraint;
/// The currently displayed string value (for truncation detection).
@property (nonatomic, copy) NSString *currentDisplayString;
/// Whether the node type supports the overflow popover (String or Number).
@property (nonatomic, assign) BOOL supportsOverflow;
/// The currently shown popover, if any.
@property (nonatomic, strong) NSPopover *activePopover;
/// Tracks whether truncation was already computed for the current layout pass.
@property (nonatomic, assign) BOOL truncationDirty;
@property (nonatomic, readwrite, assign) BOOL truncated;
@end

@implementation DEJValueCellView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    _truncationDirty = YES;
    [self setupViews];
  }
  return self;
}

/// Returns the first line of the string (everything before the first newline).
/// If there are no newlines, returns the original string unchanged.
- (NSString *)_firstLineOfString:(NSString *)string
{
  NSRange newlineRange = [string rangeOfString:@"\n"];
  if (newlineRange.location == NSNotFound) {
    return string;
  }
  return [string substringToIndex:newlineRange.location];
}

- (void)setupViews
{
  // Editable text field for String/Number
  _textField_ = [[NSTextField alloc] initWithFrame:NSZeroRect];
  _textField_.font = [NSFont systemFontOfSize:12.0];
  _textField_.lineBreakMode = NSLineBreakByTruncatingTail;
  _textField_.maximumNumberOfLines = 1;
  _textField_.usesSingleLineMode = YES;
  _textField_.cell.wraps = NO;
  _textField_.cell.scrollable = YES;
  _textField_.translatesAutoresizingMaskIntoConstraints = NO;
  _textField_.delegate = self;
  _textField_.bezeled = NO;
  _textField_.drawsBackground = NO;
  _textField_.focusRingType = NSFocusRingTypeNone;
  _textField_.hidden = YES;

  // Disable text field's built-in undo to use our document's undo manager instead
  _textField_.cell.allowsUndo = NO;

  [self addSubview:_textField_];

  // Boolean popup
  _boolPopUp = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
  _boolPopUp.translatesAutoresizingMaskIntoConstraints = NO;
  _boolPopUp.font = [NSFont systemFontOfSize:11.0];
  _boolPopUp.bordered = NO;
  _boolPopUp.controlSize = NSControlSizeSmall;
  [_boolPopUp addItemsWithTitles:@[ @"false", @"true" ]];
  [_boolPopUp itemAtIndex:0].tag = 0;
  [_boolPopUp itemAtIndex:1].tag = 1;
  [_boolPopUp setTarget:self];
  [_boolPopUp setAction:@selector(boolChanged:)];
  _boolPopUp.hidden = YES;
  [self addSubview:_boolPopUp];

  // Read-only label for containers and null (also used for read-only string/number)
  _readOnlyLabel = [NSTextField labelWithString:@""];
  _readOnlyLabel.font = [NSFont systemFontOfSize:12.0];
  _readOnlyLabel.lineBreakMode = NSLineBreakByTruncatingTail;
  _readOnlyLabel.maximumNumberOfLines = 1;
  _readOnlyLabel.usesSingleLineMode = YES;
  _readOnlyLabel.cell.wraps = NO;
  _readOnlyLabel.translatesAutoresizingMaskIntoConstraints = NO;
  _readOnlyLabel.hidden = YES;
  [self addSubview:_readOnlyLabel];

  // Overflow indicator button (arrow.forward.circle SF Symbol)
  NSImage *overflowImage = [NSImage imageWithSystemSymbolName:@"arrow.forward.circle"
                                     accessibilityDescription:@"View full text"];
  if (overflowImage == nil) {
    overflowImage = [NSImage imageNamed:NSImageNameFollowLinkFreestandingTemplate];
  }
  _overflowIndicator = [NSButton buttonWithImage:overflowImage target:self action:@selector(showOverflowPopover)];
  _overflowIndicator.translatesAutoresizingMaskIntoConstraints = NO;
  _overflowIndicator.bordered = NO;
  _overflowIndicator.bezelStyle = NSBezelStyleInline;
  _overflowIndicator.imagePosition = NSImageOnly;
  _overflowIndicator.hidden = YES;
  _overflowIndicator.contentTintColor = [NSColor tertiaryLabelColor];
  [_overflowIndicator setContentHuggingPriority:NSLayoutPriorityRequired
                                 forOrientation:NSLayoutConstraintOrientationHorizontal];
  [_overflowIndicator setContentCompressionResistancePriority:NSLayoutPriorityRequired
                                               forOrientation:NSLayoutConstraintOrientationHorizontal];
  [self addSubview:_overflowIndicator];

  // Trailing constraints (will be adjusted when overflow indicator shows/hides)
  _textFieldTrailingConstraint = [_textField_.trailingAnchor constraintEqualToAnchor:self.trailingAnchor
                                                                            constant:-kCellPadding];
  _readOnlyLabelTrailingConstraint = [_readOnlyLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor
                                                                                   constant:-kCellPadding];

  [NSLayoutConstraint activateConstraints:@[
    [_textField_.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
    _textFieldTrailingConstraint,
    [_textField_.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

    [_boolPopUp.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
    [_boolPopUp.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    [_boolPopUp.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

    [_readOnlyLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
    _readOnlyLabelTrailingConstraint,
    [_readOnlyLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],

    [_overflowIndicator.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
    [_overflowIndicator.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
    [_overflowIndicator.widthAnchor constraintEqualToConstant:kOverflowIndicatorSize],
    [_overflowIndicator.heightAnchor constraintEqualToConstant:kOverflowIndicatorSize],
  ]];
}

- (void)configureWithNode:(DEJNode *)node
{
  self.node = node;

  // Hide all views first
  _textField_.hidden = YES;
  _boolPopUp.hidden = YES;
  _readOnlyLabel.hidden = YES;
  _overflowIndicator.hidden = YES;
  _supportsOverflow = NO;
  _currentDisplayString = nil;
  _truncated = NO;

  // Remove any existing plugin editor view
  if (_pluginEditorView != nil) {
    [_pluginEditorView removeFromSuperview];
    _pluginEditorView = nil;
  }

  // Reset trailing constraints to full width
  _textFieldTrailingConstraint.constant = -kCellPadding;
  _readOnlyLabelTrailingConstraint.constant = -kCellPadding;

  // In read-only mode, always use the read-only label
  if (self.readOnly) {
    // Check if a plugin can render this value (e.g., base64 images)
    id nodeValue = node.value;
    if (nodeValue != nil) {
      id<DEJTypePlugin> plugin = [[DEJPluginRegistry sharedRegistry] pluginForValue:nodeValue];
      if (plugin != nil) {
        NSView *editorView = [plugin editorViewForNode:node];
        if (editorView != nil) {
          _pluginEditorView = editorView;
          _pluginEditorView.translatesAutoresizingMaskIntoConstraints = NO;
          [self addSubview:_pluginEditorView];

          [NSLayoutConstraint activateConstraints:@[
            [_pluginEditorView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
            [_pluginEditorView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
            [_pluginEditorView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_pluginEditorView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
          ]];
          return;
        }
      }
    }

    _readOnlyLabel.hidden = NO;
    switch (node.type) {
      case DEJNodeTypeString: {
        NSString *fullValue = node.value ?: @"";
        _currentDisplayString = fullValue;
        _readOnlyLabel.stringValue = [self _firstLineOfString:fullValue];
        _readOnlyLabel.textColor = [NSColor labelColor];
        _supportsOverflow = YES;
        break;
      }

      case DEJNodeTypeNumber:
        _readOnlyLabel.stringValue = [node.value description] ?: @"0";
        _readOnlyLabel.textColor = [NSColor systemBlueColor];
        _supportsOverflow = YES;
        _currentDisplayString = _readOnlyLabel.stringValue;
        break;

      case DEJNodeTypeBoolean:
        _readOnlyLabel.stringValue = [node.value boolValue] ? @"true" : @"false";
        _readOnlyLabel.textColor = [NSColor systemPurpleColor];
        break;

      case DEJNodeTypeNull:
        _readOnlyLabel.stringValue = @"null";
        _readOnlyLabel.textColor = [NSColor tertiaryLabelColor];
        break;

      case DEJNodeTypeObject:
      case DEJNodeTypeArray:
        _readOnlyLabel.stringValue = [node displayValue];
        _readOnlyLabel.textColor = [NSColor tertiaryLabelColor];
        break;

      case DEJNodeTypeOpaque:
        [self _configureOpaqueWithNode:node];
        break;

      default:
        break;
    }
    _truncationDirty = YES;
    [self setNeedsLayout:YES];
    return;
  }

  // Check if a plugin can handle this value
  id nodeValue = node.value;
  if (nodeValue != nil) {
    id<DEJTypePlugin> plugin = [[DEJPluginRegistry sharedRegistry] pluginForValue:nodeValue];
    if (plugin != nil) {
      NSView *editorView = [plugin editorViewForNode:node];
      if (editorView != nil) {
        _pluginEditorView = editorView;
        _pluginEditorView.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_pluginEditorView];

        [NSLayoutConstraint activateConstraints:@[
          [_pluginEditorView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
          [_pluginEditorView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
          [_pluginEditorView.topAnchor constraintEqualToAnchor:self.topAnchor],
          [_pluginEditorView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        ]];
        return;
      }
    }
  }

  switch (node.type) {
    case DEJNodeTypeString: {
      NSString *fullValue = node.value ?: @"";
      _currentDisplayString = fullValue;
      _textField_.hidden = NO;
      _textField_.stringValue = [self _firstLineOfString:fullValue];
      _textField_.textColor = [NSColor labelColor];
      _textField_.editable = YES;
      _supportsOverflow = YES;
      break;
    }

    case DEJNodeTypeNumber:
      _textField_.hidden = NO;
      _textField_.stringValue = [node.value description] ?: @"0";
      _textField_.textColor = [NSColor systemBlueColor];
      _textField_.editable = YES;
      _supportsOverflow = YES;
      _currentDisplayString = _textField_.stringValue;
      break;

    case DEJNodeTypeBoolean:
      _boolPopUp.hidden = NO;
      [_boolPopUp selectItemWithTag:[node.value boolValue] ? 1 : 0];
      // Apply purple color to match the previous style
      for (NSMenuItem *item in _boolPopUp.itemArray) {
        NSMutableAttributedString *title = [[NSMutableAttributedString alloc] initWithString:item.title];
        [title addAttribute:NSForegroundColorAttributeName
                      value:[NSColor systemPurpleColor]
                      range:NSMakeRange(0, title.length)];
        item.attributedTitle = title;
      }
      break;

    case DEJNodeTypeNull:
      _readOnlyLabel.hidden = NO;
      _readOnlyLabel.stringValue = @"null";
      _readOnlyLabel.textColor = [NSColor tertiaryLabelColor];
      break;

    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
      _readOnlyLabel.hidden = NO;
      _readOnlyLabel.stringValue = [node displayValue];
      _readOnlyLabel.textColor = [NSColor tertiaryLabelColor];
      break;

    case DEJNodeTypeOpaque:
      [self _configureOpaqueWithNode:node];
      break;

    default:
      break;
  }
  _truncationDirty = YES;
  [self setNeedsLayout:YES];
}

#pragma mark - Layout & Truncation Detection

- (void)layout
{
  [super layout];

  if (_truncationDirty) {
    _truncationDirty = NO;
    [self updateTruncationState];
  }
}

- (void)resizeSubviewsWithOldSize:(NSSize)oldSize
{
  [super resizeSubviewsWithOldSize:oldSize];
  _truncationDirty = YES;
  [self setNeedsLayout:YES];
}

- (void)updateTruncationState
{
  if (!_supportsOverflow || _currentDisplayString.length == 0) {
    [self setTruncated:NO animated:NO];
    return;
  }

  // Multi-line text is always considered truncated since the cell shows a single line
  BOOL containsNewlines = [_currentDisplayString rangeOfString:@"\n"].location != NSNotFound;
  if (containsNewlines) {
    [self setTruncated:YES animated:NO];
    return;
  }

  NSFont *font = [NSFont systemFontOfSize:12.0];
  NSDictionary *attributes = @{NSFontAttributeName : font};
  CGFloat textWidth = [_currentDisplayString sizeWithAttributes:attributes].width;

  // Available width is the cell width minus padding on both sides
  CGFloat availableWidth = NSWidth(self.bounds) - (kCellPadding * 2.0);

  BOOL isTruncated = textWidth > availableWidth;
  [self setTruncated:isTruncated animated:NO];
}

- (void)setTruncated:(BOOL)isTruncated animated:(BOOL)animated
{
  if (_truncated == isTruncated) {
    return;
  }

  _truncated = isTruncated;
  _overflowIndicator.hidden = !isTruncated;

  // Adjust trailing constraints so text doesn't overlap the indicator
  CGFloat trailingOffset =
    isTruncated ? -(kOverflowIndicatorSize + kOverflowIndicatorPadding + kCellPadding) : -kCellPadding;

  if (!_textField_.hidden) {
    _textFieldTrailingConstraint.constant = trailingOffset;
    // Disable inline editing when truncated — editing happens through the popover.
    // hitTest: also intercepts clicks, but this is a safety net.
    DEJNode *node = self.node;
    _textField_.editable = isTruncated ? NO : (!self.readOnly && node.isValueEditable);
  }
  if (!_readOnlyLabel.hidden) {
    _readOnlyLabelTrailingConstraint.constant = trailingOffset;
  }

  // Close popover if text no longer truncated
  if (!isTruncated && _activePopover != nil) {
    [_activePopover close];
    _activePopover = nil;
  }
}

#pragma mark - Popover

- (void)showOverflowPopover
{
  if (_activePopover != nil) {
    [_activePopover close];
    _activePopover = nil;
    return;
  }

  DEJNode *node = self.node;
  if (node == nil) {
    return;
  }

  NSString *text = _currentDisplayString ?: @"";
  BOOL editable = !self.readOnly && node.isValueEditable;

  // Build the popover content: a scroll view containing an NSTextView
  NSTextView *textView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, kPopoverWidth, kPopoverHeight)];
  textView.string = text;
  textView.font = [NSFont systemFontOfSize:12.0];
  textView.editable = editable;
  textView.selectable = YES;
  textView.richText = NO;
  textView.allowsUndo = YES;
  textView.textContainerInset = NSMakeSize(8, 8);
  textView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  textView.minSize = NSMakeSize(0, kPopoverHeight);
  textView.maxSize = NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX);
  textView.verticallyResizable = YES;
  textView.horizontallyResizable = NO;
  textView.textContainer.widthTracksTextView = YES;

  if (!editable) {
    textView.backgroundColor = [NSColor controlBackgroundColor];
  }

  NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, kPopoverWidth, kPopoverHeight)];
  scrollView.documentView = textView;
  scrollView.hasVerticalScroller = YES;
  scrollView.hasHorizontalScroller = NO;
  scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  NSViewController *contentVC = [[NSViewController alloc] init];
  contentVC.view = scrollView;

  NSPopover *popover = [[NSPopover alloc] init];
  popover.contentViewController = contentVC;
  popover.contentSize = NSMakeSize(kPopoverWidth, kPopoverHeight);
  popover.behavior = NSPopoverBehaviorTransient;
  popover.delegate = self;
  popover.animates = YES;

  _activePopover = popover;

  [popover showRelativeToRect:self.bounds ofView:self preferredEdge:NSRectEdgeMaxY];

  // When the popover closes, commit any edits
  if (editable) {
    // Store a reference so we can read the text view value on close
    objc_setAssociatedObject(popover, "DEJPopoverTextView", textView, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
}

#pragma mark - NSPopoverDelegate

- (void)popoverWillClose:(NSNotification *)notification
{
  NSPopover *popover = notification.object;
  if (popover == nil) {
    return;
  }

  DEJNode *node = self.node;
  if (node == nil || self.readOnly || !node.isValueEditable) {
    return;
  }

  NSTextView *textView = objc_getAssociatedObject(popover, "DEJPopoverTextView");
  if (textView == nil) {
    return;
  }

  NSString *newText = textView.string;
  NSString *oldText = _currentDisplayString ?: @"";

  if ([newText isEqualToString:oldText]) {
    return;
  }

  id newValue = nil;
  switch (node.type) {
    case DEJNodeTypeString:
      newValue = [newText copy];
      break;

    case DEJNodeTypeNumber: {
      NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
      formatter.numberStyle = NSNumberFormatterDecimalStyle;
      NSNumber *parsed = [formatter numberFromString:newText];
      if (parsed != nil) {
        newValue = parsed;
      } else {
        double doubleValue = [newText doubleValue];
        newValue = @(doubleValue);
      }
      break;
    }

    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
    case DEJNodeTypeBoolean:
    case DEJNodeTypeNull:
    case DEJNodeTypeOpaque:
    default:
      return;
  }

  if (newValue != nil) {
    [self.delegate cellViewDidChangeValue:newValue forNode:node];
  }
}

- (void)popoverDidClose:(NSNotification *)notification
{
  _activePopover = nil;
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  DEJNode *node = self.node;
  if (node == nil || !node.isValueEditable || self.readOnly) {
    return;
  }

  NSString *newStringValue = _textField_.stringValue;
  id newValue = nil;

  switch (node.type) {
    case DEJNodeTypeString:
      newValue = newStringValue;
      break;

    case DEJNodeTypeNumber: {
      NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
      formatter.numberStyle = NSNumberFormatterDecimalStyle;
      NSNumber *parsed = [formatter numberFromString:newStringValue];
      if (parsed != nil) {
        newValue = parsed;
      } else {
        // Try parsing as double directly for scientific notation
        double doubleValue = [newStringValue doubleValue];
        newValue = @(doubleValue);
      }
      break;
    }

    case DEJNodeTypeObject:
    case DEJNodeTypeArray:
    case DEJNodeTypeBoolean:
    case DEJNodeTypeNull:
    case DEJNodeTypeOpaque:
    default:
      return;
  }

  if (newValue != nil) {
    [self.delegate cellViewDidChangeValue:newValue forNode:node];
  }
}

- (void)boolChanged:(id)sender
{
  DEJNode *node = self.node;
  if (node == nil || node.type != DEJNodeTypeBoolean || self.readOnly) {
    return;
  }

  BOOL newValue = (_boolPopUp.selectedItem.tag == 1);
  [self.delegate cellViewDidChangeValue:@(newValue) forNode:node];
}

- (void)showFullImagePopover
{
  DEJNode *node = self.node;
  if (node == nil || node.type != DEJNodeTypeOpaque) {
    return;
  }

  id<DEJOpaqueValueProvider> provider = self.opaqueValueProvider;
  id value = node.value;
  if (provider == nil || value == nil || ![provider canProvideDisplayForValue:value]) {
    return;
  }

  NSImage *fullImage = [provider fullImageForValue:value];
  if (fullImage == nil) {
    return;
  }

  if (_activePopover != nil) {
    [_activePopover close];
    _activePopover = nil;
    return;
  }

  static const CGFloat kImagePopoverMaxSize = 400.0;

  CGSize imageSize = fullImage.size;
  CGFloat scale = 1.0;
  if (imageSize.width > kImagePopoverMaxSize || imageSize.height > kImagePopoverMaxSize) {
    CGFloat scaleW = kImagePopoverMaxSize / imageSize.width;
    CGFloat scaleH = kImagePopoverMaxSize / imageSize.height;
    scale = (scaleW < scaleH) ? scaleW : scaleH;
  }
  CGFloat displayWidth = (imageSize.width * scale > 100.0) ? imageSize.width * scale : 100.0;
  CGFloat displayHeight = (imageSize.height * scale > 100.0) ? imageSize.height * scale : 100.0;

  NSImageView *imageView = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, displayWidth, displayHeight)];
  imageView.image = fullImage;
  imageView.imageScaling = NSImageScaleProportionallyUpOrDown;
  imageView.imageAlignment = NSImageAlignCenter;

  NSViewController *contentVC = [[NSViewController alloc] init];
  contentVC.view = imageView;

  NSPopover *popover = [[NSPopover alloc] init];
  popover.contentViewController = contentVC;
  popover.contentSize = NSMakeSize(displayWidth, displayHeight);
  popover.behavior = NSPopoverBehaviorTransient;
  popover.delegate = self;
  popover.animates = YES;

  _activePopover = popover;

  [popover showRelativeToRect:self.bounds ofView:self preferredEdge:NSRectEdgeMaxY];
}

#pragma mark - Opaque Value Rendering

- (void)_configureOpaqueWithNode:(DEJNode *)node
{
  id<DEJOpaqueValueProvider> provider = self.opaqueValueProvider;
  id value = node.value;

  if (provider == nil || value == nil || ![provider canProvideDisplayForValue:value]) {
    _readOnlyLabel.hidden = NO;
    _readOnlyLabel.stringValue = @"Unsupported value";
    _readOnlyLabel.textColor = [NSColor tertiaryLabelColor];
    return;
  }

  NSImage *thumbnail = [provider thumbnailForValue:value];
  if (thumbnail != nil) {
    [self _configureOpaqueThumbnail:thumbnail
                              label:[provider displayLabelForValue:value]
                              value:value
                           provider:provider];
    return;
  }

  NSString *sfSymbolName = [provider sfSymbolNameForValue:value];
  if (sfSymbolName != nil) {
    NSImage *symbolImage = [NSImage imageWithSystemSymbolName:sfSymbolName
                                     accessibilityDescription:[provider displayLabelForValue:value]];
    if (symbolImage != nil) {
      [self _configureOpaqueSFSymbol:symbolImage label:[provider displayLabelForValue:value]];
      return;
    }
  }

  _readOnlyLabel.hidden = NO;
  _readOnlyLabel.stringValue = [provider displayLabelForValue:value];
  _readOnlyLabel.textColor = [NSColor secondaryLabelColor];
}

- (void)_configureOpaqueThumbnail:(NSImage *)thumbnail
                            label:(NSString *)label
                            value:(id)value
                         provider:(id<DEJOpaqueValueProvider>)provider
{
  static const CGFloat kThumbnailSize = 18.0;
  static const CGFloat kSpacing = 4.0;

  NSView *container = [[NSView alloc] initWithFrame:NSZeroRect];
  container.translatesAutoresizingMaskIntoConstraints = NO;

  NSImageView *imageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
  imageView.translatesAutoresizingMaskIntoConstraints = NO;
  imageView.image = thumbnail;
  imageView.imageScaling = NSImageScaleProportionallyUpOrDown;
  [container addSubview:imageView];

  NSTextField *labelField = [NSTextField labelWithString:label];
  labelField.font = [NSFont systemFontOfSize:12.0];
  labelField.textColor = [NSColor secondaryLabelColor];
  labelField.translatesAutoresizingMaskIntoConstraints = NO;
  labelField.lineBreakMode = NSLineBreakByTruncatingTail;
  [container addSubview:labelField];

  [NSLayoutConstraint activateConstraints:@[
    [imageView.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
    [imageView.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
    [imageView.widthAnchor constraintEqualToConstant:kThumbnailSize],
    [imageView.heightAnchor constraintEqualToConstant:kThumbnailSize],
    [labelField.leadingAnchor constraintEqualToAnchor:imageView.trailingAnchor constant:kSpacing],
    [labelField.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
    [labelField.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
  ]];

  _pluginEditorView = container;
  [self addSubview:container];

  [NSLayoutConstraint activateConstraints:@[
    [container.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
    [container.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
    [container.topAnchor constraintEqualToAnchor:self.topAnchor],
    [container.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
  ]];
}

- (void)_configureOpaqueSFSymbol:(NSImage *)symbolImage label:(NSString *)label
{
  static const CGFloat kIconSize = 14.0;
  static const CGFloat kSpacing = 4.0;

  NSView *container = [[NSView alloc] initWithFrame:NSZeroRect];
  container.translatesAutoresizingMaskIntoConstraints = NO;

  NSImageView *imageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
  imageView.translatesAutoresizingMaskIntoConstraints = NO;
  imageView.image = symbolImage;
  imageView.contentTintColor = [NSColor secondaryLabelColor];
  imageView.imageScaling = NSImageScaleProportionallyUpOrDown;
  [container addSubview:imageView];

  NSTextField *labelField = [NSTextField labelWithString:label];
  labelField.font = [NSFont systemFontOfSize:12.0];
  labelField.textColor = [NSColor secondaryLabelColor];
  labelField.translatesAutoresizingMaskIntoConstraints = NO;
  labelField.lineBreakMode = NSLineBreakByTruncatingTail;
  [container addSubview:labelField];

  [NSLayoutConstraint activateConstraints:@[
    [imageView.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
    [imageView.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
    [imageView.widthAnchor constraintEqualToConstant:kIconSize],
    [imageView.heightAnchor constraintEqualToConstant:kIconSize],
    [labelField.leadingAnchor constraintEqualToAnchor:imageView.trailingAnchor constant:kSpacing],
    [labelField.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
    [labelField.centerYAnchor constraintEqualToAnchor:container.centerYAnchor],
  ]];

  _pluginEditorView = container;
  [self addSubview:container];

  [NSLayoutConstraint activateConstraints:@[
    [container.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:kCellPadding],
    [container.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-kCellPadding],
    [container.topAnchor constraintEqualToAnchor:self.topAnchor],
    [container.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
  ]];
}

@end
