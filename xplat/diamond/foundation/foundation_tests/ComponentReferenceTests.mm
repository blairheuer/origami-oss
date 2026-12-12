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

#import <diamond/foundation/ComponentReference.h>

using namespace diamond::engine;

@interface ComponentReferenceTests : XCTestCase
@end

@implementation ComponentReferenceTests

- (void)testMainUUID {
  const auto uuid1 = ComponentReference::MainUUID::generate();
  const auto uuid2 = ComponentReference::MainUUID::generate();
  XCTAssert(std::string(uuid1).length() > 0);
  XCTAssert(std::string(uuid2).length() > 0);
  XCTAssertNotEqual(uuid1, uuid2);
}

- (void)testSourceUUID {
  const auto uuid1 = ComponentReference::SourceUUID::generate();
  const auto uuid2 = ComponentReference::SourceUUID::generate();
  XCTAssert(std::string(uuid1).length() > 0);
  XCTAssert(std::string(uuid2).length() > 0);
  XCTAssertNotEqual(uuid1, uuid2);
}

- (void)testVersionUUID {
  const auto uuid1 = ComponentReference::VersionUUID::generate();
  const auto uuid2 = ComponentReference::VersionUUID::generate();
  XCTAssert(std::string(uuid1).length() > 0);
  XCTAssert(std::string(uuid2).length() > 0);
  XCTAssertNotEqual(uuid1, uuid2);
}

- (void)testComponentReferenceAccessors {
  const auto mainUUID = ComponentReference::MainUUID::generate();
  const auto sourceUUID = ComponentReference::SourceUUID::generate();
  const auto versionUUID = ComponentReference::VersionUUID::generate();
  const auto legacyPrototype = "foo.bar";

  auto reference =
      ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
  XCTAssertEqual(reference.mainUUID(), mainUUID);
  XCTAssertEqual(reference.sourceUUID(), sourceUUID);
  XCTAssertEqual(reference.versionUUID(), versionUUID);
  XCTAssertEqual(reference.legacyPrototype(), legacyPrototype);
}

- (void)testComponentReferenceEquality {
  const auto mainUUID = ComponentReference::MainUUID::generate();
  const auto sourceUUID = ComponentReference::SourceUUID::generate();
  const auto versionUUID = ComponentReference::VersionUUID::generate();
  const auto legacyPrototype = "foo.bar";

  {
    // Test equal
    const auto reference1 =
        ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
    const auto reference2 =
        ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
    XCTAssertEqual(reference1, reference2);
  }

  {
    // Test not equal when different mains.
    const auto otherMainUUID = ComponentReference::MainUUID::generate();
    const auto reference1 =
        ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
    const auto reference2 = ComponentReference(
        otherMainUUID, sourceUUID, versionUUID, legacyPrototype);
    XCTAssertNotEqual(reference1, reference2);
  }

  {
    // Test not equal when different sources.
    const auto otherSourceUUID = ComponentReference::SourceUUID::generate();
    const auto reference1 =
        ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
    const auto reference2 = ComponentReference(
        mainUUID, otherSourceUUID, versionUUID, legacyPrototype);
    XCTAssertNotEqual(reference1, reference2);
  }

  {
    // Test not equal when different versions.
    const auto otherVersionUUID = ComponentReference::VersionUUID::generate();
    const auto reference1 =
        ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
    const auto reference2 = ComponentReference(
        mainUUID, sourceUUID, otherVersionUUID, legacyPrototype);
    XCTAssertNotEqual(reference1, reference2);
  }

  {
    // Test not equal when different legacy prototypes.
    const auto otherLegacyPrototype = "foo.baz";
    const auto reference1 =
        ComponentReference(mainUUID, sourceUUID, versionUUID, legacyPrototype);
    const auto reference2 = ComponentReference(
        mainUUID, sourceUUID, versionUUID, otherLegacyPrototype);
    XCTAssertNotEqual(reference1, reference2);
  }
}

