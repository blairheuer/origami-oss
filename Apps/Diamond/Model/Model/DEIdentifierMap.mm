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

#import "DEIdentifierMap.h"

#import <diamond/core/didentifier_component_mapping.h>
#import <diamond/utils/random.h>

D_EXTERN DEIdentifierMap DEIdentifierNoOpMapper(void)
{
  static DEIdentifier (^noopMapper)(DEIdentifier) = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    noopMapper = ^(DEIdentifier identifier) {
      return identifier;
    };
  });
  return noopMapper;
}

D_EXTERN DEIdentifierMap DEIdentifierMapForReshufflingNotForLocalComponents(void)
{
  // Close on a unique seed, so each subsequent call of the block will generate the same output for the same input but be unique across runs of this function.
  uint64_t seed = randomSeedWithTime();
  return ^(DEIdentifier key) {
    if (key == DEIdentifierInvalid) {
      key = DEIdentifierCreate();
    }
    return randomMappingWithSeed(seed, key);
  };
}

D_EXTERN DEIdentifierMap DEIdentifierMapForReshufflingButPreservingComponentXORScheme(void)
{
  DEIdentifier random = DEIdentifierCreate();
  return ^(DEIdentifier key) {
    if (key == DEIdentifierInvalid) {
      return DEIdentifierCreate();
    }
    return key ^ random;
  };
}

D_EXTERN DEIdentifierMap DEIdentifierMapForCopyingMainComponentToInstance(DEIdentifier instanceID, DEIdentifier mainID)
{
  // Uses the instanceID as the seed so it is the same each time you clone the main component into the same instance
  return ^(DEIdentifier key) {
    return DIdentifierComponentMapToInstance(instanceID, mainID, key);
  };
}

D_EXTERN DEIdentifierMap DEComposeIdentifierMaps(DEIdentifierMap first,
                                                 DEIdentifierMap second,
                                                 DEIdentifierMap rest,
                                                 ...)
{
  NSMutableArray<DEIdentifierMap> *identifierMaps = [NSMutableArray array];
  [identifierMaps addObject:[first copy]];
  [identifierMaps addObject:[second copy]];
  va_list args;
  va_start(args, rest);
  for (DEIdentifierMap arg = rest; arg != nil; arg = va_arg(args, DEIdentifierMap)) {
    [identifierMaps addObject:[arg copy]];
  }
  va_end(args);

  return ^DEIdentifier(DEIdentifier identifier) {
    DEIdentifier r = identifier;
    for (DEIdentifierMap m in identifierMaps) {
      r = m(r);
    }
    return r;
  };
}
