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

#import <XCTest/XCTest.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DComponentReference.h>
#import <Model/DComponentReference+CustomSources.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Prototype.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Utils.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/ComponentReference.h>

@interface DComponentReferenceTests : XCTestCase
@end

@implementation DComponentReferenceTests

#pragma mark - DComponentReference

- (void)test_DComponentReference
{
  auto *const mainUUID = [DComponentReferenceMainUUID generate];
  auto *const sourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const versionUUID = [DComponentReferenceVersionUUID generate];
  auto *const legacyPrototype = @"foo.bar";
  auto *const componentReference = [[DComponentReference alloc] initWithMainUUID:mainUUID
                                                                      sourceUUID:sourceUUID
                                                                     versionUUID:versionUUID
                                                                 legacyPrototype:legacyPrototype];

  XCTAssertEqualObjects(mainUUID, componentReference.mainUUID);
  XCTAssertEqualObjects(sourceUUID, componentReference.sourceUUID);
  XCTAssertEqualObjects(versionUUID, componentReference.versionUUID);
  XCTAssertEqualObjects(legacyPrototype, componentReference.legacyPrototype);

  // Confirm not empty
  XCTAssertFalse(componentReference.mainUUID.isEmpty);
  XCTAssertFalse(componentReference.sourceUUID.isEmpty);
  XCTAssertFalse(componentReference.versionUUID.isEmpty);
  XCTAssertFalse(componentReference.legacyPrototype.length == 0);
  XCTAssertFalse(componentReference.isEmpty);
}

- (void)test_DComponentReference_appearsToBeUUID
{
  NSString *const uuidString1 = @"eadb50f6-0728-4188-a82b-2c3e3e955033"; // lowercase letters
  XCTAssertTrue([DComponentReference appearsToBeUUID:uuidString1]);
  NSString *const uuidString2 = @"BCD0A5CA-1BD0-4002-83CF-20838BD5BBB0"; // uppercase letters
  XCTAssertTrue([DComponentReference appearsToBeUUID:uuidString2]);
  NSString *const notUuidString = @"This-is-not-a-UUID!";
  XCTAssertFalse([DComponentReference appearsToBeUUID:notUuidString]);
}

- (void)test_DComponentReference_empty
{
  auto *const componentReference = [DComponentReference emptyBecauseNotAComponent];
  XCTAssertTrue(componentReference.mainUUID.isEmpty);
  XCTAssertTrue(componentReference.sourceUUID.isEmpty);
  XCTAssertTrue(componentReference.versionUUID.isEmpty);
  XCTAssertTrue(componentReference.legacyPrototype.length == 0);
  XCTAssertTrue(componentReference.isEmpty);
}

- (void)test_DComponentReference_classifications
{
  auto *const documentComponentMain =
    [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                       sourceUUID:[DComponentReferenceSourceUUID empty]
                                      versionUUID:[DComponentReferenceVersionUUID generate]
                                  legacyPrototype:nil];
  XCTAssertTrue(documentComponentMain.isDocumentComponentMain);
  XCTAssertFalse(documentComponentMain.isDocumentComponentInstance);
  XCTAssertFalse(documentComponentMain.isExternalComponent);

  {
    auto *const documentComponentInstance = [documentComponentMain componentReferenceForInstanceOfMain];
    XCTAssertNotEqualObjects(documentComponentMain, documentComponentInstance);
    XCTAssertEqualObjects(documentComponentInstance.mainUUID, documentComponentMain.mainUUID);
    XCTAssertEqualObjects(documentComponentInstance.sourceUUID, [DComponentReferenceSourceUUID empty]);
    XCTAssertEqualObjects(documentComponentInstance.versionUUID, [DComponentReferenceVersionUUID empty]);
    XCTAssertTrue([documentComponentInstance isInstanceForDocumentComponentMain:documentComponentMain]);
  }

  auto *const documentComponentInstance =
    [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                       sourceUUID:[DComponentReferenceSourceUUID empty]
                                      versionUUID:[DComponentReferenceVersionUUID empty]
                                  legacyPrototype:nil];
  XCTAssertFalse(documentComponentInstance.isDocumentComponentMain);
  XCTAssertTrue(documentComponentInstance.isDocumentComponentInstance);
  XCTAssertFalse(documentComponentInstance.isExternalComponent);
  XCTAssertFalse([documentComponentInstance isInstanceForDocumentComponentMain:documentComponentMain]);

  auto *const externalComponent =
    [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                       sourceUUID:[DComponentReferenceSourceUUID generate]
                                      versionUUID:[DComponentReferenceVersionUUID generate]
                                  legacyPrototype:nil];
  XCTAssertFalse(externalComponent.isDocumentComponentMain);
  XCTAssertFalse(externalComponent.isDocumentComponentInstance);
  XCTAssertTrue(externalComponent.isExternalComponent);
  XCTAssertFalse([externalComponent isInstanceForDocumentComponentMain:documentComponentMain]);

  auto *const externalComponentInstance = [externalComponent componentReferenceForInstanceOfMain];
  XCTAssertEqualObjects(externalComponent, externalComponentInstance);
  XCTAssertFalse([externalComponentInstance isInstanceForDocumentComponentMain:documentComponentMain]);
}

