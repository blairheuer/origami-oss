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

#import "DTTextBuilder.h"

#import <CoreText/CoreText.h>

#import <Common/DPlatforms.h>
#import <Common/DRColor+MainColorSpace.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Utils/DDefines.h>
#import <Utils/DSetterDefines.h>
#import <Utils/core_foundation_interop.h>
#import <diamond/foundation/layer_defaults.h>
#import <diamond/unicode/text_segmentation.h>
#import <diamond/unicode/u32_utils.h>
#import <diamond/utils/math.h>

#import "DTAttributes.h"
#import "DTFontLineHeight.h"
#import "DTParseFont.h"

NSAttributedStringKey const DEStrikethroughStyleAttributeName =
    @"DEStrikethroughStyleAttribute";

struct DTFontAndLineHeight {
  DRFont* font = nil;
  CGFloat defaultLineHeight = 0.0;
  CGFloat naturalLineHeight = 0.0;
};

static BOOL sizeIsBetweenLargeAndSmall(
    CGSize testSize,
    CGSize largeSize,
    CGSize smallSize) {
  return (
      testSize.width <= largeSize.width && testSize.width >= smallSize.width &&
      testSize.height <= largeSize.height &&
      testSize.height >= smallSize.height);
}

NS_INLINE NSTextAlignment
NSTextAlignmentFromEngine(const diamond::engine::TextAlignment& alignment) {
  switch (alignment) {
    default:
    case diamond::engine::TextAlignment::LEFT:
      return NSTextAlignmentLeft;
    case diamond::engine::TextAlignment::CENTER:
      return NSTextAlignmentCenter;
    case diamond::engine::TextAlignment::RIGHT:
      return NSTextAlignmentRight;
    case diamond::engine::TextAlignment::JUSTIFY:
      return NSTextAlignmentJustified;
  }
}

NS_INLINE NSLineBreakMode
NSLineBreakModeFromEngine(const diamond::engine::TextTruncation truncMode) {
  switch (truncMode) {
    case diamond::engine::TextTruncation::None:
      return NSLineBreakByWordWrapping;
    case diamond::engine::TextTruncation::End:
      return NSLineBreakByTruncatingTail;
  }
}

const CGFloat kDTTextAutoCharacterSpacingSentinelValue = static_cast<CGFloat>(
    (diamond::engine::Float)diamond::engine::LayerDefaults::CHARACTER_SPACING);

@implementation DTTextBuilder {
  std::string _text;
  diamond::engine::TextAttributes _textAttributes;
  NSStringDrawingContext* _drawingContext;

  // The whole-layer font's variable-font descriptor (from the Font port) and
  // its resolved OpenType variation axes (axis tag FourCharCode -> value).
  // Empty/nil for a static whole-layer font.
  diamond::engine::Unstructured _fontDescriptor;
  NSDictionary<NSNumber*, NSNumber*>* _fontVariationAxes;

  BOOL _shouldHalveVerticalAdjustment;

  // This is valid iff the coreTextFrame is non-nil
  DTTextSizingResult _cachedSizing;

  NSLayoutManager* _layoutManager;

  NSAttributedString* _attributedString;
  DRFont* _font;
}

- (instancetype)init {
  self = [super init];
  if (!self) {
    return nil;
  }

  _layoutManager = [[NSLayoutManager alloc] init];

  _characterSpacing = kDTTextAutoCharacterSpacingSentinelValue;
  _platformName = DNativePlatform();
  _lineBreakMode = NSLineBreakByWordWrapping;

  _skipTextTransform = NO;

  // Layout behavior seems to have changed in iOS 10 and macOS 10.12. For a
  // large line height it used to keep the text at the bottom(?). Now it tries
  // to center the text within the line height. We apply an adjustment to keep
  // the text at the top of the line height.
#if TARGET_OS_OSX
  _shouldHalveVerticalAdjustment = YES;
#else
  // iOS 10 or later
  _shouldHalveVerticalAdjustment =
      [[UIDevice currentDevice].systemVersion intValue] >= 10;
#endif

  return self;
}

- (void)setText:(const std::string&)text {
  if (_text.compare(text) == 0) {
    return;
  }

  _text = text;

  [self invalidate];
}

- (void)applyTextSettings:(const diamond::engine::TextSettings&)textSettings {
  self.text = textSettings.text;

  [self _setFontVariationDescriptor:textSettings.fontDescriptor];
  self.fontName = diamond::toNSString(textSettings.fontName);
  self.fontSize = textSettings.fontSize;

  self.characterSpacing = textSettings.characterSpacing;
  self.lineHeight = textSettings.lineHeight;
  self.paragraphSpacing = textSettings.paragraphSpacing;
  self.alignment = NSTextAlignmentFromEngine(textSettings.alignment);
  self.lineBreakMode = NSLineBreakModeFromEngine(textSettings.truncation);

  self.underlineStyle =
      DTUnderlineStyleFromTextDecorator(textSettings.decoratorStyle);
  self.strikeThroughStyle =
      DTStrikeThroughStyleFromTextDecorator(textSettings.decoratorStyle);
  self.textTransformation =
      DTTextTransformFromDiamondType(textSettings.textTransform);

  [self setTextAttributes:textSettings.attributes];
}

