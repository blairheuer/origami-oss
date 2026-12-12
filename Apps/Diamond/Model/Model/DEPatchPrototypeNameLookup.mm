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

#import "DEPatchPrototypeNameLookup.h"

#import <Model/DEConnectionModel.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchNameLookupInfo.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DEPatchInstance+TypeVariance.h"

@implementation DEPatchPrototypeNameLookup {
  NSDictionary<NSString *, NSArray<DEPatchNameLookupInfo *> *> *_lookup;
}

+ (instancetype)lookupWithDictionary:(NSDictionary<NSString *, NSArray<DEPatchNameLookupInfo *> *> *)dict
{
  DEPatchPrototypeNameLookup *lookup = [[self alloc] init];
  if (!lookup) {
    return nil;
  }

  lookup->_lookup = [dict copy];
  return lookup;
}

- (instancetype)lookupByAddingDictionary:(NSDictionary<NSString *, NSArray<DEPatchNameLookupInfo *> *> *)dict
{
  return [self.class lookupWithDictionary:[_lookup dictionaryByAddingDictionary:dict]];
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSString *)nameForPatch:(DEPatchInstance *)patch
{
  NSString *prototype = patch.prototype.length > 0 ? patch.prototype : patch.editorData.unlinkedPrototype;
  NSArray<DEPatchNameLookupInfo *> *matchingInfos = _lookup[prototype];

  NSString *fallbackNameMatch = nil;
  for (DEPatchNameLookupInfo *info in matchingInfos) {
    if (patch.typeVariant == info.typeInfo.type &&
        DEValueSubtypesAreEqual(patch.subtypeVariant, info.typeInfo.subtype)) {
      return info.name;
    } else {
      fallbackNameMatch = info.name; // The prototype matched, but not the type
    }
  }

  return fallbackNameMatch;
}

- (BOOL)patchHasCustomName:(DEPatchInstance *)patch
{
  NSString *nameForPatch = [self nameForPatch:patch];
  return patch.name.length > 0 && ![nameForPatch isEqualToString:patch.name];
}

- (NSString *)nameForPublishingPort:(DEPortModel *)port
                            onPatch:(DEPatchInstance *)patch
                          container:(DEPatchContainer *)container
                            isInput:(BOOL)isInput
{
  // Determine a name for our published port.
  // First, use the name of the port.
  NSString *name = port.name;
  NSString *category = port.editorData.category;
  // Next, fallback to the name of the patch, if custom.
  if (!name.length && [self patchHasCustomName:patch]) {
    name = patch.name;
  } else if (category && category.length && [name hasPrefix:category]) {
    // strip category from the name in case it has it.
    name = [name substringFromIndex:[category length]];
  } else if (patch.isWirelessReceiver) {
    DEPortModel *wirelessPort = [DEWirelessBroadcastState receiverPort:patch];
    DEConnectionModel *connection = [container findConnectionToInputPort:wirelessPort.identifier];
    if (connection) {
      DEPatchInstance *fromPatch = [container findPatchWithIdentifier:connection.fromPatch];
      if (fromPatch) {
        name = fromPatch.name;
      }
    }
  }

  // Default to either "Input" or "Output"
  if (!name) {
    name = isInput ? NSLocalizedString(@"Input", nil) : NSLocalizedString(@"Output", nil);
  }

  // Make sure there is not whitespace around the port name.
  name = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];

  return name;
}

@end
