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

#pragma once

#include <functional>

#include <diamond/core/didentifier.h>

// The scheme to use for mapping to/from component identifiers from/to instance
// identifiers.
enum class DIdentifierComponentMappingScheme {
  // Legacy mapping using random identifier generation. Not reversible.
  random,

  // Simple mapping that uses the instanceID and XOR of the other identifier.
  // Reversible.
  XOR,
};

// Define the default mapping scheme.
const DIdentifierComponentMappingScheme
    DIdentifierComponentMappingSchemeDefault =
        DIdentifierComponentMappingScheme::XOR;

/**
 * Maps an identifier in a component to an identifier in an instance of that
 * component using the given mapping scheme.
 *
 * @param instanceID The identifier of the instance of the component.
 * @param componentID The identifier of the component. Sometimes the patch
 * references itself, so componentID always remaps to instanceID. 0 is allowed
 *   if you are certain this case doesn't matter.
 * @param identifierInComponent The identifier in the component that you want to
 * map.
 * @param scheme The scheme to use for mapping.
 * @return The corresponding identifier in the instance of the component.
 */
DIdentifier DIdentifierComponentMapToInstance(
    DIdentifier instanceID,
    DIdentifier componentID,
    DIdentifier identifierInComponent,
    DIdentifierComponentMappingScheme scheme =
        DIdentifierComponentMappingSchemeDefault);

/**
 * Maps an identifier in an instance of a component to the identifier in the
 * component using the given mapping scheme.
 *
 * @param instanceID The identifier of the instance of the component.
 * @param componentID The identifier of the component. Sometimes the patch
 * references itself, so componentID always remaps to instanceID. 0 is allowed
 *   if you are certain this case doesn't matter.
 * @param identifierInInstance The identifier in the instance that you want to
 * map.
 * @param scheme The scheme to use for mapping.
 * @return The corresponding identifier in the component.
 */
DIdentifier DIdentifierComponentMapFromInstance(
    DIdentifier instanceID,
    DIdentifier componentID,
    DIdentifier identifierInInstance,
    DIdentifierComponentMappingScheme scheme =
        DIdentifierComponentMappingSchemeDefault);

/**
 * Infers the mapping scheme used to map identifiers to/from components from/to
 * instances of that component. Default scheme was random, so anything that does
 * not match a specific scheme will be considered random.
 *
 * @param instanceID The identifier of the instance of the component.
 * @param identifierInInstance The identifier in the instance.
 * @param identifierInComponent The identifier in the component.
 * @return The inferred scheme based on the relationship between the identifier
 * in the instance and component.
 */
DIdentifierComponentMappingScheme DIdentifierComponentMappingInferScheme(
    DIdentifier instanceID,
    DIdentifier identifierInInstance,
    DIdentifier identifierInComponent);
