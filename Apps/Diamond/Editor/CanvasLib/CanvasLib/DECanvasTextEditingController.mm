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

#import "DECanvasTextEditingController.h"

#import <Common/DPlatforms.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/DECanvasProperty.h>
#import <EditorUtils/DECanvasValues.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Renderer/DRRenderer.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <diamond/text/DTFontLineHeight.h>
#import <diamond/text/DTParseFont.h>
#import <diamond/text/DTTextBuilder.h>

#import "DECanvasEditingLayerInfo.h"
#import "DECanvasLayerModel.h"
#import "DECanvasResponder.h"

using DEValueReader = DEValue * (^)(DECanvasProperty *p);

typedef NS_ENUM(NSUInteger, DECanvasTextVerticalAlignment) {
  DECanvasTextVerticalAlignmentTop,
  DECanvasTextVerticalAlignmentMiddle,
  DECanvasTextVerticalAlignmentBottom,
};

@interface DECanvasTextEditingController () <NSTextViewDelegate>
@end

@implementation DECanvasTextEditingController {
  NSView *_outputView;
  DRRenderer *_renderer;
  DECanvasEditingLayerInfo *_editingInfo;
  NSTextView *_textView;
  NSLayoutManager *_layoutManager;
  DECanvasStateModel *_canvasState;
  __weak id<DECanvasValues> _canvasValues;
  NSValue *_pointValue;

  // These properties are calculated when -_invalidateTextStyleAndAttributes is called
  NSDictionary<NSAttributedStringKey, id> *_attributes;
  NSParagraphStyle *_paragraphStyle;
  NSColor *_textColor;
  CGFloat _lineHeight;
  CGFloat _paragraphSpacing;
  CGFloat _naturalLineHeight;
  CGFloat _defaultLineHeight;
  CGFloat _capHeight;
  NSTextAlignment _alignment;
  DECanvasTextVerticalAlignment _verticalAlignment;
  NSRange _previousRange;
  DTTextBuilder *_builder;
  DETextAttributesModel *_textAttributes;
  NSString *_previousText;
  diamond::engine::DimensionVec2 _dimension;
  CGFloat _preLineHeight;
  DEValue *_currentTextValue;
}

- (instancetype)initWithLayerModel:(DECanvasLayerModel *)model
                       editingInfo:(DECanvasEditingLayerInfo *)editingInfo
                       canvasState:(DECanvasStateModel *)state
                      canvasValues:(id<DECanvasValues>)canvasValues
                          renderer:(DRRenderer *)renderer
                             point:(NSValue *)pointValue
{
  NSParameterAssert(model);
  NSParameterAssert(editingInfo);
  NSParameterAssert(renderer);

  self = [super init];
  if (!self) {
    return nil;
  }

  _editingTextModel = [model copy];
  _editingInfo = [editingInfo copy];
  _renderer = renderer;
  _outputView = renderer.outputView;
  _canvasState = state;
  _canvasValues = canvasValues;
  _pointValue = pointValue;

  return self;
}

#pragma mark - Helpers

static NSParagraphStyle *paragraphStyle(CGFloat paragraphSpacing, CGFloat lineHeight, NSTextAlignment alignment)
{
  NSMutableParagraphStyle *paragraph = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
  paragraph.lineBreakMode = NSLineBreakByWordWrapping;
  paragraph.alignment = alignment;
  paragraph.paragraphSpacing = paragraphSpacing;
  paragraph.minimumLineHeight = lineHeight;
  paragraph.maximumLineHeight = lineHeight;
  paragraph.allowsDefaultTighteningForTruncation = YES;
  return paragraph;
}

- (DEValue *)read:(DECanvasProperty *)p
{
  return [_canvasValues valueForCanvasProperty:p] ?: p.layerPort.defaultValue;
}

