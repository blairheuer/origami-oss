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

#import "DEJPluginRegistry.h"

@interface DEJPluginRegistry ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, id<DEJTypePlugin>> *pluginsByIdentifier;
@property (nonatomic, strong) NSMutableArray<id<DEJTypePlugin>> *pluginList;
@end

@implementation DEJPluginRegistry

+ (instancetype)sharedRegistry
{
  static DEJPluginRegistry *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [[DEJPluginRegistry alloc] init];
  });
  return sharedInstance;
}

- (instancetype)init
{
  if (self = [super init]) {
    _pluginsByIdentifier = [NSMutableDictionary dictionary];
    _pluginList = [NSMutableArray array];
  }
  return self;
}

- (NSArray<id<DEJTypePlugin>> *)allPlugins
{
  return [self.pluginList copy];
}

- (void)registerPlugin:(id<DEJTypePlugin>)plugin
{
  NSString *identifier = plugin.pluginIdentifier;

  // Remove existing plugin with same identifier if present
  id<DEJTypePlugin> existing = self.pluginsByIdentifier[identifier];
  if (existing != nil) {
    [self.pluginList removeObject:existing];
  }

  // Add new plugin
  self.pluginsByIdentifier[identifier] = plugin;
  [self.pluginList addObject:plugin];
}

- (void)unregisterPluginWithIdentifier:(NSString *)pluginIdentifier
{
  id<DEJTypePlugin> existing = self.pluginsByIdentifier[pluginIdentifier];
  if (existing != nil) {
    [self.pluginsByIdentifier removeObjectForKey:pluginIdentifier];
    [self.pluginList removeObject:existing];
  }
}

- (nullable id<DEJTypePlugin>)pluginWithIdentifier:(NSString *)pluginIdentifier
{
  return self.pluginsByIdentifier[pluginIdentifier];
}

- (nullable id<DEJTypePlugin>)pluginForValue:(id)value
{
  for (id<DEJTypePlugin> plugin in self.pluginList) {
    if ([plugin canHandleValue:value]) {
      return plugin;
    }
  }
  return nil;
}

- (NSArray<id<DEJTypePlugin>> *)allPluginsForValue:(id)value
{
  NSMutableArray<id<DEJTypePlugin>> *matching = [NSMutableArray array];
  for (id<DEJTypePlugin> plugin in self.pluginList) {
    if ([plugin canHandleValue:value]) {
      [matching addObject:plugin];
    }
  }
  return matching;
}

- (void)removeAllPlugins
{
  [self.pluginsByIdentifier removeAllObjects];
  [self.pluginList removeAllObjects];
}

@end
