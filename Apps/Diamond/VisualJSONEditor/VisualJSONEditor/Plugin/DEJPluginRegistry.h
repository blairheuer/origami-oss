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

#import <Foundation/Foundation.h>

#import "DEJTypePlugin.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * Registry for managing JSON type plugins.
 *
 * The registry holds all registered plugins and provides lookup methods
 * to find appropriate plugins for values.
 *
 * Example usage:
 * ```
 * // Register a date plugin
 * [[DEJPluginRegistry sharedRegistry] registerPlugin:[[DatePlugin alloc] init]];
 *
 * // Find a plugin for a value
 * id<DEJTypePlugin> plugin = [[DEJPluginRegistry sharedRegistry] pluginForValue:@"2024-01-01T00:00:00Z"];
 * ```
 */
@interface DEJPluginRegistry : NSObject

/// Returns the shared singleton registry instance.
+ (instancetype)sharedRegistry;

/// All registered plugins, in order of registration.
@property (nonatomic, readonly, copy) NSArray<id<DEJTypePlugin>> *allPlugins;

/**
 * Registers a plugin with the registry.
 *
 * If a plugin with the same identifier is already registered, it will be replaced.
 *
 * @param plugin The plugin to register
 */
- (void)registerPlugin:(id<DEJTypePlugin>)plugin;

/**
 * Unregisters a plugin from the registry.
 *
 * @param pluginIdentifier The identifier of the plugin to unregister
 */
- (void)unregisterPluginWithIdentifier:(NSString *)pluginIdentifier;

/**
 * Returns the plugin registered with the given identifier.
 *
 * @param pluginIdentifier The plugin identifier to look up
 * @return The plugin, or nil if not found
 */
- (nullable id<DEJTypePlugin>)pluginWithIdentifier:(NSString *)pluginIdentifier;

/**
 * Returns the first plugin that can handle the given value.
 *
 * Plugins are checked in order of registration. The first plugin whose
 * `canHandleValue:` returns YES is returned.
 *
 * @param value The JSON value to find a plugin for
 * @return The plugin that can handle the value, or nil if none found
 */
- (nullable id<DEJTypePlugin>)pluginForValue:(id)value;

/**
 * Returns all plugins that can handle the given value.
 *
 * @param value The JSON value to find plugins for
 * @return Array of plugins that can handle the value (may be empty)
 */
- (NSArray<id<DEJTypePlugin>> *)allPluginsForValue:(id)value;

/**
 * Removes all registered plugins.
 */
- (void)removeAllPlugins;

@end

NS_ASSUME_NONNULL_END
