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

#import <tuple>

#import <XCTest/XCTest.h>

#import <diamond/core/didentifier_component_mapping.h>

static std::tuple<DIdentifier, DIdentifier>
_generateCommutativeIdentifiersUsingScheme(
    DIdentifierComponentMappingScheme scheme) {
  /**
   Generate identifiers for a component A with nested component B with nested
   component C.

   +---------------+
   |   +---------+ |
   | A |   +---+ | |
   |   | B |   | | |
   |   |   | C | | |
   |   |   |   | | |
   |   |   +---+ | |
   |   +---------+ |
   +---------------+

   */
  const DIdentifier identifierA = DIdentifierCreate();
  const DIdentifier identifierB = DIdentifierCreate();
  const DIdentifier identifierC = DIdentifierCreate();
  const DIdentifier componentID = DIdentifierCreate();

  // Derive instance identifier for C via "C in (B in A)" using desired scheme.
  const DIdentifier identifierBinA = DIdentifierComponentMapToInstance(
      identifierA, componentID, identifierB, scheme);
  const DIdentifier identifierCinA1 = DIdentifierComponentMapToInstance(
      identifierBinA, componentID, identifierC, scheme);

  // Derive instance identifier for C via "(C in B) in A" using desired scheme.
  const DIdentifier identifierCinB = DIdentifierComponentMapToInstance(
      identifierB, componentID, identifierC, scheme);
  const DIdentifier identifierCinA2 = DIdentifierComponentMapToInstance(
      identifierA, componentID, identifierCinB, scheme);

  return std::make_tuple(identifierCinA1, identifierCinA2);
}

@interface DIdentifierComponentMappingTests : XCTestCase
@end

@implementation DIdentifierComponentMappingTests

#pragma mark - DIdentifierComponentMapping

- (void)testCommutative_default {
  // The default method for mapping identifiers MUST be commutative or else we
  // need to fix some assumptions in our code. This test is here to confirm that
  // it is commumative. If this breaks, then you will need to either fix the
  // mapping or fix places that assume this. In particular
  // copyByApplyingIdentifierMap works because the order of applying the mapping
  // does not matter, so just using the outer identifier as the key will
  // properly update all values recursively.

  DIdentifier identifier1 = DIdentifierInvalid;
  DIdentifier identifier2 = DIdentifierInvalid;
  std::tie(identifier1, identifier2) =
      _generateCommutativeIdentifiersUsingScheme(
          DIdentifierComponentMappingSchemeDefault);

  XCTAssertNotEqual(identifier1, DIdentifierInvalid);
  XCTAssertNotEqual(identifier2, DIdentifierInvalid);
  XCTAssertEqual(
      identifier1,
      identifier2,
      @"Default identifier mapping is not commutative.");
}

#pragma mark - DIdentifierComponentMappingSchemeRandom

- (void)testMap_DIdentifierComponentMappingSchemeRandom {
  const DIdentifier instanceID = DIdentifierCreate();
  const DIdentifier componentID = DIdentifierCreate();

  // Map instance identifier to identifier in component
  DIdentifier identifierInInstance = DIdentifierCreate();
  DIdentifier identifierInComponent = DIdentifierComponentMapFromInstance(
      instanceID,
      componentID,
      identifierInInstance,
      DIdentifierComponentMappingScheme::random);
  XCTAssertNotEqual(
      identifierInComponent,
      identifierInInstance,
      @"Identifier in component and instance should not be equal after mapping.");

  // Map component identifier to instance identifier
  identifierInComponent = DIdentifierCreate();
  identifierInInstance = DIdentifierComponentMapToInstance(
      instanceID,
      componentID,
      identifierInComponent,
      DIdentifierComponentMappingScheme::random);
  XCTAssertNotEqual(
      identifierInComponent,
      identifierInInstance,
      @"Identifier in component and instance should not be equal after mapping.");

  DIdentifier componentIDItselfRemapped = DIdentifierComponentMapToInstance(
      instanceID,
      componentID,
      componentID,
      DIdentifierComponentMappingScheme::random);
  XCTAssertEqual(
      instanceID,
      componentIDItselfRemapped,
      @"When the ID of the component itself is remapped it should be the ID of the instance.");

  DIdentifier instanceIDItselfRemapped = DIdentifierComponentMapFromInstance(
      instanceID,
      componentID,
      instanceID,
      DIdentifierComponentMappingScheme::random);
  XCTAssertEqual(
      componentID,
      instanceIDItselfRemapped,
      @"When the ID of the instance itself is remapped it should be the ID of the component.");

  // Only the random scheme supports this, but passing in 0 should always create
  // a new ID. Even if the componentID is unknown and is also 0
  DIdentifier zeroRemapped = DIdentifierComponentMapToInstance(
      instanceID, 0, 0, DIdentifierComponentMappingScheme::random);
  // It is hard to tell if it is random, but we can check that it isn't any of
  // these known values
  bool equalsAnythingKnown = (zeroRemapped == instanceID) ||
      (zeroRemapped == 0) || (zeroRemapped == componentID);
  XCTAssert(!equalsAnythingKnown, "Remapping 0 should produce a new random ID");
}

