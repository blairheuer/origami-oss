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

@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 Conform to this protocol to add a new dropdown item for creating a set of ports.
 If you add a new one, be sure to add it to the menu in DEComponentPopoverAddPortMenuController
 */
@protocol DEComponentPopoverPortCreator

/**
 The human readable string to display in the Add Port menu

 @return The name for this port set (e.g. Layout Ports)
 */
- (NSString *)displayName;

/**
 Return an array of *input* ports to create. This array can be populated from the engine
 by calling portModelFromWirePort(port), allowing you to use the same functions that the builtins use

 @return An array of ports to create when this creator is invoked
 */
- (NSArray<DEPortModel *> *)inputPortsToCreate;

/**
 Return an array of *input* ports to create. This array can be populated from the engine
 by calling portModelFromWirePort(port), allowing you to use the same functions that the builtins use

 @return An array of ports to create when this creator is invoked
 */
- (NSArray<DEPortModel *> *)outputPortsToCreate;

@end

NS_ASSUME_NONNULL_END
