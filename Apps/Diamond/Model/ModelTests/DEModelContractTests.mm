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

#import <Model/DComponentReference.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEComponentAndValues+Unlinking.h>
#import <Model/DEComponentUnlinkInfo.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEFileMetadata.h>
#import <Model/DEInspectorSelection.h>
#import <Model/DELogMessage.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchPasteboard.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEUpgradeReferences.h>
#import <Model/DEVariableValueItem.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEModelContractTests : XCTestCase
@end

@interface DECopyForUnlinkingResult (Tests)
- (instancetype)initWithOriginalComponent:(DEComponentAndValues *)originalComponent
                         unlinkedComponent:(DEComponentAndValues *)unlinkedComponent
                             identifierMap:(DEIdentifierMap)identifierMap
                      unlinkedDependencies:(NSDictionary<NSString *, DECopyForUnlinkingResult *> *)unlinkedDependencies
  dependenciesThatBecomeExternalComponents:
    (NSDictionary<NSString *, DEExternalComponent *> *)dependenciesThatBecomeExternalComponents;
@end

static DEComponent *DETestComponent(NSString *name, DEIdentifier identifier)
{
  return [DEComponent modelWithIdentifier:identifier
                                  builtin:0
                                prototype:[@"test." stringByAppendingString:name]
                       componentReference:[DComponentReference emptyButShouldBeComponentMain]
                                     type:DEPatchTypeNormal
                                     name:name
                                   inputs:@[]
                                  outputs:@[]
                               patchGraph:[DEPatchGraph empty]
                           layerHierarchy:nil
                               editorData:nil
                      replaceableBuiltins:nil
                         isPatchEphemeral:NO];
}

static DEComponentAndValues *DETestComponentAndValues(NSString *name, DEIdentifier identifier)
{
  return [[DEComponentAndValues alloc] initWithMain:DETestComponent(name, identifier)
                                       staticValues:[DIdentifierDictionary new]
                                          resources:nil];
}

static DEComposition *DETestComposition(void)
{
  return [[DEComposition alloc] initWithRoot:[DERoot rootWithIdentifier:1 patchGraph:nil layerHierarchy:nil]
    legacyDocumentComponents:@{ }
    legacyExternalComponents:@{ }
    componentSourceUUID:[DComponentReferenceSourceUUID empty]];
}

static id _Nullable DEUnarchiveObject(NSData *_Nullable data)
{
  XCTAssertNotNil(data);
  if (data == nil) {
    return nil;
  }
  NSData *nonnullData = data ?: [NSData data];
  NSError *error = nil;
  NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:nonnullData error:&error];
  XCTAssertNil(error);
  XCTAssertNotNil(unarchiver);
  if (unarchiver == nil) {
    return nil;
  }
  unarchiver.requiresSecureCoding = NO;
  id object = [unarchiver decodeObjectForKey:NSKeyedArchiveRootObjectKey];
  [unarchiver finishDecoding];
  return object;
}

@implementation DEModelContractTests

