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

#import "DRMapViewAnnotation.h"

#import <algorithm>
#import <cmath>
#import <optional>

using diamond::engine::IDInvalid;
using diamond::engine::Type;
using diamond::engine::Unstructured;
using diamond::engine::UnstructuredType;

NS_ASSUME_NONNULL_BEGIN

namespace {
const Unstructured *_Nullable valueForKey(const Unstructured::Map &map, const char *key)
{
  const auto iterator = map.find(key);
  return iterator == map.end() ? nullptr : &iterator->second;
}

std::optional<double> numberFromValue(const Unstructured *_Nullable value)
{
  if (!value) {
    return std::nullopt;
  }
  if (value->type() == UnstructuredType::FLOAT) {
    return value->asFloat();
  }
  return value->type() == UnstructuredType::INTEGER ? std::optional<double>(value->asInteger()) : std::nullopt;
}

NSString *_Nullable stringFromValue(const Unstructured *_Nullable value)
{
  if (!value || value->type() != UnstructuredType::STRING) {
    return nil;
  }
  return [NSString stringWithUTF8String:value->asString().c_str()];
}

BOOL nullableStringsEqual(NSString *_Nullable lhs, NSString *_Nullable rhs)
{
  return lhs == rhs || (lhs != nil && rhs != nil && [lhs isEqualToString:rhs]);
}
} // namespace

@implementation DRMapViewAnnotation

- (instancetype)initWithIdentifier:(NSString *)identifier
                        coordinate:(CLLocationCoordinate2D)coordinate
                             title:(nullable NSString *)title
                          subtitle:(nullable NSString *)subtitle
                   imageIdentifier:(diamond::engine::ID)imageIdentifier
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _identifier = [identifier copy];
  _coordinate = coordinate;
  _title = [title copy];
  _subtitle = [subtitle copy];
  _imageIdentifier = imageIdentifier;
  return self;
}

- (BOOL)hasSameContentAsAnnotation:(DRMapViewAnnotation *)annotation
{
  return [_identifier isEqualToString:annotation.identifier] &&
    _coordinate.latitude == annotation.coordinate.latitude &&
    _coordinate.longitude == annotation.coordinate.longitude && nullableStringsEqual(_title, annotation.title) &&
    nullableStringsEqual(_subtitle, annotation.subtitle) && _imageIdentifier == annotation.imageIdentifier;
}

@end

NSArray<DRMapViewAnnotation *> *DRMapViewAnnotationsFromUnstructured(const Unstructured &value)
{
  if (value.type() != UnstructuredType::ARRAY) {
    return @[];
  }

  NSMutableArray<DRMapViewAnnotation *> *const annotations = [NSMutableArray array];
  NSMutableSet<NSString *> *const identifiers = [NSMutableSet set];
  for (const Unstructured &entry : value.asArray()) {
    if (entry.type() != UnstructuredType::MAP) {
      continue;
    }

    const Unstructured::Map &map = entry.asMap();
    NSString *_Nullable const identifier = stringFromValue(valueForKey(map, "id"));
    const std::optional<double> latitude = numberFromValue(valueForKey(map, "latitude"));
    const std::optional<double> longitude = numberFromValue(valueForKey(map, "longitude"));
    if (identifier.length == 0 || [identifiers containsObject:identifier] || !latitude || !longitude ||
        !std::isfinite(*latitude) || !std::isfinite(*longitude)) {
      continue;
    }

    const Unstructured *_Nullable const titleValue = valueForKey(map, "title");
    const Unstructured *_Nullable const subtitleValue = valueForKey(map, "subtitle");
    if ((titleValue && titleValue->type() != UnstructuredType::STRING) ||
        (subtitleValue && subtitleValue->type() != UnstructuredType::STRING)) {
      continue;
    }

    diamond::engine::ID imageIdentifier = IDInvalid;
    const Unstructured *_Nullable const imageValue = valueForKey(map, "image");
    if (imageValue) {
      if (imageValue->type() != UnstructuredType::RESOURCE_REFERENCE) {
        continue;
      }
      const diamond::engine::ResourceReference &resource = imageValue->asResource();
      if (resource.type != Type::IMAGE || resource.identifier == IDInvalid) {
        continue;
      }
      imageIdentifier = resource.identifier;
    }

    [identifiers addObject:identifier];
    [annotations addObject:[[DRMapViewAnnotation alloc]
                             initWithIdentifier:identifier
                                     coordinate:CLLocationCoordinate2DMake(std::clamp(*latitude, -90.0, 90.0),
                                                                           std::clamp(*longitude, -180.0, 180.0))
                                          title:stringFromValue(titleValue)
                                       subtitle:stringFromValue(subtitleValue)
                                imageIdentifier:imageIdentifier]];
  }
  return annotations;
}

NS_ASSUME_NONNULL_END