- (void)setTextAttributes:
    (const diamond::engine::TextAttributes&)textAttributes {
  DSetterReturnIfSameValue(_textAttributes, textAttributes);

  _textAttributes = textAttributes;

  [self _recomputeLineHeights];

  [self invalidate];
}

- (void)_recomputeLineHeights {
  if (_textAttributes.isEmpty()) {
    // If no text attributes, then derive from the font directly.
    const DTFontAndLineHeight fontAndLineHeight =
        _fontAndLineHeightFromNameAndSize(
            _fontName,
            _layoutManager,
            _fontSize,
            _platformName,
            _fontVariationAxes);
    _defaultLineHeight = fontAndLineHeight.defaultLineHeight;
    _naturalLineHeight = fontAndLineHeight.naturalLineHeight;
    _capHeight = 0.; // Only computed with text attributes
  } else {
    // Text attributes, so use them to compute
    CGFloat maxDefaultLineHeight = 0.;
    CGFloat maxNaturalLineHeight = 0.;
    CGFloat maxCapHeight = 0.;

    // Calculate the biggest lineHeight for the given attributes.
    for (const auto& engineAttribute : _textAttributes.attributes) {
      // If the textAttributes font name/size is empty, fallback to using the
      // known font name/size if they are valid
      NSString* fontName = engineAttribute.fontName.empty()
          ? _fontName
          : diamond::toNSString(engineAttribute.fontName);
      NSDictionary<NSNumber*, NSNumber*>* variationAxes =
          engineAttribute.fontName.empty()
          ? _fontVariationAxes
          : _variationAxesFromDescriptor(engineAttribute.fontDescriptor);
      CGFloat fontSize =
          (diamond::engine::Float)diamond::engine::LayerDefaults::FONT_SIZE;
      if (engineAttribute.fontSize.has_value()) {
        fontSize = *(engineAttribute.fontSize);
      } else if (_fontSize != 0) {
        fontSize = _fontSize;
      }

      DTFontAndLineHeight fontAndLineHeight = _fontAndLineHeightFromNameAndSize(
          fontName, _layoutManager, fontSize, _platformName, variationAxes);
      if (fontAndLineHeight.defaultLineHeight > maxDefaultLineHeight) {
        maxDefaultLineHeight = fontAndLineHeight.defaultLineHeight;
      }
      if (fontAndLineHeight.naturalLineHeight > maxNaturalLineHeight) {
        maxNaturalLineHeight = fontAndLineHeight.naturalLineHeight;
      }
      maxCapHeight = MAX(maxCapHeight, fontAndLineHeight.font.capHeight);
    }

    _defaultLineHeight = maxDefaultLineHeight;
    _naturalLineHeight = maxNaturalLineHeight;
    _capHeight = maxCapHeight;
  }
}

- (void)setCharacterSpacing:(CGFloat)characterSpacing {
  DSetterReturnIfSameValue(_characterSpacing, characterSpacing);

  _characterSpacing = characterSpacing;

  [self invalidate];
}

- (void)setLineHeight:(CGFloat)lineHeight {
  DSetterReturnIfSameValue(_lineHeight, lineHeight);

  _lineHeight = lineHeight;

  [self invalidate];
}

- (void)setParagraphSpacing:(CGFloat)paragraphSpacing {
  DSetterReturnIfSameValue(_paragraphSpacing, paragraphSpacing);

  _paragraphSpacing = paragraphSpacing;

  [self invalidate];
}

- (void)setUnderlineStyle:(NSUnderlineStyle)underlineStyle {
  DSetterReturnIfSameValue(_underlineStyle, underlineStyle);

  _underlineStyle = underlineStyle;

  [self invalidate];
}

- (void)setStrikeThroughStyle:(NSUnderlineStyle)strikeThroughStyle {
  DSetterReturnIfSameValue(_strikeThroughStyle, strikeThroughStyle);

  _strikeThroughStyle = strikeThroughStyle;

  [self invalidate];
}

- (void)setTextTransformation:(DTTextTransform)textTransformation {
  DSetterReturnIfSameValue(_textTransformation, textTransformation);

  _textTransformation = textTransformation;

  [self invalidate];
}

- (void)setFontName:(NSString*)fontName {
  // NOTE: Given different copies of the font name, so need to check deeper
  // equality.
  if (_fontName == fontName || [_fontName isEqualToString:fontName]) {
    return;
  }

  _fontName = [fontName copy];

  [self _updateFont];
}

- (void)_setFontVariationDescriptor:
    (const diamond::engine::Unstructured&)descriptor {
  if (_fontDescriptor == descriptor) {
    return;
  }
  _fontDescriptor = descriptor;
  _fontVariationAxes = _variationAxesFromDescriptor(descriptor);
  // Re-resolve the whole-layer font with the new axes and rebuild the string;
  // the descriptor also feeds the synthesized attribute in -attributedString.
  [self _updateFont];
  // Two fonts differing only in variation axes can compare -isEqual:, so
  // -_updateFont may skip its line-height recompute; do it explicitly so the
  // vertical metrics track the new axes.
  [self _recomputeLineHeights];
  [self invalidate];
}

