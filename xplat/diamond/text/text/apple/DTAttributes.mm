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

#import "DTAttributes.h"

NSUnderlineStyle DTUnderlineStyleFromTextDecorator(
    diamond::engine::TextDecoratorStyle s) {
  using diamond::engine::TextDecoratorStyle;
  switch (s) {
    case TextDecoratorStyle::UnderlineSingle:
      return NSUnderlineStyleSingle;
    case TextDecoratorStyle::UnderlineDouble:
      return NSUnderlineStyleDouble;
    default:
      return NSUnderlineStyleNone;
  }
}

NSUnderlineStyle DTStrikeThroughStyleFromTextDecorator(
    diamond::engine::TextDecoratorStyle s) {
  using diamond::engine::TextDecoratorStyle;
  switch (s) {
    case TextDecoratorStyle::StrikeThroughSingle:
      return NSUnderlineStyleSingle;
    case TextDecoratorStyle::StrikeThroughDouble:
      return NSUnderlineStyleDouble;
    default:
      return NSUnderlineStyleNone;
  }
}

DTTextTransform DTTextTransformFromDiamondType(
    diamond::engine::TextTransformType s) {
  using diamond::engine::TextTransformType;
  switch (s) {
    case TextTransformType::None:
      return DTTextTransformNone;
    case TextTransformType::Uppercase:
      return DTTextTransformUppercase;
    case TextTransformType::Lowercase:
      return DTTextTransformLowercase;
    case TextTransformType::Capitalize:
      return DTTextTransformCapitalize;
  }
}

diamond::engine::TextTransformType DiamondTextTransformTypeFromDTTextTransform(
    DTTextTransform s) {
  using diamond::engine::TextTransformType;
  switch (s) {
    case DTTextTransformNone:
      return TextTransformType::None;
    case DTTextTransformUppercase:
      return TextTransformType::Uppercase;
    case DTTextTransformLowercase:
      return TextTransformType::Lowercase;
    case DTTextTransformCapitalize:
      return TextTransformType::Capitalize;
  }
}

D_EXTERN diamond::engine::TextDecoratorStyle
DTDecoratorStyleFromUnderlineAndStrike(NSUnderlineStyle u, NSUnderlineStyle s) {
  using diamond::engine::TextDecoratorStyle;

  switch (u) {
    case NSUnderlineStyleSingle:
      return TextDecoratorStyle::UnderlineSingle;
    case NSUnderlineStyleDouble:
      return TextDecoratorStyle::UnderlineDouble;
    default:
      break;
  }

  switch (s) {
    case NSUnderlineStyleSingle:
      return TextDecoratorStyle::StrikeThroughSingle;
    case NSUnderlineStyleDouble:
      return TextDecoratorStyle::StrikeThroughDouble;
    default:
      break;
  }

  return TextDecoratorStyle::None;
}