- (void)testComponentUpgradeResultContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEComponentUpgradeResult alloc] initWithUpgradedRootPatch:[DERoot rootWithIdentifier:1
                                                                                       patchGraph:nil
                                                                                   layerHierarchy:nil]
                                                       portValuesToAdd:[DIdentifierDictionary new]
                                                    portValuesToRemove:[NSSet set]];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentUpgradeResult.class, factory, @{
    @"upgradedRootPatch" : [DERoot rootWithIdentifier:2 patchGraph:nil layerHierarchy:nil],
    @"portValuesToAdd" : [DIdentifierDictionary newWithSingleValue:@"value" forIdentifier:3],
    @"portValuesToRemove" : [NSSet setWithObject:@4],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testComponentUpgradeResultCopiesMutableInputs
{
  NSMutableSet<NSNumber *> *portValuesToRemove = [NSMutableSet setWithObject:@1];
  DEComponentUpgradeResult *result = [[DEComponentUpgradeResult alloc]
    initWithUpgradedRootPatch:[DERoot rootWithIdentifier:2 patchGraph:nil layerHierarchy:nil]
              portValuesToAdd:[DIdentifierDictionary new]
           portValuesToRemove:portValuesToRemove];

  [portValuesToRemove addObject:@3];

  XCTAssertEqualObjects(result.portValuesToRemove, [NSSet setWithObject:@1]);
}

- (void)testComponentAndValuesContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return DETestComponentAndValues(@"component", 1);
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentAndValues.class, factory, @{
    @"component" : DETestComponent(@"other-component", 2),
    @"staticValues" : [DIdentifierDictionary newWithSingleValue:@"value" forIdentifier:3],
    @"resources" : [DIdentifierDictionary newWithSingleValue:@"resource" forIdentifier:4],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testExternalComponentContractCoversEveryStoredProperty
{
  DEModelFactory factory = ^{
    return [[DEExternalComponent alloc] initWithContainer:DETestComponentAndValues(@"component", 1)
                                       directDependencies:@{}];
  };
  DEExternalComponent *dependency =
    [[DEExternalComponent alloc] initWithContainer:DETestComponentAndValues(@"dependency", 3) directDependencies:@{}];
  NSArray<NSString *> *failures = DEModelContractFailures(DEExternalComponent.class, factory, @{
    @"container" : DETestComponentAndValues(@"other-component", 2),
    @"directDependencies" : @ {dependency.prototype : dependency},
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testComponentAndValuesEqualityIsSymmetricWithExternalComponent
{
  DEComponentAndValues *component = DETestComponentAndValues(@"component", 1);
  DEExternalComponent *externalComponent = [[DEExternalComponent alloc] initWithContainer:component
                                                                       directDependencies:@{}];

  XCTAssertNotEqualObjects(component, externalComponent);
  XCTAssertNotEqualObjects(externalComponent, component);
}

- (void)testCopyForUnlinkingResultContractCoversEveryStoredProperty
{
  DEModelFactory factory = ^{
    return [[DECopyForUnlinkingResult alloc] initWithOriginalComponent:DETestComponentAndValues(@"original", 1)
                                                     unlinkedComponent:DETestComponentAndValues(@"unlinked", 2)
                                                         identifierMap:DEIdentifierNoOpMapper()
                                                  unlinkedDependencies:@{}
                              dependenciesThatBecomeExternalComponents:@{}];
  };
  DEIdentifierMap alternateIdentifierMap = ^(DEIdentifier identifier) {
    return identifier + 1;
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DECopyForUnlinkingResult.class, factory, @{
    @"originalComponent" : DETestComponentAndValues(@"other-original", 3),
    @"unlinkedComponent" : DETestComponentAndValues(@"other-unlinked", 4),
    @"identifierMapFromPreviousMainToNewMain" : alternateIdentifierMap,
    @"unlinkedDependencies" : @ {@"dependency" : @"result"},
    @"dependenciesThatBecomeExternalComponents" : @ {@"external" : @"component"},
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testCompositionContractCoversEveryStoredProperty
{
  DEComponent *documentComponent = DETestComponent(@"document", 2);
  DEComponentAndValues *externalContainer = DETestComponentAndValues(@"external", 3);
  DEExternalComponent *externalComponent = [[DEExternalComponent alloc] initWithContainer:externalContainer
                                                                       directDependencies:@{}];
  DEModelFactory factory = ^{
    return DETestComposition();
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComposition.class, factory, @{
    @"root" : [DERoot rootWithIdentifier:4 patchGraph:nil layerHierarchy:nil],
    @"documentComponents" : [NSSet setWithObject:documentComponent],
    @"legacyDocumentComponents" : @ {documentComponent.prototype : documentComponent},
    @"externalComponents" : [NSSet setWithObject:externalComponent],
    @"legacyExternalComponents" : @ {externalComponent.prototype : externalComponent},
    @"componentSourceUUID" : [[DComponentReferenceSourceUUID alloc] initWithUUID:@"other-source"],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testCompositionLazyCachesDoNotAffectValueSemantics
{
  DEComposition *baseline = DETestComposition();
  DEComposition *compositionWithPopulatedCaches = DETestComposition();
  NSUInteger hashBeforePopulatingCaches = compositionWithPopulatedCaches.hash;

  [compositionWithPopulatedCaches canvasStates];
  [compositionWithPopulatedCaches documentComponentIDs];
  [compositionWithPopulatedCaches documentComponentWithID:2];
  [compositionWithPopulatedCaches externalComponentWithID:3];
  [compositionWithPopulatedCaches
    externalComponentWithSameMainComponentReference:[DComponentReference emptyBecauseNotAComponent]];

  XCTAssertEqualObjects(compositionWithPopulatedCaches, baseline);
  XCTAssertEqual(compositionWithPopulatedCaches.hash, hashBeforePopulatingCaches);
  XCTAssertEqual(compositionWithPopulatedCaches.hash, baseline.hash);
}

- (DComponentReference *)componentReferenceWithPrefix:(NSString *)prefix
{
  return [[DComponentReference alloc]
    initWithMainUUID:[[DComponentReferenceMainUUID alloc] initWithUUID:[prefix stringByAppendingString:@"-main"]]
          sourceUUID:[[DComponentReferenceSourceUUID alloc] initWithUUID:[prefix stringByAppendingString:@"-source"]]
         versionUUID:[[DComponentReferenceVersionUUID alloc] initWithUUID:[prefix stringByAppendingString:@"-version"]]
     legacyPrototype:nil];
}

- (void)testComponentReferenceIdentifiersCoverEveryProperty
{
  NSArray<Class> *classes = @[
    DComponentReferenceMainUUID.class,
    DComponentReferenceSourceUUID.class,
    DComponentReferenceVersionUUID.class,
  ];
  for (Class modelClass in classes) {
    DEModelFactory factory = ^{
      return [[modelClass alloc] initWithUUID:@"identifier"];
    };
    NSArray<NSString *> *failures = DEModelContractFailures(modelClass, factory, @{@"UUID" : @"other-identifier"});
    XCTAssertEqual(failures.count, 0u, @"%@", failures);
  }
}

- (void)testComponentReferenceContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self componentReferenceWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"mainUUID" : [[DComponentReferenceMainUUID alloc] initWithUUID:@"other-main"],
    @"sourceUUID" : [[DComponentReferenceSourceUUID alloc] initWithUUID:@"other-source"],
    @"versionUUID" : [[DComponentReferenceVersionUUID alloc] initWithUUID:@"other-version"],
    @"legacyPrototype" : @"legacy-prototype",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DComponentReference.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testComponentUnlinkInfoContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id instance = @"instance";
    id container = @"container";
    return [[DEComponentUnlinkInfo alloc] initWithInstance:instance containerToUnlinkIn:container];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentUnlinkInfo.class, factory, @{
    @"instance" : @"other-instance",
    @"containerToUnlinkIn" : @"other-container",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testCompositionUpgradeResultContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id composition = @"composition";
    id values = @{};
    return [[DECompositionUpgradeResult alloc] initWithComposition:composition
                                                   portValuesToAdd:values
                                                portValuesToRemove:[NSSet set]];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DECompositionUpgradeResult.class, factory, @{
    @"composition" : @"other-composition",
    @"portValuesToAdd" : @ {@1 : @"value"},
    @"portValuesToRemove" : [NSSet setWithObject:@2],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testFileMetadataContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEFileMetadata alloc] initWithIdentifier:@"identifier"
                                          fileVersion:1
                                 compatibilityVersion:2
                                createdWithAppVersion:nil
                            lastUpdatedWithAppVersion:nil
                                          createdTime:3
                                   previousIdentifier:nil];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @"other-identifier",
    @"fileVersion" : @4,
    @"compatibilityVersion" : @5,
    @"createdWithAppVersion" : @"1.0",
    @"lastUpdatedWithAppVersion" : @"2.0",
    @"createdTime" : @6,
    @"previousIdentifier" : @"previous",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEFileMetadata.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testLogMessageContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id patchPath = @"patch-path";
    return [[DELogMessage alloc] initWithPatchPath:patchPath
                                           message:@"message"
                                             value:nil
                                           logType:static_cast<DELogType>(0)
                                             frame:1
                                              time:0.5
                                         loopIndex:-1
                                         valueType:nil];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"patchPath" : @"other-path",
    @"message" : @"other-message",
    @"value" : @"value",
    @"logType" : @1,
    @"frame" : @2,
    @"time" : @1.5,
    @"loopIndex" : @3,
    @"valueType" : @"NUMBER",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DELogMessage.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPasteboardContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id graph = @"graph";
    id hierarchy = @"hierarchy";
    id values = @{};
    return [[DEPatchPasteboard alloc] initWithGraph:graph
                                          hierarchy:hierarchy
                                             values:values
                                          resources:@[]
                                 resourcesCachePath:[NSURL fileURLWithPath:@"/tmp/resources" isDirectory:YES]
                                 externalComponents:@{}
                                 documentComponents:@{}];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"graph" : @"other-graph",
    @"hierarchy" : @"other-hierarchy",
    @"values" : @ {@1 : @"value"},
    @"resources" : @[ @"resource" ],
    @"resourcesCachePath" : [NSURL fileURLWithPath:@"/tmp/other-resources" isDirectory:YES],
    @"externalComponents" : @ {@"external" : @"component"},
    @"documentComponents" : @ {@"document" : @"component"},
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPasteboard.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testResourceInfoContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEResourceInfo alloc] initWithOpaque:1
                                             type:DEResourceTypeImage
                                    containerType:2
                                             size:CGSizeMake(3, 4)
                                            scale:5
                                         duration:6
                                             name:nil
                                              key:nil
                                     documentType:nil
                                      urlsForType:@{}
                                         fileSize:nil
                                       fileUTType:nil];
  };
  CGSize alternateSize = CGSizeMake(9, 10);
  NSValue *alternateSizeValue = @(alternateSize);
  NSDictionary<NSString *, id> *alternates = @{
    @"opaque" : @7,
    @"type" : @(DEResourceTypeVideo),
    @"containerType" : @8,
    @"size" : alternateSizeValue,
    @"scale" : @11,
    @"duration" : @12,
    @"name" : @"name",
    @"key" : @"key",
    @"documentType" : @"document-type",
    @"urlsForType" : @ {@1 : [NSURL fileURLWithPath:@"/tmp/resource" isDirectory:NO]},
    @"fileSize" : @13,
    @"fileUTType" : @"public.image",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEResourceInfo.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testUpgradeReferencesContractCoversEveryProperty
{
  DComponentReference *fromReference = [self componentReferenceWithPrefix:@"from"];
  DComponentReference *toReference = [self componentReferenceWithPrefix:@"to"];
  DEModelFactory factory = ^{
    return [[DEUpgradeReferences alloc] initWithFromPrototype:@"from"
                                       fromComponentReference:fromReference
                                                  toPrototype:@"to"
                                         toComponentReference:toReference];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"fromPrototype" : @"other-from",
    @"fromComponentReference" : [self componentReferenceWithPrefix:@"other-from"],
    @"toPrototype" : @"other-to",
    @"toComponentReference" : [self componentReferenceWithPrefix:@"other-to"],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEUpgradeReferences.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testVariableValueItemContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id value = @"value";
    return [[DEVariableValueItem alloc] initWithTitle:@"title"
                                                value:value
                                      hasDynamicValue:NO
                                           identifier:1
                                      patchIdentifier:2];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"title" : @"other-title",
    @"value" : @"other-value",
    @"hasDynamicValue" : @YES,
    @"identifier" : @3,
    @"patchIdentifier" : @4,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEVariableValueItem.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testVariableValueItemCodingRoundTrip
{
  id value = @"value";
  DEVariableValueItem *item = [[DEVariableValueItem alloc] initWithTitle:@"title"
                                                                   value:value
                                                         hasDynamicValue:YES
                                                              identifier:7
                                                         patchIdentifier:8];
  NSError *error = nil;
  NSData *data = [NSKeyedArchiver archivedDataWithRootObject:item requiringSecureCoding:NO error:&error];
  XCTAssertNil(error);
  XCTAssertNotNil(data);
  DEVariableValueItem *decoded = DEUnarchiveObject(data);
  XCTAssertEqualObjects(decoded, item);
}

- (void)testVariableValueItemDecodesArchiveFromGeneratedImplementation
{
  NSString *base64 =
    @"YnBsaXN0MDDUAQIDBAUGBwpYJHZlcnNpb25ZJGFyY2hpdmVyVCR0b3BYJG9iamVjdHMSAAGGoF8QD05TS2V5ZWRBcmNoaXZlctEICVRyb290gAGkCwwZGlUkbnVsbNYNDg8QERITFBUWFxhfEBFIQVNfRFlOQU1JQ19WQUxVRV8QEFBBVENIX0lERU5USUZJRVJWJGNsYXNzWklERU5USUZJRVJVVkFMVUVVVElUTEUJEFSAAxAqgACAAl1maXh0dXJlLXRpdGxl0hscHR5aJGNsYXNzbmFtZVgkY2xhc3Nlc18QE0RFVmFyaWFibGVWYWx1ZUl0ZW2kHyAhIl8QE0RFVmFyaWFibGVWYWx1ZUl0ZW1dRkJWYWx1ZU9iamVjdF8QGUZCSXZhckJhc2VkRXF1YWxpdHlPYmplY3RYTlNPYmplY3QACAARABoAJAApADIANwBJAEwAUQBTAFgAXgBrAH8AkgCZAKQAqgCwALEAswC1ALcAuQC7AMkAzgDZAOIA+AD9ARMBIQE9AAAAAAAAAgEAAAAAAAAAIwAAAAAAAAAAAAAAAAAAAUY=";
  NSData *data = [[NSData alloc] initWithBase64EncodedString:base64 options:0];
  DEVariableValueItem *decoded = DEUnarchiveObject(data);

  XCTAssertEqualObjects(decoded.title, @"fixture-title");
  XCTAssertNil(decoded.value);
  XCTAssertTrue(decoded.hasDynamicValue);
  XCTAssertEqual(decoded.identifier, 42);
  XCTAssertEqual(decoded.patchIdentifier, 84);
}

@end
