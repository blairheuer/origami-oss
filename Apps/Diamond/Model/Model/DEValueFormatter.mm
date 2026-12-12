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

#import "DEValueFormatter.h"

#import <CoreGraphics/CoreGraphics.h>

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/value.h>
#import <muparser/muParser.h>

#import "DETypeInfo+Factories.h"
#import "DETypeInfo+Mutations.h"
#import "DEValue.h"

#define DISABLE_PERCENT_FORMAT 1

NSString *const DEValueFormatterErrorDomain = @"DEValueFormatterErrorDomain";
static const NSUInteger kDEMaxStringLength =
  30000; // Arbitrary length. But this is already a very big length that is unreadable in the text fields.

@interface DEValueFormatter ()
@property (nonatomic, readonly, assign) std::shared_ptr<mu::Parser> muParser;
@end

@implementation DEValueFormatter {
  std::shared_ptr<mu::Parser> _muParser;
}

+ (NSNumberFormatter *)_percentFormatter
{
  static NSNumberFormatter *f;
  if (!f) {
    f = [NSNumberFormatter new];
    f.numberStyle = NSNumberFormatterPercentStyle;
    f.roundingMode = NSNumberFormatterRoundHalfDown;
    f.roundingIncrement = @0.1;
    f.lenient = YES;
  }
  return f;
}

+ (NSNumberFormatter *)_durationFormatterWithUnits
{
  static NSNumberFormatter *f;
  if (!f) {
    f = [NSNumberFormatter new];
    f.numberStyle = NSNumberFormatterDecimalStyle;
    f.usesSignificantDigits = YES;
    f.roundingIncrement = @0.001;

#if TARGET_OS_OSX
    f.format = @"##0.##s";
#endif
  }
  return f;
}

+ (NSNumberFormatter *)_durationFormatter
{
  static NSNumberFormatter *f;
  if (!f) {
    f = [NSNumberFormatter new];
    f.numberStyle = NSNumberFormatterDecimalStyle;
    f.usesSignificantDigits = YES;
    f.roundingIncrement = @0.001;
#if TARGET_OS_OSX
    f.format = @"##0.##";
#endif
  }
  return f;
}

+ (NSNumberFormatter *)_angleFormatter
{
  static NSNumberFormatter *f;
  if (!f) {
    f = [NSNumberFormatter new];
    f.numberStyle = NSNumberFormatterDecimalStyle;
    f.usesSignificantDigits = YES;
    f.roundingIncrement = @0.1;
#if TARGET_OS_OSX
    f.format = @"##0.0##\u00B0"; // degree symbol
#endif
  }
  return f;
}

+ (NSNumberFormatter *)_integerFormatter
{
  static NSNumberFormatter *f;
  if (!f) {
    f = [NSNumberFormatter new];
    f.numberStyle = NSNumberFormatterNoStyle;
    f.roundingIncrement = @1;
  }
  return f;
}

+ (NSArray<NSString *> *)labelTextsForTypeInfo:(DETypeInfo *)typeInfo
{
  static NSArray<NSString *> *positionLabels;
  static NSArray<NSString *> *sizeLabels;
  static NSArray<NSString *> *colorLabels;
  static NSArray<NSString *> *edgeLabels;
  static NSArray<NSString *> *cornerLabels;
  static NSArray<NSString *> *mapCenter;
  static NSArray<NSString *> *mapSize;

  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    positionLabels = @[ @"X", @"Y", @"Z", @"W" ];
    sizeLabels = @[ @"W", @"H", @"D", @"T" ];
    colorLabels = @[ @"R", @"G", @"B", @"A" ];
    edgeLabels = @[ @"T", @"R", @"B", @"L" ];
    cornerLabels = @[ @"TL", @"TR", @"BL", @"BR" ];
    mapCenter = @[ @"lat", @"lon" ];
    mapSize = @[ @"\u0394lat", @"\u0394lon" ];
  });

  DEValueType type = typeInfo.type;
  DEValueSubtypeFloat subtype = typeInfo.subtype.floatSubtype;

  if (type == DEValueType::DIMENSION || type == DEValueType::DIMENSION_VEC2 || subtype == DEValueSubtypeFloat::Size) {
    return sizeLabels;
  } else if (type == DEValueType::VEC2 && subtype == DEValueSubtypeFloat::MapCenter) {
    return mapCenter;
  } else if (type == DEValueType::VEC2 && subtype == DEValueSubtypeFloat::MapSpan) {
    return mapSize;
  } else if (type == DEValueType::COLOR) {
    return colorLabels;
  } else if (subtype == DEValueSubtypeFloat::Edges) {
    return edgeLabels;
  } else if (subtype == DEValueSubtypeFloat::CornerRadius) {
    return cornerLabels;
  } else {
    return positionLabels;
  }
}