- (void)testInfer_DIdentifierComponentMappingSchemeRandom {
  const DIdentifier instanceID = DIdentifierCreate();
  const DIdentifier identifierInInstance = DIdentifierCreate();
  const DIdentifier identifierInComponent = DIdentifierCreate();

  const DIdentifierComponentMappingScheme scheme =
      DIdentifierComponentMappingInferScheme(
          instanceID, identifierInInstance, identifierInComponent);
  XCTAssertEqual(DIdentifierComponentMappingScheme::random, scheme);
}

#pragma mark - DIdentifierComponentMappingSchemeXOR

- (void)testInfer_DIdentifierComponentMappingSchemeXOR {
  const DIdentifier instanceID = DIdentifierCreate();
  DIdentifier identifierInInstance = DIdentifierCreate();
  DIdentifier identifierInComponent = instanceID ^ identifierInInstance;

  DIdentifierComponentMappingScheme scheme =
      DIdentifierComponentMappingInferScheme(
          instanceID, identifierInInstance, identifierInComponent);
  XCTAssertEqual(DIdentifierComponentMappingScheme::XOR, scheme);

  identifierInComponent = DIdentifierCreate();
  identifierInInstance = instanceID ^ identifierInComponent;

  scheme = DIdentifierComponentMappingInferScheme(
      instanceID, identifierInInstance, identifierInComponent);
  XCTAssertEqual(DIdentifierComponentMappingScheme::XOR, scheme);
}

- (void)testMap_DIdentifierComponentMappingSchemeXOR {
  const DIdentifier instanceID = DIdentifierCreate();
  const DIdentifier componentID = DIdentifierCreate();

  // Map instance identifier to identifier in component
  DIdentifier identifierInInstance = DIdentifierCreate();
  DIdentifier identifierInComponent = DIdentifierComponentMapFromInstance(
      instanceID,
      componentID,
      identifierInInstance,
      DIdentifierComponentMappingScheme::XOR);
  XCTAssertNotEqual(
      identifierInComponent,
      identifierInInstance,
      @"Identifier in component and instance should not be equal after mapping.");
  XCTAssertEqual(
      identifierInComponent,
      instanceID ^ identifierInInstance,
      @"Identifier in component is not expected XOR of instance identifier and identifier in instance.");
  XCTAssertEqual(
      identifierInInstance,
      DIdentifierComponentMapToInstance(
          instanceID,
          componentID,
          identifierInComponent,
          DIdentifierComponentMappingScheme::XOR),
      @"Identifier in component is not reversible to identifier in instance.");

  // Map component identifier to instance identifier
  identifierInComponent = DIdentifierCreate();
  identifierInInstance = DIdentifierComponentMapToInstance(
      instanceID,
      componentID,
      identifierInComponent,
      DIdentifierComponentMappingScheme::XOR);
  XCTAssertNotEqual(
      identifierInComponent,
      identifierInInstance,
      @"Identifier in component and instance should not be equal after mapping.");
  XCTAssertEqual(
      identifierInInstance,
      instanceID ^ identifierInComponent,
      @"Identifier in instance is not expected XOR of instance identifier and identifier in component.");
  XCTAssertEqual(
      identifierInComponent,
      DIdentifierComponentMapFromInstance(
          instanceID,
          componentID,
          identifierInInstance,
          DIdentifierComponentMappingScheme::XOR),
      @"Identifier in instance is not reversible to identifier in component.");

  DIdentifier componentIDItselfRemapped = DIdentifierComponentMapToInstance(
      instanceID,
      componentID,
      componentID,
      DIdentifierComponentMappingScheme::XOR);
  XCTAssertEqual(
      instanceID,
      componentIDItselfRemapped,
      @"When the ID of the component itself is remapped it should be the ID of the instance.");

  DIdentifier instanceIDItselfRemapped = DIdentifierComponentMapFromInstance(
      instanceID,
      componentID,
      instanceID,
      DIdentifierComponentMappingScheme::XOR);
  XCTAssertEqual(
      componentID,
      instanceIDItselfRemapped,
      @"When the ID of the instance itself is remapped it should be the ID of the component.");
}

- (void)testCommutative_DIdentifierComponentMappingSchemeXOR {
  DIdentifier identifier1 = DIdentifierInvalid;
  DIdentifier identifier2 = DIdentifierInvalid;
  std::tie(identifier1, identifier2) =
      _generateCommutativeIdentifiersUsingScheme(
          DIdentifierComponentMappingScheme::XOR);

  XCTAssertNotEqual(identifier1, DIdentifierInvalid);
  XCTAssertNotEqual(identifier2, DIdentifierInvalid);
  XCTAssertEqual(
      identifier1, identifier2, @"XOR identifier mapping is not commutative.");
}

@end