- (void)test_DComponentReference_withMainUUID
{
  auto *const mainUUID = [DComponentReferenceMainUUID generate];
  auto *const componentReference = [[DComponentReference emptyBecauseNotAComponent] withMainUUID:mainUUID];
  XCTAssertEqualObjects(mainUUID, componentReference.mainUUID);
  XCTAssertNotEqualObjects(mainUUID, componentReference.sourceUUID);
  XCTAssertNotEqualObjects(mainUUID, componentReference.versionUUID);
}

- (void)test_DComponentReference_withSourceUUID
{
  auto *const sourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const componentReference = [[DComponentReference emptyBecauseNotAComponent] withSourceUUID:sourceUUID];
  XCTAssertNotEqualObjects(sourceUUID, componentReference.mainUUID);
  XCTAssertEqualObjects(sourceUUID, componentReference.sourceUUID);
  XCTAssertNotEqualObjects(sourceUUID, componentReference.versionUUID);
}

- (void)test_DComponentReference_withVersionUUID
{
  auto *const versionUUID = [DComponentReferenceVersionUUID generate];
  auto *const componentReference = [[DComponentReference emptyBecauseNotAComponent] withVersionUUID:versionUUID];
  XCTAssertNotEqualObjects(versionUUID, componentReference.mainUUID);
  XCTAssertNotEqualObjects(versionUUID, componentReference.sourceUUID);
  XCTAssertEqualObjects(versionUUID, componentReference.versionUUID);
}

- (void)test_DComponentReference_withLegacyPrototype
{
  auto *const legacyPrototype = @"foo.bar";
  auto *componentReference = [[DComponentReference emptyBecauseNotAComponent] withLegacyPrototype:legacyPrototype];
  XCTAssertNotNil(componentReference.legacyPrototype);
  XCTAssertEqualObjects(legacyPrototype, componentReference.legacyPrototype);

  componentReference = [[DComponentReference emptyBecauseNotAComponent] withLegacyPrototype:nil];
  XCTAssertNil(componentReference.legacyPrototype);
}

- (void)test_DComponentReference_toComponentReference
{
  using diamond::fromNSString;
  using diamond::engine::ComponentReference;
  auto *const mainUUID = [DComponentReferenceMainUUID generate];
  auto *const sourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const versionUUID = [DComponentReferenceVersionUUID generate];
  auto *const legacyPrototype = @"foo.bar";
  auto *const dComponentReference = [[DComponentReference alloc] initWithMainUUID:mainUUID
                                                                       sourceUUID:sourceUUID
                                                                      versionUUID:versionUUID
                                                                  legacyPrototype:legacyPrototype];

  auto const componentReference = [dComponentReference toComponentReference];
  XCTAssertEqual(fromNSString(mainUUID.UUID), static_cast<const std::string &>(componentReference.mainUUID()));
  XCTAssertEqual(fromNSString(sourceUUID.UUID), static_cast<const std::string &>(componentReference.sourceUUID()));
  XCTAssertEqual(fromNSString(versionUUID.UUID), static_cast<const std::string &>(componentReference.versionUUID()));
  XCTAssertEqual(fromNSString(legacyPrototype), componentReference.legacyPrototype());
}