- (void)testComponentReferenceClassifications {
  const auto emptyMainUUID = ComponentReference::MainUUID::empty();
  const auto emptySourceUUID = ComponentReference::SourceUUID::empty();
  const auto emptyVersionUUID = ComponentReference::VersionUUID::empty();
  const auto emptyLegacyPrototype = "";

  const auto validMainUUID = ComponentReference::MainUUID::generate();
  const auto validSourceUUID = ComponentReference::SourceUUID::generate();
  const auto validVersionUUID = ComponentReference::VersionUUID::generate();
  const auto validLegacyPrototype = "foo.bar";

  // isEmpty
  {
    XCTAssertTrue(ComponentReference(
                      emptyMainUUID,
                      emptySourceUUID,
                      emptyVersionUUID,
                      emptyLegacyPrototype)
                      .isEmpty());
    XCTAssertTrue(ComponentReference::empty().isEmpty());
    XCTAssertFalse(ComponentReference(
                       validMainUUID,
                       emptySourceUUID,
                       emptyVersionUUID,
                       emptyLegacyPrototype)
                       .isEmpty());
    XCTAssertFalse(ComponentReference(
                       emptyMainUUID,
                       validSourceUUID,
                       emptyVersionUUID,
                       emptyLegacyPrototype)
                       .isEmpty());
    XCTAssertFalse(ComponentReference(
                       emptyMainUUID,
                       emptySourceUUID,
                       validVersionUUID,
                       emptyLegacyPrototype)
                       .isEmpty());
    XCTAssertFalse(ComponentReference(
                       emptyMainUUID,
                       emptySourceUUID,
                       emptyVersionUUID,
                       validLegacyPrototype)
                       .isEmpty());
  }

  // isValidComponentMainReference
  {
    XCTAssertTrue(ComponentReference(
                      validMainUUID,
                      emptySourceUUID,
                      emptyVersionUUID,
                      emptyLegacyPrototype)
                      .isValidComponentMainReference());
    XCTAssertFalse(ComponentReference(
                       emptyMainUUID,
                       emptySourceUUID,
                       emptyVersionUUID,
                       emptyLegacyPrototype)
                       .isValidComponentMainReference());
  }

  const auto crDocumentMain = ComponentReference(
      validMainUUID, emptySourceUUID, validVersionUUID, emptyLegacyPrototype);
  const auto crDocumentInstance = ComponentReference(
      validMainUUID, emptySourceUUID, emptyVersionUUID, emptyLegacyPrototype);
  const auto crExternalMain = ComponentReference(
      validMainUUID, validSourceUUID, validVersionUUID, emptyLegacyPrototype);
  const auto crExternalInstance = ComponentReference(
      validMainUUID, validSourceUUID, validVersionUUID, emptyLegacyPrototype);

  // isDocumentComponentMain
  XCTAssertTrue(crDocumentMain.isDocumentComponentMain());
  XCTAssertFalse(crDocumentInstance.isDocumentComponentMain());
  XCTAssertFalse(crExternalMain.isDocumentComponentMain());
  XCTAssertFalse(crExternalInstance.isDocumentComponentMain());

  // isDocumentComponentInstance
  XCTAssertFalse(crDocumentMain.isDocumentComponentInstance());
  XCTAssertTrue(crDocumentInstance.isDocumentComponentInstance());
  XCTAssertFalse(crExternalMain.isDocumentComponentInstance());
  XCTAssertFalse(crExternalInstance.isDocumentComponentInstance());

  // isInstanceForDocumentComponentMain
  XCTAssertFalse(
      crDocumentMain.isInstanceForDocumentComponentMain(crDocumentMain));
  XCTAssertFalse(
      crDocumentMain.isInstanceForDocumentComponentMain(crDocumentInstance));
  XCTAssertFalse(
      crDocumentMain.isInstanceForDocumentComponentMain(crExternalMain));
  XCTAssertFalse(
      crDocumentMain.isInstanceForDocumentComponentMain(crExternalInstance));
  XCTAssertFalse(crDocumentInstance.isInstanceForDocumentComponentMain(
      crDocumentInstance));
  XCTAssertTrue(
      crDocumentInstance.isInstanceForDocumentComponentMain(crDocumentMain));
  XCTAssertFalse(
      crDocumentInstance.isInstanceForDocumentComponentMain(crExternalMain));
  XCTAssertFalse(crDocumentInstance.isInstanceForDocumentComponentMain(
      crExternalInstance));
  XCTAssertFalse(
      crExternalMain.isInstanceForDocumentComponentMain(crDocumentMain));
  XCTAssertFalse(
      crExternalMain.isInstanceForDocumentComponentMain(crDocumentInstance));
  XCTAssertFalse(
      crExternalMain.isInstanceForDocumentComponentMain(crExternalMain));
  XCTAssertFalse(
      crExternalMain.isInstanceForDocumentComponentMain(crExternalInstance));
  XCTAssertFalse(
      crExternalInstance.isInstanceForDocumentComponentMain(crDocumentMain));
  XCTAssertFalse(crExternalInstance.isInstanceForDocumentComponentMain(
      crDocumentInstance));
  XCTAssertFalse(
      crExternalInstance.isInstanceForDocumentComponentMain(crExternalMain));
  XCTAssertFalse(crExternalInstance.isInstanceForDocumentComponentMain(
      crExternalInstance));

  // isExternalComponent
  XCTAssertFalse(crDocumentMain.isExternalComponent());
  XCTAssertFalse(crDocumentInstance.isExternalComponent());
  XCTAssertTrue(crExternalMain.isExternalComponent());
  XCTAssertTrue(crExternalInstance.isExternalComponent());

  // isInstanceForExternalComponentMain
  XCTAssertFalse(
      crDocumentMain.isInstanceForExternalComponentMain(crDocumentMain));
  XCTAssertFalse(
      crDocumentMain.isInstanceForExternalComponentMain(crDocumentInstance));
  XCTAssertFalse(
      crDocumentMain.isInstanceForExternalComponentMain(crExternalMain));
  XCTAssertFalse(
      crDocumentMain.isInstanceForExternalComponentMain(crExternalInstance));
  XCTAssertFalse(crDocumentInstance.isInstanceForExternalComponentMain(
      crDocumentInstance));
  XCTAssertFalse(
      crDocumentInstance.isInstanceForExternalComponentMain(crDocumentMain));
  XCTAssertFalse(
      crDocumentInstance.isInstanceForExternalComponentMain(crExternalMain));
  XCTAssertFalse(crDocumentInstance.isInstanceForExternalComponentMain(
      crExternalInstance));
  XCTAssertFalse(
      crExternalMain.isInstanceForExternalComponentMain(crDocumentMain));
  XCTAssertFalse(
      crExternalMain.isInstanceForExternalComponentMain(crDocumentInstance));
  XCTAssertTrue(crExternalMain.isInstanceForExternalComponentMain(
      crExternalMain)); // Technically not true, but unable to tell.
  XCTAssertTrue(crExternalMain.isInstanceForExternalComponentMain(
      crExternalInstance)); // Technically not true, but unable to tell.
  XCTAssertFalse(
      crExternalInstance.isInstanceForExternalComponentMain(crDocumentMain));
  XCTAssertFalse(crExternalInstance.isInstanceForExternalComponentMain(
      crDocumentInstance));
  XCTAssertTrue(
      crExternalInstance.isInstanceForExternalComponentMain(crExternalMain));
  XCTAssertTrue(crExternalInstance.isInstanceForExternalComponentMain(
      crExternalInstance)); // Technically not true, but unable to tell.

  // Test isSameExternalComponentMain
  {
    const auto crExternalMainDifferentMain = ComponentReference(
        ComponentReference::MainUUID::generate(),
        validSourceUUID,
        validVersionUUID,
        emptyLegacyPrototype);
    XCTAssertFalse(crExternalMain.isSameExternalComponentMain(
        crExternalMainDifferentMain));
  }
  {
    const auto crExternalMainDifferentSource = ComponentReference(
        validMainUUID,
        ComponentReference::SourceUUID::generate(),
        validVersionUUID,
        emptyLegacyPrototype);
    XCTAssertFalse(crExternalMain.isSameExternalComponentMain(
        crExternalMainDifferentSource));
  }
  {
    const auto crExternalMainDifferentVersion = ComponentReference(
        validMainUUID,
        validSourceUUID,
        ComponentReference::VersionUUID::generate(),
        emptyLegacyPrototype);
    XCTAssertTrue(crExternalMain.isSameExternalComponentMain(
        crExternalMainDifferentVersion));
  }
}

@end
