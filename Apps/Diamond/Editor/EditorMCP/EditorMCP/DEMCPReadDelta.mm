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

#import "DEMCPReadDelta.h"

#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSArray<NSString *> *_interfaceKeys(void)
{
  return @[ @"name", @"kind", @"documentation", @"inputs", @"outputs", @"external", @"editable" ];
}

static NSArray<NSString *> *_nestingKeys(void)
{
  return @[ @"children", @"masked" ];
}

static NSArray<NSDictionary<NSString *, id> *> *_entries(id _Nullable value)
{
  return DESafeArray(value) ?: @[];
}

/// The entries of a layer tree without their nesting, front to back and depth first.
static NSArray<NSDictionary<NSString *, id> *> *_flattenedLayers(NSArray<NSDictionary<NSString *, id> *> *layers)
{
  id const flattened = [layers
         reduce:^id(
           NSArray<NSDictionary<NSString *, id> *> *result, NSDictionary<NSString *, id> *layer, NSUInteger idx) {
           NSMutableDictionary<NSString *, id> *const entry = [layer mutableCopy];
           [entry removeObjectsForKeys:_nestingKeys()];
           return [[[result arrayByAddingObject:entry]
             arrayByAddingObjectsFromArray:_flattenedLayers(_entries(layer[@"children"]))]
             arrayByAddingObjectsFromArray:_flattenedLayers(_entries(layer[@"masked"]))];
         }
    withInitial:@[]];
  return _entries(flattened);
}

/// The ids and nesting of a layer tree.
static NSArray<NSDictionary<NSString *, id> *> *_layerOutline(NSArray<NSDictionary<NSString *, id> *> *layers)
{
  return [layers map:^id(NSDictionary<NSString *, id> *layer) {
    NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
    entry[@"id"] = layer[@"id"];
    for (NSString *key in _nestingKeys()) {
      NSArray<NSDictionary<NSString *, id> *> *const nested = _entries(layer[key]);
      if (nested.count > 0) {
        entry[key] = _layerOutline(nested);
      }
    }
    return entry;
  }];
}

/// Only the inputs whose value or source changed; `null` for an input that no longer deviates from its default.
static NSDictionary<NSString *, id> *_changedInputs(NSDictionary<NSString *, id> *before,
                                                    NSDictionary<NSString *, id> *after)
{
  NSMutableDictionary<NSString *, id> *const changed = [NSMutableDictionary dictionary];
  [after enumerateKeysAndObjectsUsingBlock:^(NSString *key, id value, BOOL *stop) {
    if (![before[key] isEqual:value]) {
      changed[key] = value;
    }
  }];
  for (NSString *key in before) {
    if (!after[key]) {
      changed[key] = [NSNull null];
    }
  }
  return changed;
}

static NSDictionary<NSString *, id> *_changedFields(NSDictionary<NSString *, id> *before,
                                                    NSDictionary<NSString *, id> *after)
{
  NSMutableDictionary<NSString *, id> *const changed = [NSMutableDictionary dictionary];
  NSMutableSet<NSString *> *const keys = [NSMutableSet setWithArray:before.allKeys];
  [keys addObjectsFromArray:after.allKeys];
  [keys removeObject:@"id"];
  for (NSString *key in keys) {
    id const valueBefore = before[key];
    id const valueAfter = after[key];
    if ([valueBefore isEqual:valueAfter]) {
      continue;
    }
    if ([key isEqualToString:@"inputs"]) {
      NSDictionary<NSString *, id> *const inputs =
        _changedInputs(DESafeDictionary(valueBefore) ?: @ {}, DESafeDictionary(valueAfter) ?: @ {});
      if (inputs.count > 0) {
        changed[key] = inputs;
      }
    } else {
      changed[key] = valueAfter ?: [NSNull null];
    }
  }
  return changed;
}