+ (NSUInteger)labelLengthForTypeInfo:(DETypeInfo *)typeInfo
{
  // Note: This assumes all the labels are the same length.
  NSString *candidateLabel = [self labelTextsForTypeInfo:typeInfo].firstObject;
  return candidateLabel.length;
}

+ (NSString *)stringFromNumber:(DEFloat)number
{
  return [self stringFromNumber:number typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]];
}

+ (NSString *)stringFromNumber:(DEFloat)number typeInfo:(DETypeInfo *)typeInfo
{
  if (typeInfo.autoSentinelValue != nil && [typeInfo.autoSentinelValue floatValue] == number) {
    return NSLocalizedString(
      @"Auto", "Indicates that value for this port will be computed automatically based on some internal logic.");
  } else {
    // Do this in the engine so that we format numbers identically.
    diamond::engine::Value value = diamond::engine::Value(number);
    std::string result = diamond::engine::to_string(value);
    return [NSString stringWithUTF8String:result.c_str()];
  }
}

- (DEFloat)numberFromString:(NSString *)string typeInfo:(DETypeInfo *)typeInfo error:(NSError **)error
{
  static NSNumberFormatter *numberFormatter;

  // Empty string or "auto" should resolve to the auto value, if one exists.
  if (typeInfo.autoSentinelValue != nil &&
      (string.length == 0 || [string caseInsensitiveCompare:@"auto"] == NSOrderedSame)) {
    return [typeInfo.autoSentinelValue floatValue];
  }

  if (!numberFormatter) {
    numberFormatter = [NSNumberFormatter new];
  }
  NSNumber *_Nullable number = [numberFormatter numberFromString:string];
  if (!number) {
    if (error) {
      *error = [NSError errorWithDomain:DEValueFormatterErrorDomain
                                   code:1
                               userInfo:@{
                                 NSLocalizedDescriptionKey :
                                   [NSString stringWithFormat:@"Couldn't parse the string '%@' as a number", string]
                               }];
    }
  }
  return [number doubleValue];
}

+ (NSString *)stringFromInteger:(DEInteger)integer
{
  return [NSString stringWithFormat:@"%lld", integer];
}

- (DEInteger)integerFromString:(NSString *)string
{
  return [[self.class._integerFormatter numberFromString:string] longLongValue];
}

+ (NSString *)stringFromPercent:(DEFloat)number
{
  return [self._percentFormatter stringFromNumber:@(number)];
}

- (DEFloat)percentFromString:(NSString *)string
{
  return [[self.class._percentFormatter numberFromString:string] doubleValue];
}

+ (NSString *)stringFromDuration:(DEFloat)seconds includeUnits:(BOOL)includeUnits
{
  if (includeUnits) {
    return [self._durationFormatterWithUnits stringFromNumber:@(seconds)];
  }
  return [self._durationFormatter stringFromNumber:@(seconds)];
}

- (DEFloat)durationFromString:(NSString *)string
{
  string = [self _stringByRemovingValidSuffixes:string validSuffixes:@[ @"s" ]];
  return [[self.class._durationFormatter numberFromString:string] doubleValue];
}

+ (NSString *)stringFromAngle:(DEFloat)angle
{
  return [self._angleFormatter stringFromNumber:@(angle)];
}