- (void)setFontSize:(CGFloat)fontSize {
  // When font size goes to 0 or negative, the system gives back different
  // default font sizes, so just clamp the value and give a really small font
  // instead.
  fontSize = MAX(0.001, fontSize);

  DSetterReturnIfSameValue(_fontSize, fontSize);

  _fontSize = fontSize;

  [self _updateFont];
}

- (void)setPlatformName:(NSString*)platformName {
  DSetterReturnIfEqualObjects(_platformName, platformName);

  _platformName = [platformName copy];

  [self _updateFont];
}

- (void)_updateFont {
  const DTFontAndLineHeight fontAndLineHeight =
      _fontAndLineHeightFromNameAndSize(
          _fontName,
          _layoutManager,
          _fontSize,
          _platformName,
          _fontVariationAxes);

  DRFont* font = fontAndLineHeight.font;

  // NOTE: Given different copies of the font object, so need to check deeper
  // equality.
  if (_font == font || [_font isEqual:font]) {
    return;
  }

  _font = [font copy];

  [self _recomputeLineHeights];

  [self invalidate];
}

- (void)setColor:(DRColor*)color {
  // NOTE: Given different copies of the color object, so need to check deeper
  // equality.
  if (_color == color || [_color isEqual:color]) {
    return;
  }

  _color = color;

  [self invalidate]; // TODO: Should this only invalidate the string but not
                     // bounds?
}

- (void)setBgColor:(DRColor*)bgColor {
  if (_bgColor == bgColor || [_bgColor isEqual:bgColor]) {
    return;
  }

  _bgColor = bgColor;

  [self invalidate];
}

- (void)setStrokeColor:(DRColor*)strokeColor {
  if (_strokeColor == strokeColor || [_strokeColor isEqual:strokeColor]) {
    return;
  }

  _strokeColor = strokeColor;

  [self invalidate];
}

- (void)setStrokeWidth:(CGFloat)strokeWidth {
  DSetterReturnIfSameValue(_strokeWidth, strokeWidth);

  _strokeWidth = strokeWidth;

  [self invalidate];
}

- (void)setAlignment:(NSTextAlignment)alignment {
  DSetterReturnIfSameValue(_alignment, alignment);

  _alignment = alignment;

  [self invalidate];
}

- (void)setLineBreakMode:(NSLineBreakMode)lineBreakMode {
  DSetterReturnIfSameValue(_lineBreakMode, lineBreakMode);

  _lineBreakMode = lineBreakMode;

  [self invalidate];
}

- (void)invalidate {
  _attributedString =
      nil; // force recreation of attributed string based on current inputs
  _cachedSizing.coreTextFrame = nil;

  [self.delegate textBuilderDidInvalidate:self];
}

NS_INLINE NSString* _transformedText(
    NSString* const s,
    const DTTextTransform t) {
  switch (t) {
    default:
    case DTTextTransformNone:
      return s;
    case DTTextTransformUppercase:
      return [s uppercaseString];
    case DTTextTransformLowercase:
      return [s lowercaseString];
    case DTTextTransformCapitalize:
      return [s capitalizedString];
  }
}

// OpenType axis tags are 4-character ASCII strings (e.g. "wght"); CoreText
// identifies each axis by that tag's FourCharCode.
NS_INLINE uint32_t _openTypeAxisTagCode(const std::string& tag) {
  uint32_t code = 0;
  for (size_t i = 0; i < 4; ++i) {
    const unsigned char c =
        i < tag.size() ? static_cast<unsigned char>(tag[i]) : ' ';
    code = (code << 8) | c;
  }
  return code;
}

// Builds the CoreText variation-axis map (axis tag FourCharCode -> value) from
// a font descriptor Map {"name": …, <axisTag>: <number>}. Returns nil when the
// descriptor isn't a Map or carries no axes (i.e. a static font).
NS_INLINE NSDictionary<NSNumber*, NSNumber*>* _variationAxesFromDescriptor(
    const diamond::engine::Unstructured& descriptor) {
  if (descriptor.type() != diamond::engine::Unstructured::Type::MAP) {
    return nil;
  }
  NSMutableDictionary<NSNumber*, NSNumber*>* axes =
      [NSMutableDictionary dictionary];
  for (const auto& entry : descriptor.asMap()) {
    if (entry.first == "name") {
      continue;
    }
    axes[@(_openTypeAxisTagCode(entry.first))] = @(entry.second.asFloat());
  }
  return axes.count > 0 ? axes : nil;
}

NS_INLINE DTFontAndLineHeight _fontAndLineHeightFromNameAndSize(
    NSString* fontName,
    NSLayoutManager* layoutManager,
    CGFloat fontSize,
    NSString* platformName,
    NSDictionary<NSNumber*, NSNumber*>* variationAxes) {
  DRFont* font = nil;
  CGFloat defaultLineHeight = 0;
  CGFloat naturalLineHeight = 0;
  if (fontName != nil && fontSize != 0 && platformName != nil) {
    font = DTParseFontWithVariations(
        fontName, fontSize, platformName, variationAxes);
  }

  if (font) {
    // A device-agnostic line height that we use whenever the line height is not
    // specified. Somewhat arbitrary, but tries to be the maximum possible for
    // any font size.
    defaultLineHeight = DTFontLineHeight(fontName, fontSize, platformName);

    // A device-specific line height that we use to know how to adjust
    // positioning of the text.
#if TARGET_OS_OSX
    naturalLineHeight = [layoutManager defaultLineHeightForFont:font];
#else
    naturalLineHeight = font.lineHeight;
#endif
  }

  return DTFontAndLineHeight{
      .font = font,
      .defaultLineHeight = defaultLineHeight,
      .naturalLineHeight = naturalLineHeight,
  };
}