// Attempts to invalidate text style and attributes if needed, otherwise will just return NO if there's no need for that
// unless forceInvalidate is set to YES.
- (BOOL)_invalidateTextStyleAndAttributes:(BOOL)forceInvalidate textValue:(DEValue *)textValue
{
  BOOL styleWasInvalidated = NO;

  // Read all the text properties.
  NSMutableDictionary<NSNumber *, DEValue *> *tmpAttributesMap = [NSMutableDictionary new];
  for (DECanvasProperty *canvasProperty in _editingTextModel.textProperties) {
    tmpAttributesMap[@(canvasProperty.layerPort.tag)] = [self read:canvasProperty];
  }
  tmpAttributesMap[@(DELayerPortTag::Text)] = [self read:_editingTextModel.textProperty];

  DETextAttributesModel *tmpTextAttribs = [DETextAttributesModel modelWithTextAttributesValuesByPort:tmpAttributesMap];

  // Merge in any changes if we use text attributes.
  if (DECanvasProperty *textAttributesProperty = _editingTextModel.textAttributesProperty) {
    diamond::engine::TextAttributes textAttributes = tmpTextAttribs.engineTextAttributes;

    {
      // Text Attributes
      DETextAttributesModel *textAttribsFromPort = [self read:textAttributesProperty].textAttributesValue;
      textAttributes.mergeAttributes(textAttribsFromPort.engineTextAttributes);
    }

    {
      // Style Overrides
      DETextAttributesModel *textAttribsOverridesFromPort =
        [self read:_editingTextModel.textAttributesOverridesProperty].textAttributesValue;
      textAttributes.mergeAttributes(textAttribsOverridesFromPort.engineTextAttributes);
    }

    tmpTextAttribs = [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];
  }

  // If the text attributes have changed, then style was invalidated.
  if (_textAttributes == nil || ![tmpTextAttribs isEqualToTextAttributesModel:_textAttributes]) {
    _textAttributes = tmpTextAttribs;
    styleWasInvalidated = YES;
  }

  CGFloat preLineHeight = [self read:_editingTextModel.lineHeightProperty].floatValue;
  CGFloat paragraphSpacing = [self read:_editingTextModel.paragraphSpacingProperty].floatValue;

  NSTextAlignment alignment = _alignmentFromCanvasProperty([self read:_editingTextModel.textAlignmentProperty]);
  DECanvasTextVerticalAlignment verticalAlignment =
    _verticalAlignmentFromCanvasProperty([self read:_editingTextModel.textVerticalAlignmentProperty]);
  diamond::engine::DimensionVec2 dimension = [self read:_editingTextModel.sizeProperty].dimensionVec2Value;

  // If any of this properties changes, we should also proceed with the invalidation of style.
  if ((preLineHeight != _preLineHeight) || (paragraphSpacing != _paragraphSpacing) || !(dimension == _dimension) ||
      (alignment != _alignment) || (verticalAlignment != _verticalAlignment)) {
    _preLineHeight = preLineHeight;
    _paragraphSpacing = paragraphSpacing;
    _dimension = dimension;
    _alignment = alignment;
    _verticalAlignment = verticalAlignment;
    styleWasInvalidated = YES;
  }

  // If we've made it this far and the state should not be invalidated, then it's safe to say that we do not need to change it
  if (!styleWasInvalidated && !forceInvalidate) {
    return styleWasInvalidated;
  }

  NSString *fontName = [self read:_editingTextModel.fontNameProperty].stringValue;
  CGFloat fontSize = [self read:_editingTextModel.fontSizeProperty].floatValue;
  _textColor = [self read:_editingTextModel.foregroundColorProperty].colorValue;
  CGFloat characterSpacing = [self read:_editingTextModel.characterSpacingProperty].floatValue;
  NSFont *editingFont =
    DTParseFont(fontName ?: @"", round(fontSize), DNativePlatform()) ?: [NSFont fbeCanvasOverlayFont];
  _capHeight = [editingFont capHeight];

  _naturalLineHeight = [_layoutManager defaultLineHeightForFont:editingFont];
  _defaultLineHeight = DTFontLineHeight(fontName, editingFont.pointSize, DNativePlatform());
  _lineHeight = _preLineHeight ?: _defaultLineHeight;

  NSMutableDictionary *attributes = [NSMutableDictionary dictionary];

  // Char spacing
  if (characterSpacing != kDTTextAutoCharacterSpacingSentinelValue) {
    attributes[NSKernAttributeName] = @(characterSpacing);
  }

  // Paragraph
  attributes[NSParagraphStyleAttributeName] = paragraphStyle(_paragraphSpacing, _lineHeight, alignment);

  // Other styles
  attributes[NSForegroundColorAttributeName] = _textColor;
  attributes[NSFontAttributeName] = editingFont;
  _attributes = attributes;
  return styleWasInvalidated || forceInvalidate;
}