- (DEFloat)angleFromString:(NSString *)string
{
  return [[self.class._angleFormatter numberFromString:string] doubleValue];
}

+ (NSString *)dimensionAsString:(const diamond::engine::Dimension &)dimension
{
  NSString *type = [NSString stringWithUTF8String:diamond::engine::EnumNameDimensionType(dimension.type)];
  NSString *value = [self stringFromValue:[DEValue valueWithFloat:dimension.value]
                                 typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                             includeUnits:NO];
  return [NSString stringWithFormat:@"Dimension: Type:%@ Value:%@", type, value];
}

+ (NSString *)spacingAsString:(const diamond::engine::Spacing &)spacing
{
  NSString *type = [NSString stringWithUTF8String:diamond::engine::EnumNameSpacingType(spacing.type)];
  NSString *value = [self stringFromValue:[DEValue valueWithFloat:spacing.value]
                                 typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                             includeUnits:NO];
  return [NSString stringWithFormat:@"Spacing: Type:%@ Value:%@", type, value];
}

+ (NSString *)rawDataAsString:(const diamond::engine::RawData &)data
{
  const auto str = data.toString();
  if (str.empty() && data.getLength() > 0) {
    // If string is empty but we have data, means that this cannot be converted to string. So for now we return this undefined message.
    return @"raw data...";
  } else {
    return diamond::toNSString(str);
  }
}

+ (NSString *)stringFromValue:(DEValue *)value typeInfo:(DETypeInfo *)typeInfo
{
  return [self stringFromValue:value typeInfo:typeInfo includeUnits:YES];
}

