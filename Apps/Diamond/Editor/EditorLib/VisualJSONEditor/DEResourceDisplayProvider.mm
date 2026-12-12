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

#import "DEResourceDisplayProvider.h"

#import <EditorLib/DEResourceManager.h>
#import <EngineTypeAdapter/DResourceReference.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEResourceDisplayProvider {
  __weak DEResourceManager *_resourceManager;
}

- (instancetype)initWithResourceManager:(DEResourceManager *)resourceManager
{
  if (self = [super init]) {
    _resourceManager = resourceManager;
  }
  return self;
}

#pragma mark - DEJOpaqueValueProvider

- (BOOL)canProvideDisplayForValue:(id)value
{
  return [value isKindOfClass:[DResourceReference class]];
}

- (NSString *)displayLabelForValue:(id)value
{
  DResourceReference *ref = DESafeCastToClass(value, DResourceReference);
  if (ref == nil) {
    return @"Resource";
  }
  auto type = ref.type;
  if (type == diamond::engine::Type::IMAGE) {
    return @"Image";
  } else if (type == diamond::engine::Type::VIDEO) {
    return @"Video";
  } else if (type == diamond::engine::Type::SOUND) {
    return @"Sound";
  }
  return @"Resource";
}

- (nullable NSString *)sfSymbolNameForValue:(id)value
{
  DResourceReference *ref = DESafeCastToClass(value, DResourceReference);
  if (ref == nil) {
    return nil;
  }
  auto type = ref.type;
  if (type == diamond::engine::Type::IMAGE) {
    return @"photo";
  } else if (type == diamond::engine::Type::VIDEO) {
    return @"film";
  } else if (type == diamond::engine::Type::SOUND) {
    return @"waveform";
  }
  return nil;
}

- (nullable NSImage *)thumbnailForValue:(id)value
{
  DResourceReference *ref = DESafeCastToClass(value, DResourceReference);
  if (ref == nil || ref.type != diamond::engine::Type::IMAGE) {
    return nil;
  }
  DEResourceManager *manager = _resourceManager;
  if (manager == nil) {
    return nil;
  }
  return [manager blockMainThreadImageForResourceID:ref.identifier
                                        previewType:DEResourceManagerImagePreviewTypePatchPort];
}

- (nullable NSImage *)fullImageForValue:(id)value
{
  DResourceReference *ref = DESafeCastToClass(value, DResourceReference);
  if (ref == nil || ref.type != diamond::engine::Type::IMAGE) {
    return nil;
  }
  DEResourceManager *manager = _resourceManager;
  if (manager == nil) {
    return nil;
  }
  return [manager blockMainThreadImageForResourceID:ref.identifier previewType:DEResourceManagerImagePreviewTypeFull];
}

@end

NS_ASSUME_NONNULL_END