- (void)_invalidateTypingAttributes
{
  _textView.typingAttributes = _attributes;
  _textView.defaultParagraphStyle = _paragraphStyle;
  _textView.insertionPointColor = _textColor;
}

NS_INLINE NSTextAlignment _alignmentFromCanvasProperty(DEValue *val)
{
  switch (static_cast<diamond::engine::TextAlignment>(val.integerValue)) {
    case diamond::engine::TextAlignment::LEFT:
      return NSTextAlignmentLeft;
    case diamond::engine::TextAlignment::RIGHT:
      return NSTextAlignmentRight;
    case diamond::engine::TextAlignment::CENTER:
      return NSTextAlignmentCenter;
    case diamond::engine::TextAlignment::JUSTIFY:
      return NSTextAlignmentJustified;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::TextAlignment,
                                                  static_cast<diamond::engine::TextAlignment>(val.integerValue));
  }
}

NS_INLINE DECanvasTextVerticalAlignment _verticalAlignmentFromCanvasProperty(DEValue *val)
{
  switch (static_cast<diamond::engine::VerticalAlignment>(val.integerValue)) {
    case diamond::engine::VerticalAlignment::TOP:
      return DECanvasTextVerticalAlignmentTop;
    case diamond::engine::VerticalAlignment::MIDDLE:
      return DECanvasTextVerticalAlignmentMiddle;
    case diamond::engine::VerticalAlignment::BOTTOM:
      return DECanvasTextVerticalAlignmentBottom;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::VerticalAlignment,
                                                  static_cast<diamond::engine::VerticalAlignment>(val.integerValue));
  }
}

- (void)_updateTextWithString:(NSString *)string
{
  // Guard against nil strings
  string = string ?: @"";

  // Keep track of the selection so our cursor doesn't jump around
  NSArray *selection = _textView.selectedRanges;
  NSAttributedString *attributedString = nil;
  _builder = [DTTextBuilder new];
  _builder.skipTextTransform = YES;
  _builder.lineHeight = _lineHeight;
  _builder.paragraphSpacing = _paragraphSpacing;
  _builder.text = std::string([string UTF8String], [string lengthOfBytesUsingEncoding:NSUTF8StringEncoding]);
  if (_textAttributes) {
    _builder.textAttributes = _textAttributes.engineTextAttributes;
  }
  attributedString = _builder.attributedString;
  if (!attributedString) {
    attributedString = [[NSAttributedString alloc] initWithString:string attributes:_attributes];
  }

  [_textView.textStorage setAttributedString:attributedString];
  [_textView setSelectedRanges:selection];
}

- (void)_updateTextViewAndContainerFrames:(CGRect)containerRect
{
  DTTextSizingResult sizing = [DTTextBuilder layoutAttributedString:_textView.attributedString
                                                           withSize:containerRect.size
                                                         lineHeight:_lineHeight
                                                  defaultLineHeight:_defaultLineHeight
                                                  naturalLineHeight:_naturalLineHeight
                                                          capHeight:_capHeight
                                      shouldHalveVerticalAdjustment:NO
                                                 cachedSizingResult:{}];

  CGFloat verticalMultiplier = 0;
  if (_verticalAlignment == DECanvasTextVerticalAlignmentMiddle) {
    verticalMultiplier = .5f;
  } else if (_verticalAlignment == DECanvasTextVerticalAlignmentBottom) {
    verticalMultiplier = 1.f;
  }
  CGFloat offsetY = (containerRect.size.height - sizing.boundingRect.size.height) * verticalMultiplier;
  offsetY += sizing.boundingRect.origin.y;

  CGFloat xOffset = 0;
  if (_alignment == NSTextAlignmentCenter) {
    xOffset = sizing.inputRectUsedForSizing.origin.x;
  } else if (_alignment == NSTextAlignmentRight) {
    xOffset = sizing.inputRectUsedForSizing.origin.x * 2;
  }

  CGRect textViewFrame = CGRectMake(containerRect.origin.x + xOffset,
                                    containerRect.origin.y + offsetY,
                                    sizing.inputRectUsedForSizing.size.width,
                                    sizing.inputRectUsedForSizing.size.height);

  [_textView setFrame:textViewFrame];
  _textView.alignment = _alignment;
}