+ (NSString *)stringFromValue:(DEValue *)value typeInfo:(DETypeInfo *)typeInfo includeUnits:(BOOL)includeUnits
{
  switch (typeInfo.type) {
    case DEValueType::INTEGER:
      return [self stringFromInteger:value.integerValue];
    case DEValueType::FLOAT: {
      D_NON_EXHAUSTIVE_SWITCH_BEGIN
      switch (typeInfo.subtype.floatSubtype) {
#if !DISABLE_PERCENT_FORMAT
        case DEValueSubtypeFloat::Percent:
          return [self stringFromPercent:value.floatValue];
#endif
        case DEValueSubtypeFloat::Duration:
          return [self stringFromDuration:value.floatValue includeUnits:includeUnits];
        case DEValueSubtypeFloat::Angle:
        case DEValueSubtypeFloat::Rotation:
          return [self stringFromAngle:value.floatValue];
        default:
          return [self stringFromNumber:value.floatValue typeInfo:typeInfo];
      }
      D_NON_EXHAUSTIVE_SWITCH_END
    }
    case DEValueType::VEC2: {
      DEFloatVec2 v = value.floatVec2Value;
      NSArray *labels = [DEValueFormatter labelTextsForTypeInfo:typeInfo];
      return [NSString stringWithFormat:@"%@:%@ %@:%@",
                                        labels[0],
                                        [self stringFromNumber:v.x],
                                        labels[1],
                                        [self stringFromNumber:v.y]];
    }
    case DEValueType::VEC3: {
      DEFloatVec3 v = value.floatVec3Value;

      NSArray *labels = [DEValueFormatter labelTextsForTypeInfo:typeInfo];

      BOOL usesAutoForZero = typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Size ||
        (typeInfo.autoSentinelValue != nil && typeInfo.autoSentinelValue.floatValue == 0.0);

      DETypeInfo *typeInfoWithFloatType = [typeInfo byChangingType:DEValueType::FLOAT];

      if (v.z == 0.0 && !usesAutoForZero) { // If z is exactly 0.0 and not auto, then don't display.
        return [NSString stringWithFormat:@"%@:%@ %@:%@",
                                          labels[0],
                                          [self stringFromNumber:v.x typeInfo:typeInfoWithFloatType],
                                          labels[1],
                                          [self stringFromNumber:v.y typeInfo:typeInfoWithFloatType]];
      }
      return [NSString stringWithFormat:@"%@:%@ %@:%@ %@:%@",
                                        labels[0],
                                        [self stringFromNumber:v.x typeInfo:typeInfoWithFloatType],
                                        labels[1],
                                        [self stringFromNumber:v.y typeInfo:typeInfoWithFloatType],
                                        labels[2],
                                        [self stringFromNumber:v.z typeInfo:typeInfoWithFloatType]];
    }
    case DEValueType::VEC4: {
      DEFloatVec4 v = value.floatVec4Value;

      NSArray *labels = [DEValueFormatter labelTextsForTypeInfo:typeInfo];

      BOOL usesAutoForZero = typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Size ||
        (typeInfo.autoSentinelValue != nil && typeInfo.autoSentinelValue.floatValue == 0.0);

      DETypeInfo *typeInfoWithFloatType = [typeInfo byChangingType:DEValueType::FLOAT];

      if (v.w == 0.0 && !usesAutoForZero) { // If w is exactly 0.0 and not auto, then don't display.
        if (v.z == 0.0 && !usesAutoForZero) { // If z is exactly 0.0 and not auto, then don't display.
          return [NSString stringWithFormat:@"%@:%@ %@:%@",
                                            labels[0],
                                            [self stringFromNumber:v.x typeInfo:typeInfoWithFloatType],
                                            labels[1],
                                            [self stringFromNumber:v.y typeInfo:typeInfoWithFloatType]];
        }
        return [NSString stringWithFormat:@"%@:%@ %@:%@ %@:%@",
                                          labels[0],
                                          [self stringFromNumber:v.x typeInfo:typeInfoWithFloatType],
                                          labels[1],
                                          [self stringFromNumber:v.y typeInfo:typeInfoWithFloatType],
                                          labels[2],
                                          [self stringFromNumber:v.z typeInfo:typeInfoWithFloatType]];
      }
      return [NSString stringWithFormat:@"%@:%@ %@:%@ %@:%@ %@:%@",
                                        labels[0],
                                        [self stringFromNumber:v.x typeInfo:typeInfoWithFloatType],
                                        labels[1],
                                        [self stringFromNumber:v.y typeInfo:typeInfoWithFloatType],
                                        labels[2],
                                        [self stringFromNumber:v.z typeInfo:typeInfoWithFloatType],
                                        labels[3],
                                        [self stringFromNumber:v.w typeInfo:typeInfoWithFloatType]];
    }
    case DEValueType::BOOLEAN:
      return value.boolValue ? @"1" : @"0";
    case DEValueType::IMAGE:
      return [NSString stringWithFormat:@"image(%llu)", value.opaqueValue];
    case DEValueType::VIDEO:
      return [NSString stringWithFormat:@"video(%llu)", value.opaqueValue];
    case DEValueType::SOUND:
      return [NSString stringWithFormat:@"sound(%llu)", value.opaqueValue];
    case DEValueType::DATAFILE:
      return [NSString stringWithFormat:@"data file(%llu)", value.opaqueValue];
    case DEValueType::SCRIPT:
      return [NSString stringWithFormat:@"script(%llu)", value.opaqueValue];
    case DEValueType::KEYFRAMES:
      return [NSString stringWithFormat:@"keyframes (%llu)", value.opaqueValue];
    case DEValueType::PHOTO_LIBRARY_ASSET:
      return [NSString stringWithFormat:@"photo library asset (%llu)", value.opaqueValue];
    case DEValueType::SPARK_EFFECT:
      return [NSString stringWithFormat:@"spark effect asset (%llu)", value.opaqueValue];
    case DEValueType::LOTTIE_ANIMATION:
      return [NSString stringWithFormat:@"lottie animation asset (%llu)", value.opaqueValue];
    case DEValueType::LAYER_EFFECTS:
      return [NSString stringWithFormat:@"layer effect stack (%llu)", value.opaqueValue];
    case DEValueType::PATH:
      return @"path...";
    case DEValueType::PATCH_INDEX_PATH:
      return @"patch index path...";
    case DEValueType::STRING: {
      NSString *stringValue = value.stringValue;
      if (stringValue == nil) {
        return @""; // Make sure we do not return nil
      }
      if (stringValue.length > kDEMaxStringLength) {
        return [stringValue substringToIndex:kDEMaxStringLength];
      }
      return stringValue;
    }
    case DEValueType::UNSTRUCTURED:
      return @"unstructured...";
    case DEValueType::DIMENSION: {
      const diamond::engine::Dimension dimension = value.dimensionValue;
      return [self dimensionAsString:dimension];
    }
    case DEValueType::DIMENSION_VEC2: {
      const diamond::engine::DimensionVec2 dimensionVec2 = value.dimensionVec2Value;
      return [NSString stringWithFormat:@"DimensionVec2: X:%@ Y:%@",
                                        [self dimensionAsString:dimensionVec2.x],
                                        [self dimensionAsString:dimensionVec2.y]];
    }
    case DEValueType::SPACING: {
      const diamond::engine::Spacing spacing = value.spacingValue;
      return [self spacingAsString:spacing];
    }
    case DEValueType::SPACING_VEC2: {
      const diamond::engine::SpacingVec2 spacingVec2 = value.spacingVec2Value;
      return [NSString stringWithFormat:@"SpacingVec2: X:%@ Y:%@",
                                        [self spacingAsString:spacingVec2.x],
                                        [self spacingAsString:spacingVec2.y]];
    }
    case DEValueType::TEXT_ATTRIBUTES:
      return @"text attributes...";
    case DEValueType::RAW_DATA: {
      diamond::engine::RawData data = value.rawDataValue;
      return [self rawDataAsString:std::move(data)];
    }
    case DEValueType::MODEL_3D: {
      return [NSString stringWithFormat:@"3D model(%llu)", value.opaqueValue];
    }
    case DEValueType::COLOR: {
      const diamond::engine::GradientColor gradientColor = value.gradientColorValue;
      if (gradientColor.gradientStops.empty()) {
        return @"Color (empty)";
      }

      NSString *type = [NSString stringWithUTF8String:diamond::engine::EnumNameGradientColorType(gradientColor.type)];
      NSMutableArray<NSString *> *stopStrings = [NSMutableArray array];
      for (const auto &stop : gradientColor.gradientStops) {
        NSString *stopString = [NSString stringWithFormat:@"(position:%.2f R:%.2f G:%.2f B:%.2f A:%.2f)",
                                                          stop.position,
                                                          stop.color.x,
                                                          stop.color.y,
                                                          stop.color.z,
                                                          stop.color.w];
        [stopStrings addObject:stopString];
      }
      return
        [NSString stringWithFormat:@"Color: Type:%@ Stops:[%@]", type, [stopStrings componentsJoinedByString:@", "]];
    }
    default:
      @"??";
  }
  return @"??";
}