NS_INLINE DRColor* _drColorFromGradientColor(
    const diamond::engine::GradientColor& color) {
  return [DRColor
      colorWithMainColorSpaceRed:diamond::toCGFloat(color.getFirstColor().x)
                           green:diamond::toCGFloat(color.getFirstColor().y)
                            blue:diamond::toCGFloat(color.getFirstColor().z)
                           alpha:diamond::toCGFloat(color.getFirstColor().w)];
}

NS_INLINE NSDictionary<NSAttributedStringKey, id>* _dictionaryAttribute(
    const diamond::engine::TextAttribute& engineAttribute,
    std::optional<diamond::engine::TextAttribute> fallbackAttribute,
    NSString* platformName,
    NSLayoutManager* layoutManager,
    NSTextAlignment alignment,
    NSLineBreakMode lineBreakMode) {
  NSMutableDictionary<NSAttributedStringKey, id>* attributes =
      [NSMutableDictionary dictionary];

  BOOL hasFallback = fallbackAttribute.has_value();

  // Check if we have a nonempty fallback attribute before using default font
  const BOOL useFallbackFont = engineAttribute.fontName.empty() &&
      hasFallback && !(fallbackAttribute->fontName.empty());
  NSString* fontName = useFallbackFont
      ? diamond::toNSString(fallbackAttribute->fontName)
      : diamond::toNSString(engineAttribute.fontName);
  // The variation axes must follow whichever font (run vs. fallback) we chose.
  NSDictionary<NSNumber*, NSNumber*>* variationAxes =
      _variationAxesFromDescriptor(
          useFallbackFont ? fallbackAttribute->fontDescriptor
                          : engineAttribute.fontDescriptor);

  CGFloat fontSize =
      (diamond::engine::Float)diamond::engine::LayerDefaults::FONT_SIZE;
  if (engineAttribute.fontSize.has_value()) {
    fontSize = *(engineAttribute.fontSize);
  } else if (hasFallback && fallbackAttribute->fontSize.has_value()) {
    fontSize = *(fallbackAttribute->fontSize);
  }

  DTFontAndLineHeight fontAndLineHeight = _fontAndLineHeightFromNameAndSize(
      fontName, layoutManager, fontSize, platformName, variationAxes);
  if (fontAndLineHeight.font) {
    attributes[NSFontAttributeName] = fontAndLineHeight.font;
    if (engineAttribute.foregroundColor.has_value()) {
      attributes[NSForegroundColorAttributeName] =
          _drColorFromGradientColor(*engineAttribute.foregroundColor);
    } else if (hasFallback) {
      if (fallbackAttribute->foregroundColor.has_value()) {
        attributes[NSForegroundColorAttributeName] =
            _drColorFromGradientColor(*fallbackAttribute->foregroundColor);
      }
    }

    if (engineAttribute.backgroundColor.has_value()) {
      attributes[NSBackgroundColorAttributeName] =
          _drColorFromGradientColor(*engineAttribute.backgroundColor);
    } else if (hasFallback) {
      if (fallbackAttribute->backgroundColor.has_value()) {
        attributes[NSBackgroundColorAttributeName] =
            _drColorFromGradientColor(*fallbackAttribute->backgroundColor);
      }
    }

    CGFloat characterSpacing = kDTTextAutoCharacterSpacingSentinelValue;
    if (engineAttribute.characterSpacing.has_value()) {
      characterSpacing = *(engineAttribute.characterSpacing);
    } else if (hasFallback && fallbackAttribute->characterSpacing.has_value()) {
      characterSpacing = *(fallbackAttribute->characterSpacing);
    }
    if (characterSpacing != kDTTextAutoCharacterSpacingSentinelValue) {
      attributes[NSKernAttributeName] = @(characterSpacing);
    }

    NSMutableParagraphStyle* paragraphStyle =
        [[NSMutableParagraphStyle alloc] init];
    paragraphStyle.lineBreakMode = lineBreakMode;
    paragraphStyle.alignment = alignment;

    paragraphStyle.paragraphSpacing = (diamond::engine::Float)
        diamond::engine::LayerDefaults::PARAGRAPH_SPACING;
    if (engineAttribute.paragraphSpacing.has_value()) {
      paragraphStyle.paragraphSpacing = *(engineAttribute.paragraphSpacing);
    } else if (hasFallback && fallbackAttribute->paragraphSpacing.has_value()) {
      paragraphStyle.paragraphSpacing = *(fallbackAttribute->paragraphSpacing);
    }

    CGFloat lineHeight = fontAndLineHeight.defaultLineHeight;
    if (engineAttribute.lineHeight.has_value()) {
      lineHeight = *(engineAttribute.lineHeight);
    } else if (hasFallback && fallbackAttribute->lineHeight.has_value()) {
      lineHeight = *(fallbackAttribute->lineHeight);
    }

    paragraphStyle.minimumLineHeight = lineHeight;
    paragraphStyle.maximumLineHeight = lineHeight;
    attributes[NSParagraphStyleAttributeName] = [paragraphStyle copy];

    if (engineAttribute.decoratorStyle.has_value()) {
      attributes[DEStrikethroughStyleAttributeName] =
          @(DTStrikeThroughStyleFromTextDecorator(
              *(engineAttribute.decoratorStyle)));
      attributes[NSUnderlineStyleAttributeName] = @(
          DTUnderlineStyleFromTextDecorator(*(engineAttribute.decoratorStyle)));
    } else if (hasFallback && fallbackAttribute->decoratorStyle.has_value()) {
      attributes[DEStrikethroughStyleAttributeName] =
          @(DTStrikeThroughStyleFromTextDecorator(
              *(fallbackAttribute->decoratorStyle)));
      attributes[NSUnderlineStyleAttributeName] =
          @(DTUnderlineStyleFromTextDecorator(
              *(fallbackAttribute->decoratorStyle)));
    }

    // The sign of the value for NSStrokeWidthAttributeName is interpreted as a
    // mode; it indicates whether the attributed string is to be filled,
    // stroked, or both. Specifically, a zero value displays a fill only, while
    // a positive value displays a stroke only. A negative value allows
    if (engineAttribute.strokeColor.has_value()) {
      if (engineAttribute.strokeWidth.has_value()) {
        attributes[NSStrokeWidthAttributeName] =
            @(0 - *(engineAttribute.strokeWidth));
        attributes[NSStrokeColorAttributeName] =
            _drColorFromGradientColor(*engineAttribute.strokeColor);
      }
    } else if (hasFallback) {
      if (fallbackAttribute->strokeColor.has_value()) {
        if (fallbackAttribute->strokeWidth.has_value()) {
          attributes[NSStrokeWidthAttributeName] =
              @(0 - *(fallbackAttribute->strokeWidth));
          attributes[NSStrokeColorAttributeName] =
              _drColorFromGradientColor(*fallbackAttribute->strokeColor);
        }
      }
    }
  }
  return attributes;
}

