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

#import <DEPortViewLayout+Utils.h>

#import "DEPortViewLayout.h"

#import <DebugCore/DebugCore.h>
#import <EditorLib/DEStyle.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

const CGFloat kPortHeight = 2 * deGrid;

@implementation DEPortViewLayout {
  CGSize _nameSize;
  std::optional<CGRect> _portDotFrame;
  std::optional<CGRect> _valueViewFrame;
  std::optional<CGRect> _nameFrame;
  std::optional<CGRect> _frame;
  CGPoint _origin;
}

+ (NSDictionary<NSAttributedStringKey, id> *)textAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attributes = @ {
      NSFontAttributeName : [NSFont fbeNativePatchPortFont],
      // We don't set the color here, as this is more about layout + measuring and really only needs the font.
      // We need to control the color based on things like enabled state so we add attributes outside of this helper.
    };
  });
  return attributes;
}

- (instancetype)initWithPortModel:(DEPortModel *)portModel
                          isInput:(BOOL)isInput
                         location:(DEPortValueLocation)location
                       extraWidth:(CGFloat)extraWidth
              overrideHiddenValue:(BOOL)overrideHiddenValue
{
  self = [super init];
  if (self) {
    _portModel = portModel;
    _isInput = isInput;
    _location = location;
    _overrideHiddenValue = overrideHiddenValue;
    _extraWidth = extraWidth;

    if (NSString *portName = portModel.name) {
      if (DEPreferences.showPatchAndPortIdentifiers) {
        portName = [portName stringByAppendingFormat:@" %@", debug::stringIdentifier(portModel.identifier)];
      }
      _attributedName = [[NSAttributedString alloc] initWithString:portName attributes:self.class.textAttributes];
      // Round attributed name size up to full points to make sure we align everything.
      const CGSize attributedNameSize = [_attributedName size];
      _nameSize = (CGSize) {
        .width = ceil(attributedNameSize.width),
        .height = ceil(attributedNameSize.height),
      };
    }
  }

  return self;
}

- (instancetype)withExtraWidth:(CGFloat)extraWidth
{
  if (diamond::math::FloatsEqual(extraWidth, self.extraWidth)) {
    return self;
  }
  return [[DEPortViewLayout alloc] initWithPortModel:self.portModel
                                             isInput:self.isInput
                                            location:self.location
                                          extraWidth:extraWidth
                                 overrideHiddenValue:self.overrideHiddenValue];
}

- (CGFloat)portLabelValueSpacer
{
  return _portModel.name.length ? [DEStyle spacingBetweenPortLabelAndValue] : 0;
}

- (CGRect)portDotFrame
{
  if (!_portDotFrame.has_value()) {
    if (_isInput) {
      _portDotFrame = CGRectMake(0, 0, kPortHeight, kPortHeight);
    } else {
      const CGRect nameFrame = [self nameFrame];
      const CGFloat nameLayerOffset = CGRectGetWidth(nameFrame) + nameFrame.origin.x;
      _portDotFrame = CGRectMake(nameLayerOffset, 0, kPortHeight, kPortHeight);
    }
  }
  return _portDotFrame.value();
}

- (CGRect)valueViewFrame
{
  if (!_valueViewFrame.has_value()) {
    CGFloat xOffset = 0;
    if (_isInput) {
      const CGRect nameFrame = [self nameFrame];
      xOffset = CGRectGetWidth(nameFrame) + nameFrame.origin.x + [self portLabelValueSpacer];
    }
    const CGSize defaultSize = self.defaultValueViewSize;
    _valueViewFrame = CGRectMake(
      xOffset, floor((kPortHeight - defaultSize.height) / 2), defaultSize.width + _extraWidth, defaultSize.height);
  }
  return _valueViewFrame.value();
}

- (CGRect)nameFrame
{
  if (!_nameFrame.has_value()) {
    CGFloat xOffset;
    if (_isInput) {
      CGRect portDotFrame = [self portDotFrame];
      xOffset = CGRectGetWidth(portDotFrame);
    } else {
      CGRect valueViewFrame = [self valueViewFrame];
      xOffset = CGRectGetWidth(valueViewFrame) + [self portLabelValueSpacer];
    }
    _nameFrame = CGRectMake(xOffset, floor((kPortHeight - _nameSize.height) / 2), _nameSize.width, _nameSize.height);
  }
  return _nameFrame.value();
}

- (CGRect)frame
{
  if (!_frame.has_value()) {
    CGFloat width =
      MAX(CGRectGetMaxX(self.portDotFrame), MAX(CGRectGetMaxX(self.valueViewFrame), CGRectGetMaxX(self.nameFrame)));
    _frame = CGRectMake(_origin.x, _origin.y, width, kPortHeight);
  }
  return _frame.value();
}

- (std::optional<CGSize>)customSize
{
  // If we have an extra width and value view frame computed, then return its size.
  if (_extraWidth > 0. && _valueViewFrame.has_value()) {
    return _valueViewFrame->size;
  } else {
    return std::nullopt;
  }
}

- (void)setOrigin:(CGPoint)origin
{
  if (CGPointEqualToPoint(_origin, origin)) {
    return;
  }

  _origin = origin;

  _frame = std::nullopt;
}

@end

NS_ASSUME_NONNULL_END