- (DEValue *)valueFromString:(NSString *)string typeInfo:(DETypeInfo *)typeInfo
{
  switch (typeInfo.type) {
    case DEValueType::BOOLEAN:
      return [DEValue valueWithBool:[string boolValue]];
    case DEValueType::INTEGER: {
      NSCharacterSet *expressionChars = [NSCharacterSet characterSetWithCharactersInString:@"+*/^%()"];
      BOOL isExpression = [string rangeOfCharacterFromSet:expressionChars].location != NSNotFound;
      if (isExpression) {
        string = [self _preProcessNumericString:string];
      }
      return [DEValue valueWithInteger:[string longLongValue]];
    }
    case DEValueType::STRING:
      return [DEValue valueWithString:string];
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::LAYER_EFFECTS:
      // Can't make an opaque object from a string
      return nil;
    case DEValueType::FLOAT: {
      string = [self _preProcessNumericString:string];

      D_NON_EXHAUSTIVE_SWITCH_BEGIN
      switch (typeInfo.subtype.floatSubtype) {
#if !DISABLE_PERCENT_FORMAT
        case DEValueSubtypeFloat::Percent:
          return [DEValue valueWithFloat:[self percentFromString:string]];
#endif
        case DEValueSubtypeFloat::Duration:
          return [DEValue valueWithFloat:[self durationFromString:string]];
        case DEValueSubtypeFloat::Angle:
          return [DEValue valueWithFloat:[self angleFromString:string]];
        default: {
          NSError *error;
          DEFloat floatValue = [self numberFromString:string typeInfo:typeInfo error:&error];
          if (error) {
            return nil;
          }
          return [DEValue valueWithFloat:floatValue];
        }
      }
      D_NON_EXHAUSTIVE_SWITCH_END
    }
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4: {
      NSError *error;
      NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"([-0-9\\.]+)"
                                                                          options:0
                                                                            error:&error];
      // For some reason, can't pass values[] in, so have to wrap in a struct
      __block struct {
        DEFloat values[4];
      } dt;
      __block int valueCount = 0;
      __block NSError *parsingError;
      [re enumerateMatchesInString:string
                           options:0
                             range:NSMakeRange(0, string.length)
                        usingBlock:^(NSTextCheckingResult *result, NSMatchingFlags flags, BOOL *stop) {
                          if (valueCount == 4) {
                            *stop = YES;
                            return;
                          }
                          NSString *substr = [string substringWithRange:result.range];

                          DEFloat number = [self numberFromString:substr typeInfo:typeInfo error:&parsingError];
                          if (parsingError) {
                            *stop = YES;
                          } else {
                            dt.values[valueCount++] = number;
                          }
                        }];
      if (parsingError) {
        return nil;
      }

      if (valueCount == 1) {
        return [DEValue valueWithFloat:dt.values[0]];
      }
      if (valueCount == 2) {
        return [DEValue valueWithFloatVec2:{dt.values[0], dt.values[1]}];
      }
      if (valueCount == 3) {
        return [DEValue valueWithFloatVec3:{dt.values[0], dt.values[1], dt.values[2]}];
      }
      if (valueCount == 4) {
        return [DEValue valueWithFloatVec4:{dt.values[0], dt.values[1], dt.values[2], dt.values[3]}];
      }

      return nil;
    }

    case DEValueType::PATH:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::UNSTRUCTURED:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::RAW_DATA: // TODO: @catdematos
    case DEValueType::COLOR:
      return nil;
    default:
      return nil;
  }
}

