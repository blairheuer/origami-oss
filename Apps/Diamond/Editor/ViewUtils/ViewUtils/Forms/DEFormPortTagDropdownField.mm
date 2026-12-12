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

#import "DEFormPortTagDropdownField.h"

#import <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPorts.h>

static NSString *const kDEFormPortTagDropdownFieldCustomTitle = @"Custom";

struct DEPortTagViewModel {
  NSArray<NSString *> *orderedNames;
  std::vector<std::pair<DEIdentifier, NSString *>> tagsByName;

  NSString *selectedNameForTag(DEIdentifier tag)
  {
    // Short circuit for custom tags
    if (diamond::engine::layerPortIsCustomTag((diamond::engine::LayerPorts::LayerPortTag)tag)) {
      return kDEFormPortTagDropdownFieldCustomTitle;
    }

    for (const auto &it : tagsByName) {
      if (it.first == tag) {
        return it.second;
      }
    }

    // Default to custom
    return kDEFormPortTagDropdownFieldCustomTitle;
  }

  DEIdentifier tagForName(NSString *name)
  {
    for (const auto &it : tagsByName) {
      if ([it.second isEqualToString:name]) {
        return it.first;
      }
    }
    return DEIdentifierInvalid;
  }

  BOOL selectionIsCustom(NSString *name)
  {
    return ([name isEqualToString:kDEFormPortTagDropdownFieldCustomTitle]);
  }
};

@implementation DEFormPortTagDropdownField {
  DEPortTagViewModel _viewModel;
  void (^_tagChanged)(DEIdentifier, BOOL);
}

NS_INLINE DEPortTagViewModel makeViewModel(DETypeInfo *typeInfo)
{
  auto map = diamond::engine::layerPortUniqueNamesMap().left;
  std::vector<std::pair<DEIdentifier, NSString *>> result;
  NSMutableArray<NSString *> *allNames = [NSMutableArray array];
  for (auto iter = map.begin(); iter != map.end(); iter++) {
    const auto associatedType = diamond::engine::typeInfoForLayerPort(iter->first);
    if (associatedType.type != typeInfo.type && associatedType != diamond::engine::nullTypeInfo()) {
      continue;
    }
    NSString *title = diamond::toNSString(iter->second);
    result.emplace_back(iter->first, title);
    [allNames addObject:title];
  }

  [allNames sortUsingSelector:@selector(localizedCaseInsensitiveCompare:)];

  return
  {
    .tagsByName = result,
    // Make sure we add the "custom" title first (after sorting!!)
      .orderedNames = [@[ kDEFormPortTagDropdownFieldCustomTitle ] arrayByAddingObjectsFromArray:allNames]
  };
}

- (instancetype)initWithTag:(DEIdentifier)tag
               tagIsEnabled:(nullable DEPortTagUsage (^)(DEIdentifier tag))isEnabled
            tagSupportsType:(DETypeInfo *)typeInfo
              onTagSelected:(void (^)(DEIdentifier tag, BOOL isCustom))onTagSelected
{
  auto viewModel = makeViewModel(typeInfo);
  self = [super initWithOptions:viewModel.orderedNames
                  selectedIndex:[viewModel.orderedNames indexOfObject:(viewModel.selectedNameForTag(tag))]
                       onChange:(^(NSString *_Nonnull, NSUInteger index) {
                                  // No-op - we will set up our own responder here
                                })];
  if (!self) {
    return nil;
  }

  // Set our properties
  self->_viewModel = viewModel;
  self->_tagChanged = [onTagSelected copy];

  // Configure our menu items
  [self setTarget:self];
  [self setAction:@selector(tagChanged:)];

  // Enable/disable based on our isEnabled Fn
  if (isEnabled) {
    self.autoenablesItems = NO;
    for (NSMenuItem *item in self.itemArray) {
      // Don't try to validate the "custom" option - it's always enabled
      if ([item.title isEqualToString:kDEFormPortTagDropdownFieldCustomTitle]) {
        continue;
      }
      DEIdentifier itemTag = viewModel.tagForName(item.title);
      DEReportMustFixIf(
        itemTag == DEIdentifierInvalid, @"Failed to lookup a port tag for a type named: %@", item.title);
      DEPortTagUsage usage = isEnabled(itemTag);
      if (itemTag == DEIdentifierInvalid || usage.isUsed == YES) {
        item.enabled = NO;
        item.title = [NSString stringWithFormat:@"%@ (Used by %@)", item.title, usage.usageTitle];
      }
    }
  }

  return self;
}

- (void)tagChanged:(NSMenuItem *)sender
{
  if (_viewModel.selectionIsCustom(sender.title)) {
    if (_tagChanged) {
      _tagChanged(DEIdentifierCreate(), YES);
    }
  } else {
    if (_tagChanged) {
      _tagChanged(_viewModel.tagForName(sender.title), NO);
    }
  }
}

@end