static BOOL _validateRangeOnString(const NSRange& range, NSString* string) {
  NSUInteger strlen = string.length;
  return NSMaxRange(range) <= strlen;
}

static NSRange _clipRangeOnString(const NSRange& range, NSString* string) {
  NSUInteger strlen = string.length;
  NSRange newRange = NSMakeRange(range.location, range.length);
  if (range.location > strlen) {
    if (strlen == 0) {
      newRange.location = 0;
    } else {
      newRange.location = strlen - 1;
    }
  }
  NSUInteger maxRange = NSMaxRange(newRange);
  if (maxRange > strlen) {
    NSUInteger difference = maxRange - strlen;
    newRange.length = newRange.length - difference;
  }
  return newRange;
}

/// NSString sometimes considers emojis to be multiple characters, but in the
/// engine, we properly separate these graphemes into characters. So we have to
/// find which characters will be treated as multiple by NSString so we can
/// adjust our ranges for them.
static std::vector<diamond::Range> characterAdjustmentsToNSString(
    NSString* const nsString) {
  std::vector<diamond::Range> adjustments;

  std::u32string cppString =
      diamond::unicode::toU32String(diamond::fromNSString(nsString));
  size_t characterIdx = 0;
  diamond::unicode::segmentation::enumerate_graphemes(
      cppString, [&characterIdx, &adjustments](const std::u32string& grapheme) {
        NSString* const character =
            diamond::toNSString(diamond::unicode::fromU32String(grapheme));
        if (const size_t characterLength =
                static_cast<size_t>(character.length);
            characterLength > 1) {
          adjustments.emplace_back(characterIdx, characterLength - 1);
        }
        ++characterIdx;
      });

  return adjustments;
}

NS_INLINE NSAttributedString* _attributedStringFromEngineAttributes(
    NSString* s,
    const diamond::engine::TextAttributes& engineAttributes,
    const diamond::engine::TextAttribute& existingAttribute,
    BOOL shouldApplyTextTransform,
    NSString* platformName,
    NSLayoutManager* layoutManager,
    NSTextAlignment alignment,
    NSLineBreakMode lineBreakMode) {
  diamond::engine::TextAttributes workingAttributes = engineAttributes;
  NSMutableAttributedString* str =
      [[NSMutableAttributedString alloc] initWithString:s attributes:nil];

  std::optional<diamond::engine::TextAttribute> fallbackAttribute =
      std::optional<diamond::engine::TextAttribute>{
          std::move(existingAttribute)};

  for (const auto& engineAttrib : workingAttributes.attributes) {
    NSRange range =
        NSMakeRange(engineAttrib.range.location, engineAttrib.range.length);
    if (engineAttrib.textTransform.has_value() && shouldApplyTextTransform) {
      auto engineTransform = *(engineAttrib.textTransform);
      if (engineTransform != diamond::engine::TextTransformType::None) {
        DTTextTransform textTransform =
            DTTextTransformFromDiamondType(engineTransform);
        NSString* transformedText =
            _transformedText([s substringWithRange:range], textTransform);
        [str replaceCharactersInRange:range withString:transformedText];
      }
    }

    NSDictionary<NSAttributedStringKey, id>* attrib = _dictionaryAttribute(
        engineAttrib,
        fallbackAttribute,
        platformName,
        layoutManager,
        alignment,
        lineBreakMode);

    if (attrib) {
      // We're having some crashes because the attributes we're trying to add
      // are out of range, so here we make sure to clip it, so they are correct.
      // However we log the info, so we can track better why the inconsistencies
      // are happening in the first place.
      if (!_validateRangeOnString(range, s)) {
        DECReportMustFix(
            @"Wrong attributes range %@ for string: %@",
            NSStringFromRange(range),
            s);
        range = _clipRangeOnString(range, s);
      }
      [str addAttributes:attrib range:range];
    }
  }
  return str;
}