- (void)test_DComponentReference_fromComponentReference
{
  using diamond::toNSString;
  using diamond::engine::ComponentReference;
  auto const mainUUID = ComponentReference::MainUUID::generate();
  auto const sourceUUID = ComponentReference::SourceUUID::generate();
  auto const versionUUID = ComponentReference::VersionUUID::generate();
  const auto *const legacyProtype = "foo.bar";
  auto const componentReference = ComponentReference(mainUUID, sourceUUID, versionUUID, legacyProtype);

  auto const dComponentReference = [DComponentReference fromComponentReference:componentReference];
  XCTAssertEqualObjects(toNSString(static_cast<const std::string &>(mainUUID)), dComponentReference.mainUUID.UUID);
  XCTAssertEqualObjects(toNSString(static_cast<const std::string &>(sourceUUID)), dComponentReference.sourceUUID.UUID);
  XCTAssertEqualObjects(toNSString(static_cast<const std::string &>(versionUUID)),
                        dComponentReference.versionUUID.UUID);
  XCTAssertEqualObjects(toNSString(legacyProtype), dComponentReference.legacyPrototype);
}

- (void)test_DComponentReference_toFromDictionaryRepresentation
{
  auto *componentReference = [DComponentReference emptyBecauseNotAComponent];
  auto *json = [componentReference toDictionaryRepresentation];
  XCTAssertNil(json, @"Empty component reference should have no JSON representation.");

  auto *const mainUUID = [DComponentReferenceMainUUID generate];
  auto *const sourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const versionUUID = [DComponentReferenceVersionUUID generate];
  auto *const legacyPrototype = @"foo.bar";
  componentReference = [[DComponentReference alloc] initWithMainUUID:mainUUID
                                                          sourceUUID:sourceUUID
                                                         versionUUID:versionUUID
                                                     legacyPrototype:legacyPrototype];

  json = [componentReference toDictionaryRepresentation];
  XCTAssertEqual(json.count, 4, @"All four properties should be encoded.");
  XCTAssertEqualObjects(mainUUID.UUID, DESafeString(json[kDComponentReferenceJSONKeyMainUUID]));
  XCTAssertEqualObjects(sourceUUID.UUID, DESafeString(json[kDComponentReferenceJSONKeySourceUUID]));
  XCTAssertEqualObjects(versionUUID.UUID, DESafeString(json[kDComponentReferenceJSONKeyVersionUUID]));
  XCTAssertEqualObjects(legacyPrototype, DESafeString(json[kDComponentReferenceJSONKeyLegacyPrototype]));

  componentReference = [DComponentReference fromDictionaryRepresentation:json];
  XCTAssertEqualObjects(mainUUID, componentReference.mainUUID);
  XCTAssertEqualObjects(sourceUUID, componentReference.sourceUUID);
  XCTAssertEqualObjects(versionUUID, componentReference.versionUUID);
  XCTAssertEqualObjects(legacyPrototype, componentReference.legacyPrototype);

  // With a null legacy Prototype
  componentReference = [[DComponentReference alloc] initWithMainUUID:mainUUID
                                                          sourceUUID:sourceUUID
                                                         versionUUID:versionUUID
                                                     legacyPrototype:nil];
  json = [componentReference toDictionaryRepresentation];
  XCTAssertEqual(json.count, 3, @"Only three of four properties should be encoded. Should not have legacyPrototype.");
  XCTAssertNil(DESafeString(json[kDComponentReferenceJSONKeyLegacyPrototype]));
}

#pragma mark - DComponentReferenceMainUUID

- (void)test_DComponentReferenceMainUUID_empty
{
  auto *const mainUUID = [DComponentReferenceMainUUID empty];
  XCTAssertTrue(mainUUID.UUID.length == 0);
}

- (void)test_DComponentReferenceMainUUID_generate
{
  auto *const aMainUUID = [DComponentReferenceMainUUID generate];
  auto *const bMainUUID = [DComponentReferenceMainUUID generate];
  XCTAssertTrue(aMainUUID.UUID.length > 0);
  XCTAssertTrue(bMainUUID.UUID.length > 0);
  XCTAssertNotEqualObjects(aMainUUID, bMainUUID);
}