inline mu::value_type _mod(mu::value_type v1, mu::value_type v2)
{
  return fmod(v1, v2);
}

- (void)updateDeviceConstants:(DEDeviceInfo *)device
{
  auto parser = self.muParser;

  CGFloat width = device.screenSize.width;
  parser->DefineConst("w", width);
  parser->DefineConst("W", width);
  parser->DefineConst("width", width);

  CGFloat height = device.screenSize.height;
  parser->DefineConst("h", height);
  parser->DefineConst("H", height);
  parser->DefineConst("height", height);

  CGFloat screenScale = device.screenScale;
  parser->DefineConst("s", screenScale);
  parser->DefineConst("S", screenScale);
  parser->DefineConst("scale", screenScale);
}

- (std::shared_ptr<mu::Parser>)muParser
{
  // Setup parser to be reused.
  if (_muParser == NULL) {
    _muParser = std::make_shared<mu::Parser>();

    // Set the arg separator to something no one would use, so commas don't make muParser think
    // that there are multiple expressions to evaluate. Using "DEL".
    _muParser->SetArgSep('\u007F');

    // Define any constants that we want to use here.
    _muParser->ClearConst(); // Default ones are prefixed with an underscore, which is lame.
    _muParser->DefineConst("pi", M_PI);
    _muParser->DefineConst("e", M_E);

    // Define any custom functions here.
    _muParser->DefineOprt("%", &_mod, mu::EOprtPrecedence::prMUL_DIV, mu::EOprtAssociativity::oaLEFT, true);
    _muParser->DefineFun("mod", &_mod, true);
  }

  return _muParser;
}