/// `added`, `removed` and `changed` between two lists of entries with ids, in the order of `after`.
static NSMutableDictionary<NSString *, id> *_entriesDelta(NSArray<NSDictionary<NSString *, id> *> *before,
                                                          NSArray<NSDictionary<NSString *, id> *> *after)
{
  NSDictionary<id, NSDictionary<NSString *, id> *> *const beforeByID =
    [before indexBy:^id<NSCopying>(NSDictionary<NSString *, id> *entry) {
      return entry[@"id"];
    }];
  NSSet<id> *const afterIDs = [after mapToSet:^id(NSDictionary<NSString *, id> *entry) {
    return entry[@"id"];
  }];
  NSArray<NSDictionary<NSString *, id> *> *const added = [after filter:^BOOL(NSDictionary<NSString *, id> *entry) {
    id const identifier = entry[@"id"];
    return identifier && !beforeByID[identifier];
  }];
  NSArray<NSDictionary<NSString *, id> *> *const changed =
    [after map:^id _Nullable(NSDictionary<NSString *, id> *entry) {
      id const identifier = entry[@"id"];
      NSDictionary<NSString *, id> *const entryBefore = identifier ? beforeByID[identifier] : nil;
      NSDictionary<NSString *, id> *const fields = entryBefore ? _changedFields(entryBefore, entry) : nil;
      if (fields.count == 0) {
        return nil;
      }
      NSMutableDictionary<NSString *, id> *const changedEntry = [fields mutableCopy];
      changedEntry[@"id"] = identifier;
      return changedEntry;
    }];
  NSArray<id> *const removed = [before map:^id _Nullable(NSDictionary<NSString *, id> *entry) {
    id const identifier = entry[@"id"];
    return identifier && ![afterIDs containsObject:identifier] ? identifier : nil;
  }];

  NSMutableDictionary<NSString *, id> *const delta = [NSMutableDictionary dictionary];
  if (added.count > 0) {
    delta[@"added"] = added;
  }
  if (removed.count > 0) {
    delta[@"removed"] = removed;
  }
  if (changed.count > 0) {
    delta[@"changed"] = changed;
  }
  return delta;
}

NSDictionary<NSString *, id> *DEMCPReadDelta(NSDictionary<NSString *, id> *before, NSDictionary<NSString *, id> *after)
{
  NSMutableDictionary<NSString *, id> *const delta = [NSMutableDictionary dictionary];

  NSMutableDictionary<NSString *, id> *const interface = [NSMutableDictionary dictionary];
  for (NSString *key in _interfaceKeys()) {
    if (![before[key] isEqual:after[key]] && (before[key] || after[key])) {
      interface[key] = after[key] ?: [NSNull null];
    }
  }
  if (interface.count > 0) {
    delta[@"interface"] = interface;
  }

  NSDictionary<NSString *, id> *const patches =
    _entriesDelta(_entries(before[@"patches"]), _entries(after[@"patches"]));
  if (patches.count > 0) {
    delta[@"patches"] = patches;
  }

  NSArray<NSDictionary<NSString *, id> *> *const layersBefore = _entries(before[@"layers"]);
  NSArray<NSDictionary<NSString *, id> *> *const layersAfter = _entries(after[@"layers"]);
  NSMutableDictionary<NSString *, id> *const layers =
    _entriesDelta(_flattenedLayers(layersBefore), _flattenedLayers(layersAfter));
  NSArray<NSDictionary<NSString *, id> *> *const outlineAfter = _layerOutline(layersAfter);
  if (![_layerOutline(layersBefore) isEqual:outlineAfter]) {
    layers[@"hierarchy"] = outlineAfter;
  }
  if (layers.count > 0) {
    delta[@"layers"] = layers;
  }

  NSDictionary<NSString *, id> *const comments =
    _entriesDelta(_entries(before[@"comments"]), _entries(after[@"comments"]));
  if (comments.count > 0) {
    delta[@"comments"] = comments;
  }
  return delta;
}

NS_ASSUME_NONNULL_END
