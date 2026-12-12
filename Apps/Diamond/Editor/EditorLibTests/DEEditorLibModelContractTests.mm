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

#import <EditorLib/DEAnalyzedPatchSuggestionConnection.h>
#import <EditorLib/DEPatchPickerCategoryGroupModel.h>
#import <EditorLib/DEPatchPickerItemGroupModel.h>
#import <EditorLib/DEPatchPickerItemModel.h>
#import <EditorLib/DEPatchPickerItemModelIdentifier.h>
#import <EditorLib/DEPatchPickerItemStaticData.h>
#import <EditorLib/DEPatchPickerSectionModel.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>

@interface DEEditorLibModelContractTests : XCTestCase
@end

@implementation DEEditorLibModelContractTests

- (DEPatchPickerItemModelIdentifier *)itemIdentifier
{
  return [[DEPatchPickerItemModelIdentifier alloc] initWithSource:@"source"
                                                         category:@"category"
                                                             name:@"name"
                                                        prototype:@"prototype"
                                                         subtitle:nil];
}

- (DEPatchPickerItemModel *)itemModel
{
  return [[DEPatchPickerItemModel alloc] initWithMain:nil
                                                 info:nil
                                         systemLookup:nil
                                           identifier:[self itemIdentifier]
                                      patchSuggestion:nil
                                           staticData:nil];
}

- (void)testPatchPickerCategoryGroupModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchPickerCategoryGroupModel alloc] initWithName:@"name" items:@[ [self itemModel] ]];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPickerCategoryGroupModel.class, factory, @{
    @"name" : @"other-name",
    @"items" : @[ [self itemModel], [self itemModel] ],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPickerItemGroupModelContractCoversEveryProperty
{
  DEPatchPickerCategoryGroupModel *category =
    [[DEPatchPickerCategoryGroupModel alloc] initWithName:@"category" items:@[ [self itemModel] ]];
  DEModelFactory factory = ^{
    return [[DEPatchPickerItemGroupModel alloc] initWithName:@"name" groupCategories:@[ category ]];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPickerItemGroupModel.class, factory, @{
    @"name" : @"other-name",
    @"groupCategories" : @[ category, category ],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPickerItemModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self itemModel];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPickerItemModel.class, factory, @{
    @"main" : @"main",
    @"info" : @"info",
    @"systemLookup" : @"system-lookup",
    @"identifier" : [[DEPatchPickerItemModelIdentifier alloc] initWithSource:@"other-source"
                                                                    category:@"other-category"
                                                                        name:@"other-name"
                                                                   prototype:@"other-prototype"
                                                                    subtitle:@"other-subtitle"],
    @"patchSuggestion" : @"patch-suggestion",
    @"staticData" : @"static-data",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPickerItemModelIdentifierContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self itemIdentifier];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPickerItemModelIdentifier.class, factory, @{
    @"source" : @"other-source",
    @"category" : @"other-category",
    @"name" : @"other-name",
    @"prototype" : @"other-prototype",
    @"subtitle" : @"subtitle",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPickerItemStaticDataContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchPickerItemStaticData alloc] initWithTitle:@"title" subtitle:nil];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPickerItemStaticData.class, factory, @{
    @"title" : @"other-title",
    @"subtitle" : @"subtitle",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchPickerSectionModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchPickerSectionModel alloc] initWithName:@"name"];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchPickerSectionModel.class, factory, @{
    @"name" : @"other-name",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testAnalyzedPatchSuggestionConnectionContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEAnalyzedPatchSuggestionConnection alloc] initWithFromPatchPrototype:@"from"
                                                                  fromPatchBuiltin:1
                                                                     fromPatchType:2
                                                                  fromPatchSubtype:3
                                                                    outputPortType:4
                                                                 outputPortSubtype:5
                                                                     outputPortTag:6
                                                                  toPatchPrototype:@"to"
                                                                    toPatchBuiltin:7
                                                                       toPatchType:8
                                                                    toPatchSubtype:9
                                                                     inputPortType:10
                                                                  inputPortSubtype:11
                                                                      inputPortTag:12
                                                       countOfIdenticalConnections:13];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEAnalyzedPatchSuggestionConnection.class, factory, @{
    @"fromPatchPrototype" : @"other-from",
    @"fromPatchBuiltin" : @14,
    @"fromPatchType" : @15,
    @"fromPatchSubtype" : @16,
    @"outputPortType" : @17,
    @"outputPortSubtype" : @18,
    @"outputPortTag" : @19,
    @"toPatchPrototype" : @"other-to",
    @"toPatchBuiltin" : @20,
    @"toPatchType" : @21,
    @"toPatchSubtype" : @22,
    @"inputPortType" : @23,
    @"inputPortSubtype" : @24,
    @"inputPortTag" : @25,
    @"countOfIdenticalConnections" : @26,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchSuggestionModelContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    id suggestedPatch = @"patch";
    return [[DEPatchSuggestionModel alloc] initWithIdentifier:1
                                               suggestedPatch:suggestedPatch
                                              suggestionTitle:@"title"
                                           suggestionSubtitle:nil
                                                      context:nil];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchSuggestionModel.class, factory, @{
    @"identifier" : @2,
    @"suggestedPatch" : @"other-patch",
    @"suggestionTitle" : @"other-title",
    @"suggestionSubtitle" : @"subtitle",
    @"context" : @"context",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