- (NSNumberFormatter *)_parserNumberFormatter
{
  static NSNumberFormatter *f;
  if (!f) {
    f = [NSNumberFormatter new];
    f.numberStyle = NSNumberFormatterDecimalStyle;
    f.locale = [NSLocale autoupdatingCurrentLocale];
    f.maximumFractionDigits = 10;
    f.usesGroupingSeparator = NO; // Don't print out the grouping separator
  }
  return f;
}

/**
 * Numeric strings can be entered as formulas, so we should preprocess them into
 * the string with the result of the formula to then be processed normally.
 */
- (NSString *)_preProcessNumericString:(NSString *)numericStringOrig
{
  DEReportMustFixIfNotMainThread();

  if (numericStringOrig.length == 0) {
    return numericStringOrig;
  }

  // We may try to mutate the string to make it a valid formula, but need to keep the original
  // in case it still failes to validate, so we do not change what the user is typing.
  NSString *numericString = [numericStringOrig copy];

  // Remove trailing operators. (Note that we cannot use -[NSString stringByTrimmingCharactersInSet]
  // since that would remove leading operators which would break things like "-1".)
  NSCharacterSet *operators = [NSCharacterSet characterSetWithCharactersInString:@"+-/*^%"];
  NSInteger trimToCharacter = numericString.length;
  while (trimToCharacter > 0 && [operators characterIsMember:[numericString characterAtIndex:trimToCharacter - 1]]) {
    trimToCharacter--;
  }
  numericString = [numericString substringToIndex:trimToCharacter];

  // Auto-close open parenthesis.
  NSInteger openParenCount = 0;
  for (NSUInteger idx = 0; idx < numericString.length; idx++) {
    unichar c = [numericString characterAtIndex:idx];
    if (c == '(') {
      openParenCount++;
    } else if (c == ')') {
      openParenCount--;
    }
  }
  if (openParenCount > 0) {
    numericString = [numericString stringByPaddingToLength:(numericString.length + openParenCount)
                                                withString:@")"
                                           startingAtIndex:0];
  }

  // Attempt to evaluate the string as an expression, returning result if possible and original if not.

  auto parser = self.muParser;
  auto stringAsUTF8String = diamond::fromNSString(numericString);
  NSNumber *parsedNumber = nil;

  // Note: The decimal separator is static across all instances of muParser, so we cannot just
  // keep an instance for period and an instance for comma, but must update our instance each
  // time. Luckily, this is on the main thread, since it is not thread safe.

  // Try to evaluate with each decimal separator until we find one that parses.
  static std::string decimalSeparators = ".,";
  for (size_t decimalSeparatorIndex = 0; parsedNumber == nil && decimalSeparatorIndex < decimalSeparators.length();
       decimalSeparatorIndex++) {
    try {
      parser->SetDecSep(decimalSeparators[decimalSeparatorIndex]);
      parser->SetExpr(stringAsUTF8String);
      parsedNumber = @(parser->Eval());
    } catch (mu::ParserError e) {
      // Throws on error, so parsedNumber will remain nil.
    }
  }

  NSString *result;
  if (parsedNumber == nil) {
    // mu::Parser throws if the formula is not valid, so we just return the original string
    // so that it can be processed how it normally would be and allow the user to keep typing.
    result = numericStringOrig;
  } else {
    // If the result is NaN or infinite, then treat the result as zero to avoid crashing.
    CGFloat floatValue = [parsedNumber floatValue];
    if (isnan(floatValue) || isinf(floatValue)) {
      result = @"0";
    } else {
      result = [self._parserNumberFormatter stringFromNumber:parsedNumber];
    }
  }

  return result;
}

- (NSString *)_stringByRemovingValidSuffixes:(NSString *)string validSuffixes:(NSArray<NSString *> *)suffixes
{
  // Trim newline/whitespace
  string = [string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

  // We compare against a lowercase version of the string to ensure our suffixes match
  NSString *lowercase = [string lowercaseString];

  for (NSString *suffix in suffixes) {
    if (string.length > suffix.length && [lowercase hasSuffix:suffix]) {
      string = [string substringToIndex:string.length - suffix.length];
    }
  }
  return string;
}

@end