NS_INLINE std::optional<diamond::engine::GradientColor> _optionalGCColor(
    DRColor* color) {
  if (nil != color) {
#if !TARGET_OS_IPHONE
    DRColor* genericRGBColor = [DRColor convertToRGBGeneric:color];
#else
    DRColor* genericRGBColor = color;
#endif
    CGFloat r, g, b, a;
    [genericRGBColor getRed:&r green:&g blue:&b alpha:&a];
    return diamond::engine::GradientColor({r, g, b, a});
  }
  return std::nullopt;
}

- (NSAttributedString*)attributedString {
  if (!_attributedString) {
    NSString* str = diamond::toNSString(_text);

    // If there are no attributes, we create a new one from the current
    // properties to render an old text layer.
    if (_textAttributes.isEmpty()) {
      if (!(_fontName != nil && _fontSize != 0 && _platformName != nil)) {
        return nil;
      }

      diamond::engine::TextAttribute t{
          .fontName = diamond::fromNSString(_fontName),
          .fontSize = _fontSize,
          .strokeWidth = _strokeWidth,
          .characterSpacing = _characterSpacing,
          .lineHeight = _lineHeight ?: _defaultLineHeight,
          .paragraphSpacing = _paragraphSpacing,
          .decoratorStyle = DTDecoratorStyleFromUnderlineAndStrike(
              _underlineStyle, _strikeThroughStyle),
          .textTransform =
              DiamondTextTransformTypeFromDTTextTransform(_textTransformation),
          .foregroundColor = _optionalGCColor(_color),
          .backgroundColor = _optionalGCColor(_bgColor),
          .strokeColor = _optionalGCColor(_strokeColor),
          .fontDescriptor = _fontDescriptor,
      };

      NSDictionary* attributes = _dictionaryAttribute(
          t,
          std::nullopt,
          _platformName,
          _layoutManager,
          _alignment,
          _lineBreakMode);

      NSString* finalString = str;
      if (!_skipTextTransform) {
        finalString = _transformedText(str, _textTransformation);
      }
      _attributedString =
          [[NSAttributedString alloc] initWithString:finalString
                                          attributes:attributes];
    } else {
      // We have attributes that we must process for override!

      // Create a struct from existing known properties as fallback for
      // null/default values when creating the attributed string dictionary.
      diamond::engine::TextAttribute existingAttributes{
          .fontName = diamond::fromNSString(_fontName),
          .fontSize = _fontSize,
          .strokeWidth = _strokeWidth,
          .characterSpacing = _characterSpacing,
          .lineHeight = _lineHeight ?: _defaultLineHeight,
          .paragraphSpacing = _paragraphSpacing,
          .decoratorStyle = DTDecoratorStyleFromUnderlineAndStrike(
              _underlineStyle, _strikeThroughStyle),
          .textTransform =
              DiamondTextTransformTypeFromDTTextTransform(_textTransformation),
          .foregroundColor = _optionalGCColor(_color),
          .backgroundColor = _optionalGCColor(_bgColor),
          .strokeColor = _optionalGCColor(_strokeColor),
          .fontDescriptor = _fontDescriptor,
      };

      diamond::engine::TextAttributes attrs = _textAttributes;

      // NSStrings may have multiple characters for some emojis, but our engine
      // properly separates these into individual graphemes, so we have to
      // adjust our ranges to account for these extra characters before applying
      // them on the NSAttributedString.
      const auto characterAdjustments = characterAdjustmentsToNSString(str);
      if (!characterAdjustments.empty()) {
        attrs.adjustRangesForNSString(characterAdjustments);
      }

      // Values from the engine often takes longer to be propagated having
      // attributes with different size, with this we're more fault tolerant. Be
      // sure to adjust to NSString length before adding/using any attributes in
      // terms of the NSString length.
      attrs.forceNewLength(str.length);

      diamond::engine::TextAttribute auxiliaryAttribute{
          .range = diamond::Range(0, str.length),
          .lineHeight = _lineHeight ?: _defaultLineHeight,
          .paragraphSpacing = _paragraphSpacing,
          .textTransform =
              DiamondTextTransformTypeFromDTTextTransform(_textTransformation),
      };
      attrs.pushAttribute(auxiliaryAttribute);

      _attributedString = _attributedStringFromEngineAttributes(
          str,
          attrs,
          existingAttributes,
          !_skipTextTransform,
          _platformName,
          _layoutManager,
          _alignment,
          _lineBreakMode);
    }
  }
  return _attributedString;
}

