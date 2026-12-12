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

#import "DComponentReference+CustomSources.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DComponentReference+Utils.h>
#import <diamond/foundation/ComponentReferenceUtils.h>

NS_ASSUME_NONNULL_BEGIN

DComponentReferenceSourceUUID *DComponentReferenceMigratedExternalComponentSourceUUID(void)
{
  static DComponentReferenceSourceUUID *sourceUUID;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSString *const sourceUUIDString =
      diamond::toNSString(diamond::engine::componentReferenceMigratedExternalComponentSourceUUID());
    sourceUUID = [DComponentReferenceSourceUUID newWithUUID:sourceUUIDString];
  });
  return sourceUUID;
}

NS_ASSUME_NONNULL_END