#pragma mark - Editing Methods

- (BOOL)textEditingShouldEndWithFocusChange:(DEEditorFocus *)focus
{
  return focus.target == DEEditorFocusTargetNone ||
    (focus.target == DEEditorFocusTargetPatch &&
     ![focus.selectedPatches containsObject:@(_editingTextModel.identifier)]);
}

- (void)beginEditing
{
  _textView = [[NSTextView alloc] initWithFrame:_editingInfo.boundingRect];
  _textView.drawsBackground = NO;
  _textView.textContainer.lineFragmentPadding = 0;
  _layoutManager = _textView.layoutManager ?: [NSLayoutManager new];

  _renderer.editingTextLayerIdentifier = _editingTextModel.identifier;

  // Load the text value
  _currentTextValue = [self read:_editingTextModel.textProperty];

  // Invalidate styles and attributes
  [self _invalidateTextStyleAndAttributes:NO textValue:_currentTextValue];

  // Configure our text view
  _textView.delegate = self;
  [_outputView addSubview:_textView];

  // Set our initial text
  NSString *text = _currentTextValue.stringValue ?: @"";
  _previousText = [text copy];
  [self _invalidateTypingAttributes];
  [self _updateTextWithString:text];
  [self _updateTextViewAndContainerFrames:_editingInfo.boundingRect];

  // By default select the whole text.
  NSRange selectionRange = NSMakeRange(0, text.length);

  // Unless you have a pointValue. Then try to find the word that matches the clicking point.
  if (_pointValue) {
    NSPoint point = [_pointValue pointValue];
    NSPoint convertedPoint = [_textView convertPoint:point fromView:_outputView];
    NSUInteger characterIndex = [_textView characterIndexForInsertionAtPoint:convertedPoint];
    // Clip the characterIndex to prevent going out of bounds by selecting the last character.
    if (characterIndex >= _textView.textStorage.length && _textView.textStorage.length > 0) {
      characterIndex = _textView.textStorage.length - 1;
    }
    selectionRange = [_textView.textStorage doubleClickAtIndex:characterIndex];
  }

  [_outputView.window makeFirstResponder:_textView];
  [_textView setSelectedRange:selectionRange];
}

- (void)updateWithEditingLayerInfo:(DECanvasEditingLayerInfo *)editingInfo
{
  _editingInfo = editingInfo;

  DEValue *textValue = [self read:_editingTextModel.textProperty];

  // Proceed with the invalidation if one of the text attributes has changed
  // or this layer doesn't support text attributes, in that case, go to the older behavior.
  const BOOL invalidateAttributes = [self _invalidateTextStyleAndAttributes:NO textValue:textValue];
  if (invalidateAttributes) {
    [self _invalidateTypingAttributes];
  }

  if (invalidateAttributes || ![_currentTextValue isEqual:textValue]) {
    // Update with the current text as this method should only be called in cases
    // where the text should revert back to whatever the engine has.
    _currentTextValue = textValue;
    NSString *text = _currentTextValue.stringValue ?: @"";
    _previousRange = _textView.selectedRange;
    [self _updateTextWithString:text];
    [self _updateTextViewAndContainerFrames:_editingInfo.boundingRect];
  }
}

- (void)portsDidBeginUpdateOnInspector:(NSArray<DEPortModel *> *)ports
{
  DEPortModel *port = [ports de_firstObjectPassingTest:^BOOL(DEPortModel *p, NSUInteger idx, BOOL *stop) {
    return (p.tag == DELayerPortTag::Text || p.tag == DELayerPortTag::Position || p.tag == DELayerPortTag::Size ||
            p.tag == DELayerPortTag::Opacity || p.tag == DELayerPortTag::Scale || p.tag == DELayerPortTag::Rotation);
  }];

  // For any of this ports end the text edition.

  if (port) {
    [_delegate endTextEditingController:self];
  }
}

- (void)portsDidEndUpdateOnInspector:(NSArray<DEPortModel *> *)ports
{
}

- (void)endEditing
{
  _renderer.editingTextLayerIdentifier = DEIdentifierInvalid;
  [_textView removeFromSuperview];
  _textView = nil;
}

#pragma mark - Outputs

- (NSString *)text
{
  return _textView.string;
}