- (void)test_DComponentReferenceMainUUID_newWithUUID
{
  auto *const aMainUUID = [DComponentReferenceMainUUID generate];
  auto *const bMainUUID = [DComponentReferenceMainUUID newWithUUID:aMainUUID.UUID];
  XCTAssertTrue(aMainUUID.UUID.length > 0);
  XCTAssertTrue(bMainUUID.UUID.length > 0);
  XCTAssertEqualObjects(aMainUUID, bMainUUID);
}

#pragma mark - DComponentReferenceSourceUUID

- (void)test_DComponentReferenceSourceUUID_empty
{
  auto *const SourceUUID = [DComponentReferenceSourceUUID empty];
  XCTAssertTrue(SourceUUID.UUID.length == 0);
}

- (void)test_DComponentReferenceSourceUUID_generate
{
  auto *const aSourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const bSourceUUID = [DComponentReferenceSourceUUID generate];
  XCTAssertTrue(aSourceUUID.UUID.length > 0);
  XCTAssertTrue(bSourceUUID.UUID.length > 0);
  XCTAssertNotEqualObjects(aSourceUUID, bSourceUUID);
}

- (void)test_DComponentReferenceSourceUUID_newWithUUID
{
  auto *const aSourceUUID = [DComponentReferenceSourceUUID generate];
  auto *const bSourceUUID = [DComponentReferenceSourceUUID newWithUUID:aSourceUUID.UUID];
  XCTAssertTrue(aSourceUUID.UUID.length > 0);
  XCTAssertTrue(bSourceUUID.UUID.length > 0);
  XCTAssertEqualObjects(aSourceUUID, bSourceUUID);
}

#pragma mark - DComponentReferenceVersionUUID

- (void)test_DComponentReferenceVersionUUID_empty
{
  auto *const VersionUUID = [DComponentReferenceVersionUUID empty];
  XCTAssertTrue(VersionUUID.UUID.length == 0);
}

- (void)test_DComponentReferenceVersionUUID_generate
{
  auto *const aVersionUUID = [DComponentReferenceVersionUUID generate];
  auto *const bVersionUUID = [DComponentReferenceVersionUUID generate];
  XCTAssertTrue(aVersionUUID.UUID.length > 0);
  XCTAssertTrue(bVersionUUID.UUID.length > 0);
  XCTAssertNotEqualObjects(aVersionUUID, bVersionUUID);
}

- (void)test_DComponentReferenceVersionUUID_newWithUUID
{
  auto *const aVersionUUID = [DComponentReferenceVersionUUID generate];
  auto *const bVersionUUID = [DComponentReferenceVersionUUID newWithUUID:aVersionUUID.UUID];
  XCTAssertTrue(aVersionUUID.UUID.length > 0);
  XCTAssertTrue(bVersionUUID.UUID.length > 0);
  XCTAssertEqualObjects(aVersionUUID, bVersionUUID);
}

#pragma mark - Upgrades
// Returns an empty component reference
static DComponentReference *_emptyCR(void)
{
  return [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID empty]
                                            sourceUUID:[DComponentReferenceSourceUUID empty]
                                           versionUUID:[DComponentReferenceVersionUUID empty]
                                       legacyPrototype:nil];
};

// Returns an external component, optionally can take in the items to use.
static DComponentReference *_externalCR(DComponentReferenceMainUUID *const mainUUID = nil,
                                        DComponentReferenceSourceUUID *const sourceUUID = nil,
                                        DComponentReferenceVersionUUID *const versionUUID = nil,
                                        NSString *const legacyPrototype = nil)
{
  return [[DComponentReference alloc] initWithMainUUID:mainUUID ?: [DComponentReferenceMainUUID generate]
                                            sourceUUID:sourceUUID ?: [DComponentReferenceSourceUUID generate]
                                           versionUUID:versionUUID ?: [DComponentReferenceVersionUUID generate]
                                       legacyPrototype:legacyPrototype];
};

// Returns an external component that has been migrated.
static DComponentReference *_migratedExternalCR(NSString *const legacyPrototype = nil)
{
  return [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                            sourceUUID:DComponentReferenceMigratedExternalComponentSourceUUID()
                                           versionUUID:[DComponentReferenceVersionUUID generate]
                                       legacyPrototype:legacyPrototype ?: @"com.diamond.tests.legacyPrototype"];
}