+ (DTTextSizingResult)layoutAttributedString:(NSAttributedString*)string
                                    withSize:(CGSize)size
                                  lineHeight:(CGFloat)lineHeight
                           defaultLineHeight:(CGFloat)defaultLineHeight
                           naturalLineHeight:(CGFloat)naturalLineHeight
                                   capHeight:(CGFloat)capHeight
               shouldHalveVerticalAdjustment:(BOOL)shouldHalveVerticalAdjustment
                          cachedSizingResult:
                              (DTTextSizingResult)cachedSizingResult {
  // Treat 0 or CGFLOAT_MAX as automatic or unlimited sizing.
  // We convert to a large but non-max value so we can still do math without
  // overflowing.
  if (diamond::math::FloatIsZero(size.width) ||
      diamond::math::FloatsEqual(size.width, CGFLOAT_MAX)) {
    size.width = CGFloat(1e7);
  }
  if (diamond::math::FloatIsZero(size.height) ||
      diamond::math::FloatsEqual(size.height, CGFLOAT_MAX)) {
    size.height = CGFloat(1e7);
  }

  CGRect sizingRect = {CGPointZero, size};
  // Allow height to exceed bounds so we will draw at least a line and then have
  // it be clipped
  CGFloat minHeight = std::max(lineHeight, naturalLineHeight);
  sizingRect.size.height = std::max(size.height, minHeight);

  // Expand the rect to slightly bigger than the actual bounds to avoid small
  // variations in text resulting in this thinking the text won't fit and
  // showing nothing
  CGFloat amountToExpand = 1;
  sizingRect = CGRectInset(sizingRect, -amountToExpand, -amountToExpand);

  /*
   The way we handle line height is a little odd. Core Text lays out characters
   in the middle of the line height bounds (as of iOS 10 / OS 10.12). We move
   the characters so they always render text at the top of the given line height
   bounds.

   For example, if you set line height to a very small number then Core Text
   lays it out to cut off a bit of the top and a bit of the bottom. We render it
   to show the top and cut off more of the bottom. For a very large line height
   our text layer will grow from the bottom, keeping the first line of text in
   the same location.

   We need to make sure to move the text down using an adjustment and also
   making the rect larger to try not to clip at the bottom because of this
   movement.
   */

  CGFloat effectiveLineHeight = lineHeight ?: defaultLineHeight;
  CGFloat lineHeightAdjustment = naturalLineHeight - effectiveLineHeight;
  CGFloat lineOffsetAdjustment = lineHeightAdjustment;
  if (shouldHalveVerticalAdjustment) {
    lineOffsetAdjustment = ceil(lineHeightAdjustment / 2);
  }

  // Adjust the height to avoid clipping the bottom of the text.
  if (lineHeightAdjustment > 0) {
    sizingRect.size.height += lineHeightAdjustment;
  }

  // We can re-use the old calculated size if the requested size is in between
  // the previous available size and the previous calculated size. requested
  // size >= previous calculated size. This means the previously calculated
  // frame will fit. requested size <= previous available size. This means there
  // isn't more text that will fit because it already had the chance to be in a
  // larger area and didn't need it.

  // Make sure that any adjustments to size or rect are done before this check.
  // Otherwise, we won't recognize that the calculation has already been cached.
  BOOL lastComputedSizeCompatible = cachedSizingResult.coreTextFrame &&
      sizeIsBetweenLargeAndSmall(size,
                                 cachedSizingResult.inputRectUsedForSizing.size,
                                 cachedSizingResult.boundingRect.size);

  if (!lastComputedSizeCompatible) {
    // Render text in a Framesetter
    CFAttributedStringRef attributedString =
        (__bridge_retained CFAttributedStringRef)string;
    if (!attributedString) {
      // If attributedString was nil then the frameSetter and frame will also be
      // nil. Easier to just deal with an empty string than to deal with the
      // nils.
      attributedString =
          (__bridge_retained CFAttributedStringRef)[NSAttributedString new];
    }
    CTFramesetterRef framesetter =
        CTFramesetterCreateWithAttributedString(attributedString);
    CGPathRef availableSizePath = CGPathCreateWithRect(sizingRect, nil);
    CTFrameRef frame = CTFramesetterCreateFrame(
        framesetter, CFRangeMake(0, 0), availableSizePath, NULL);

    NSArray<id>* lines = (__bridge NSArray<id>*)CTFrameGetLines(frame);

    CGFloat calculatedWidth = 0;
    CGFloat calculatedHeight = 0;
    CGFloat insetFromTopToCapHeight = 0;
    CGFloat insetFromTopToBaseline = 0;
    if (lines.count > 0) {
      CGPoint* origins = (CGPoint*)malloc(sizeof(CGPoint) * [lines count]);
      CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), origins);

      CGFloat ascent;
      CGFloat descent;
      for (int i = 0; i < lines.count; i++) {
        CGFloat width = CTLineGetTypographicBounds(
            (CTLineRef)lines[i], &ascent, &descent, NULL);
        calculatedWidth = MAX(width, calculatedWidth);

        if (i == 0) {
          CGFloat lineOrigin = sizingRect.size.height - origins[i].y;
          CGFloat lineCapHeight = ascent - descent;

          // The cap height from NSFont is more accurate than the result
          // from the typographic bounds. We try each font used on this
          // line and use the largest one as the cap height. If for some
          // reason that fails we use the typographic bounds line height.
          CFArrayRef runs = CTLineGetGlyphRuns((CTLineRef)lines[i]);
          CGFloat maxFontCapHeight = 0;
          for (id run in (__bridge NSArray<id>*)runs) {
            auto attributes =
                (NSDictionary<NSString*, id>*)CTRunGetAttributes((CTRunRef)run);
            DRFont* font = [attributes objectForKey:NSFontAttributeName];
            if (font) {
              maxFontCapHeight = MAX([font capHeight], maxFontCapHeight);
            }
          }

          CGFloat effectiveCapHeight =
              maxFontCapHeight > 0 ? maxFontCapHeight : lineCapHeight;
          insetFromTopToCapHeight = lineOrigin - effectiveCapHeight;
        }

        if (i == lines.count - 1) {
          // If we are on the last line we can determine the total height
          CGFloat lineOrigin = sizingRect.size.height - origins[i].y;
          insetFromTopToBaseline = lineOrigin;
          calculatedHeight = lineOrigin + descent;
        }
      }

      free(origins);
      origins = nullptr;
    } else {
      // If it was an empty string the height will be set to be one lineHeight
      // tall.
      calculatedHeight = minHeight;
      // We will get the cap height from the font and set the offsets as if the
      // text were centered vertically
      CGFloat extraSpace = calculatedHeight - capHeight;
      insetFromTopToCapHeight = extraSpace / 2;
      insetFromTopToBaseline = insetFromTopToCapHeight + capHeight;
    }
    diamond::cf::release(framesetter);
    diamond::cf::release(availableSizePath);
    diamond::cf::release(attributedString);

    if (lineHeightAdjustment > 0) {
      calculatedHeight += lineHeightAdjustment;
    }

    // If there is an empty string it will still be as tall as one line
    calculatedHeight = MAX(calculatedHeight, minHeight);

    calculatedWidth = MIN(size.width, ceil(calculatedWidth));
    calculatedHeight = MIN(size.height, calculatedHeight);

    cachedSizingResult.boundingRect =
        CGRectMake(0, lineOffsetAdjustment, calculatedWidth, calculatedHeight);
    cachedSizingResult.inputRectUsedForSizing = sizingRect;
    cachedSizingResult.insetFromTopToCapHeight = insetFromTopToCapHeight;
    cachedSizingResult.insetFromTopToBaseline = insetFromTopToBaseline;

    cachedSizingResult.coreTextFrame =
        CFBridgingRelease(frame); // Now it is in ObjC world and managed by ARC
  }

  return cachedSizingResult;
}

