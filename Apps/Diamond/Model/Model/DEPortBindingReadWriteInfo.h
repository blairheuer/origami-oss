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

#import <vector>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEBuiltinInstance;
@class DEPatchInstance;
@class DEPortModel;

struct DEPortMapping {
  // The original port (e.g. the layer port)
  DEPortModel *originalPort = nil;
  // The port representing this layer port (potentially for a single component)
  DEPortModel *portRepresentingOriginalPort = nil;
  // The component this port represents (NSNotFound for the entire layer port)
  NSUInteger component = NSNotFound;
};

/**
 This model will tell you what ports to use based on bindings.
 If components are bound you may need to write values to multiple ports.
 */
@interface DEPortBindingReadWriteInfo : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Version for a whole port binding

 @param bindingForEntirePatch The binding patch if bound to the entire port.
 @param layerPort The original layer port
 @return The info model which can be used to query info about what ports to use
 */
- (instancetype)initWithBindingPatchForEntirePort:(nullable DEBuiltinInstance *)bindingForEntirePort
                                        layerPort:(DEPortModel *)layerPort NS_DESIGNATED_INITIALIZER;

/**
 Version for a bindings to component(s) of a port

 @param bindingPatchesForPortComponents The binding patches if bound to port components.
 @param layerPort The original layer port
 @param hiddenVectorPatch The vector patch for a multi-component binding
 @return The info model which can be used to query info about what ports to use
 */
- (instancetype)initWithBindingPatchesForPortComponents:
                  (nullable NSDictionary<NSNumber *, DEBuiltinInstance *> *)bindingPatchesForPortComponents
                                              layerPort:(DEPortModel *)layerPort
                                      hiddenVectorPatch:(nullable DEPatchInstance *)hiddenVectorPatch
  NS_DESIGNATED_INITIALIZER;

/**
 Returns an array of all ports affected by the layer port + binding.
 This might only contain a single port (the layer port) if there is no binding model.
 This method is essentially calling -portMappingForPortsRepresentingLayerPort and returning the ports
 as an array.

 @return An array of ports that represent the layer port this info provider is representing
 */
- (NSArray<DEPortModel *> *)allPortsRepresentingLayerPort;

/**
 Returns a vector of port mapping info objects, ordered by components.
 This may contain a single item depending on if this is a whole port binding or a component binding

 @return A vector of DEPortMapping structs with info about each port representing the layer port
 */
- (const std::vector<DEPortMapping>)portMappingForPortsRepresentingLayerPort;

/**
 Returns the port to write to if there is a whole port binding

 @return A port representing the port to read/write for the layer port
 */
- (DEPortModel *)port;

/**
 Returns the actual port that should be written/read/observed based on the component

 @param component The component index
 @return A port representing the port to read/write this component
 */
- (DEPortModel *)portForComponent:(NSUInteger)component;

@end

NS_ASSUME_NONNULL_END