- (void)test_DComponentReference_shouldUpgradeToOtherComponentReference
{
  {
    // If both are empty, we cannot reason about it, so return std::nullopt.
    const auto a = _emptyCR();
    const auto b = _emptyCR();
    const auto actual = [a shouldUpgradeToOtherComponentReference:b];
    const std::optional<BOOL> expected = std::nullopt;
    XCTAssertEqual(actual, expected);
  }

  {
    // If one is empty but the other is an external component reference,
    // we cannot reason about it, so return std::nullopt.
    const auto a = _emptyCR();
    const auto b = _externalCR();
    {
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = std::nullopt;
      XCTAssertEqual(actual, expected);
    }
    {
      const auto actual = [b shouldUpgradeToOtherComponentReference:a];
      const std::optional<BOOL> expected = std::nullopt;
      XCTAssertEqual(actual, expected);
    }
  }

  {
    // If the document one has been migrated and the library is empty, then we don't
    // know if we can use it regardless of the other one, so we will return std::nullopt;
    const auto a = _migratedExternalCR();
    const auto b = _emptyCR();
    const auto actual = [a shouldUpgradeToOtherComponentReference:b];
    const std::optional<BOOL> expected = std::nullopt;
    XCTAssertEqual(actual, expected);
  }

  {
    // If the document one has been migrated and the library is an external component,
    // then we know to use it if the legacy prototypes match and do not know otherwise.
    auto *const aLegacyPrototype = @"legacy.prototype.a";
    auto *const bLegacyPrototype = @"legacy.prototype.b";
    const auto a = _migratedExternalCR(aLegacyPrototype);

    {
      const auto b = _externalCR(nil, nil, nil, bLegacyPrototype);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = std::nullopt;
      XCTAssertEqual(actual, expected);
    }
    {
      const auto b = _externalCR(nil, nil, nil, aLegacyPrototype);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = YES;
      XCTAssertEqual(actual, expected);
    }
  }

  {
    // If two different external components, then we know you should not upgrade.
    const auto aMainUUID = [DComponentReferenceMainUUID generate];
    const auto bMainUUID = [DComponentReferenceMainUUID generate];
    const auto aSourceUUID = [DComponentReferenceSourceUUID generate];
    const auto bSourceUUID = [DComponentReferenceSourceUUID generate];
    {
      // Same mainUUID, different sourceUUID
      const auto a = _externalCR(aMainUUID, aSourceUUID);
      const auto b = _externalCR(aMainUUID, bSourceUUID);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = NO;
      XCTAssertEqual(actual, expected);
    }
    {
      // Different mainUUID, same sourceUUID
      const auto a = _externalCR(aMainUUID, aSourceUUID);
      const auto b = _externalCR(bMainUUID, aSourceUUID);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = NO;
      XCTAssertEqual(actual, expected);
    }
    {
      // Different mainUUID, different sourceUUID
      const auto a = _externalCR(aMainUUID, aSourceUUID);
      const auto b = _externalCR(bMainUUID, bSourceUUID);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = NO;
      XCTAssertEqual(actual, expected);
    }
  }

  {
    // If two same external components, then return YES/NO based on version.
    const auto mainUUID = [DComponentReferenceMainUUID generate];
    const auto sourceUUID = [DComponentReferenceSourceUUID generate];
    const auto aVersionUUID = [DComponentReferenceVersionUUID generate];
    const auto bVersionUUID = [DComponentReferenceVersionUUID generate];
    {
      // Same mainUUID, same sourceUUID, different versionUUID
      const auto a = _externalCR(mainUUID, sourceUUID, aVersionUUID);
      const auto b = _externalCR(mainUUID, sourceUUID, bVersionUUID);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = YES;
      XCTAssertEqual(actual, expected);
    }
    {
      // Same mainUUID, same sourceUUID, same versionUUID
      const auto a = _externalCR(mainUUID, sourceUUID, aVersionUUID);
      const auto b = _externalCR(mainUUID, sourceUUID, aVersionUUID);
      const auto actual = [a shouldUpgradeToOtherComponentReference:b];
      const std::optional<BOOL> expected = NO;
      XCTAssertEqual(actual, expected);
    }
  }
}

@end