- (DTTextSizingResult)layoutWithSize:(CGSize)size {
  _cachedSizing =
      [DTTextBuilder layoutAttributedString:self.attributedString
                                   withSize:size
                                 lineHeight:_lineHeight
                          defaultLineHeight:_defaultLineHeight
                          naturalLineHeight:_naturalLineHeight
                                  capHeight:_capHeight
              shouldHalveVerticalAdjustment:_shouldHalveVerticalAdjustment
                         cachedSizingResult:_cachedSizing];
  return _cachedSizing;
}

- (CGRect)boundingRectWithSize:(CGSize)size {
  DTTextSizingResult sizing = [self layoutWithSize:size];
  return sizing.boundingRect;
}

- (DTTextMeasurement)measureFromCapHeightToBaselineWithSize:(CGSize)size {
  // The input and output from this function are in capHeightBaseline sizes, but
  // our layout function deals with sizes assuming a full line height. We do the
  // conversion here.
  if (!(size.height == 0 && size.height == CGFLOAT_MAX)) {
    // The size isn't infinite so we need to do our conversion
    if (_cachedSizing.coreTextFrame) {
      // We can use the cap height & baseline info from our last layout
      CGFloat baselineAmount = _cachedSizing.boundingRect.size.height -
          _cachedSizing.insetFromTopToBaseline;
      size.height += (_cachedSizing.insetFromTopToCapHeight + baselineAmount);
    } else {
      // Use our estimate from the cap height and line height
      CGFloat lineHeight = _lineHeight ?: _defaultLineHeight;
      CGFloat spaceAboveAndBelow = lineHeight - _capHeight;
      size.height += spaceAboveAndBelow;
    }
  }

  DTTextSizingResult sizingResult = [self layoutWithSize:size];

  // Now we take out the size above the cap height and below the baseline
  CGFloat offset = sizingResult.boundingRect.origin.y;
  CGFloat capHeightPosition = sizingResult.insetFromTopToCapHeight + offset;

  // sizingResult has baseline as a position relative to the top.
  // We want to return it as an amount offset from the bottom.
  CGFloat baselineAmount = sizingResult.boundingRect.size.height -
      (sizingResult.insetFromTopToBaseline + offset);

  return {
      .width = sizingResult.boundingRect.size.width,
      .height = sizingResult.insetFromTopToBaseline -
          sizingResult.insetFromTopToCapHeight,
      .paddingNeededAboveCapHeight = capHeightPosition,
      .paddingNeededBelowBaseline = baselineAmount};
}

@end