- (NSRange)selectedRange
{
  return _textView.selectedRange;
}

// Based on the previous string and the new one, calculates the difference and sets if the new range from the starting range.
- (void)_updateTextAttributesLengthOnRange:(NSRange)startingRange
                                 oldString:(NSString *)oldString
                                 newString:(NSString *)newString
{
  NSString *aString = oldString;
  NSString *bString = newString;

  // Determine if text has been added or removed at certan position.
  DETextAttributeAction action = DETextAttributeUpdateActionAdd;
  if (aString.length > bString.length) {
    action = DETextAttributeUpdateActionRemove;
    bString = aString;
    aString = newString;
  }

  // If the range is the maximum, clip it ot the current's maximum, not the global maximum.
  NSRange range = startingRange;
  if (NSEqualRanges(range, DEMaxRange)) {
    NSUInteger loc = bString.length > 0 ? bString.length - 1 : 0;
    range = NSMakeRange(loc, 0);
  }

  NSUInteger length = bString.length - aString.length;
  NSUInteger location;
  if (action != DETextAttributeUpdateActionRemove) {
    location = range.location - length;
  } else {
    location = range.location;
  }

  _textAttributes = [_textAttributes attributesByUpdatingRange:NSMakeRange(location, length) withAction:action];
}

#pragma mark - NSTextViewDelegate

- (void)textDidChange:(NSNotification *)obj
{
  _previousRange = _textView.selectedRange;

  NSString *text = _textView.textStorage.string ?: @"";

  [self _updateTextAttributesLengthOnRange:_previousRange oldString:_previousText newString:text];

  [self _updateTextWithString:text];

  [self _updateTextViewAndContainerFrames:[self boundingRect]];

  _previousText = [text copy];

  [[NSApplication sharedApplication] sendAction:@selector(changedText:) to:nil from:self];
}

- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(cancelOperation:)) {
    [[NSApplication sharedApplication] sendAction:@selector(endTextEditing:) to:nil from:self];
    return YES;
  } else {
    NSEvent *e = [NSApp currentEvent];
    if (enterPressed(e)) {
      // Check for CMD+Enter to end editing. This usually sends a noop: selector
      if (e.commandIsDown) {
        [[NSApplication sharedApplication] sendAction:@selector(endTextEditing:) to:nil from:self];
        return YES;
      } else if (e.shiftIsDown) {
        // on SHIFT+ENTER we want to insert a line break instead of a new line (paragraph)
        [textView insertLineBreak:self];
        return YES;
      }
    }
  }
  return NO;
}

- (void)textViewDidChangeSelection:(NSNotification *)notification
{
  // Filter the extra notifications that come from the text updated or our own methods updating the selection.
  if (!NSEqualRanges(_previousRange, _textView.selectedRange)) {
    _previousRange = _textView.selectedRange;
    [[NSApplication sharedApplication] sendAction:@selector(updatedTextSelection:) to:nil from:self];
  }
}

static BOOL enterPressed(NSEvent *e)
{
  NSString *chars = e.charactersIgnoringModifiers;

  // Check the characters and not the keycodes so this will work with other keyboard layouts
  unichar pressedChar = [chars characterAtIndex:0];
  return (pressedChar == 13 || pressedChar == 3);
}

- (CGRect)boundingRect
{
  // We assume that _editingInfo is up to date for everything except Auto sizing. If the
  // size is set to a constant or it is set to Grow (which fills the parent and does not change
  // as the text is edited) then we can just use the size from _editingInfo.
  CGRect boundingRect = _editingInfo.boundingRect;

  const BOOL widthIsAuto = _dimension.x.isAuto();
  const BOOL heightIsAuto = _dimension.y.isAuto();

  if (widthIsAuto || heightIsAuto) {
    CGSize availableSize = {
      .width = widthIsAuto ? CGFLOAT_MAX : boundingRect.size.width,
      .height = heightIsAuto ? CGFLOAT_MAX : boundingRect.size.height,
    };

    CGSize measuredSize = [_builder layoutWithSize:availableSize].boundingRect.size;
    if (widthIsAuto) {
      boundingRect.size.width = measuredSize.width;
    }
    if (heightIsAuto) {
      boundingRect.size.height = measuredSize.height;
    }
  }

  return boundingRect;
}

@end
