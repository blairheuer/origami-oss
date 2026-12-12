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

#include "didentifier_component_mapping.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/utils/random.h>

DIdentifier DIdentifierComponentMapToInstance(
    DIdentifier instanceID,
    DIdentifier componentID,
    DIdentifier identifierInComponent,
    DIdentifierComponentMappingScheme scheme) {
  if (instanceID == DIdentifierInvalid) {
    DEReportMustFix(
        "When mapping identifiers from a component to an instance component, a valid instance identifier must be provided.");
  }
  if (identifierInComponent == DIdentifierInvalid) {
    DEReportMustFix(
        "When mapping identifiers from a component to an instance component, a valid identifier in the component must be provided.");
  }
  if (instanceID == componentID) {
    DEReportMustFix(
        "When mapping identifiers from a component to an instance component, their identifiers must be different.");
  }
  if (identifierInComponent == componentID && componentID != 0) {
    // The ID of the component gets translated directly to the instance ID.
    // There is no XOR or randomization. 0 is used when the caller doesn't care
    // about this case.
    return instanceID;
  }

  switch (scheme) {
    case DIdentifierComponentMappingScheme::random: {
      // Allow falling back to generating a new identifier in the random scheme.
      if (identifierInComponent == DIdentifierInvalid) {
        identifierInComponent = DIdentifierCreate();
      }
      return randomMappingWithSeed(instanceID, identifierInComponent);
    }

    case DIdentifierComponentMappingScheme::XOR: {
      return instanceID ^ identifierInComponent;
    }
  }
}

DIdentifier DIdentifierComponentMapFromInstance(
    DIdentifier instanceID,
    DIdentifier componentID,
    DIdentifier identifierInInstance,
    DIdentifierComponentMappingScheme scheme) {
  if (instanceID == DIdentifierInvalid) {
    DEReportMustFix(
        "When mapping identifiers from an instance to a component, a valid instance identifier must be provided.");
  }
  if (identifierInInstance == DIdentifierInvalid) {
    DEReportMustFix(
        "When mapping identifiers from an instance to a component, a valid identifier in the instance must be provided.");
  }
  if (identifierInInstance == instanceID && componentID != 0) {
    // The instanceID and componentID always remap to each other
    return componentID;
  }
  switch (scheme) {
    case DIdentifierComponentMappingScheme::random: {
      DEReportMustFix(
          "Mapping identifiers from an instance to component not supported in random scheme.");
      return DIdentifierInvalid;
    }

    case DIdentifierComponentMappingScheme::XOR: {
      return instanceID ^ identifierInInstance;
    }
  }
}

DIdentifierComponentMappingScheme DIdentifierComponentMappingInferScheme(
    DIdentifier instanceID,
    DIdentifier identifierInInstance,
    DIdentifier identifierInComponent) {
  // Check if this matches DIdentifierComponentMappingSchemeXOR
  if ((instanceID ^ identifierInInstance) == identifierInComponent &&
      (instanceID ^ identifierInComponent) == identifierInInstance) {
    return DIdentifierComponentMappingScheme::XOR;
  }

  // Does not match a known scheme, so it is effectively (or actually) random.
  return DIdentifierComponentMappingScheme::random;
}
