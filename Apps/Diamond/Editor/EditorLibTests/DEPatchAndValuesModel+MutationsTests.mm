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

#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

@interface DEPatchAndValuesModel_MutationsTests : XCTestCase

@end

@implementation DEPatchAndValuesModel_MutationsTests

#pragma mark - Simple Mutations

#pragma mark - Tests:- modelByAddingValues:

- (void)testModelByAddingValuesToNilValues
{
  DIdentifierDictionary<DEValue *> *oldValues = nil;
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{@1001 : [DEValue valueWithBool:YES]};
  NSDictionary<NSNumber *, DEValue *> *newValues = additionalValues;

  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[] andOutputs:@[]];

  DEPatchAndValuesModel *oldModel = [DEPatchAndValuesModel modelWithPatch:patch andValues:oldValues];
  DEPatchAndValuesModel *newModel = [oldModel modelByAddingValues:additionalValues];

  XCTAssertEqualObjects(newModel.patch, oldModel.patch);
  XCTAssertEqualObjects(newModel.values, newValues);
}

- (void)testModelByAddingValuesToEmptyValues
{
  DIdentifierDictionary<DEValue *> *oldValues = [DIdentifierDictionary new];
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{@1001 : [DEValue valueWithBool:YES]};
  NSDictionary<NSNumber *, DEValue *> *newValues = additionalValues;

  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[] andOutputs:@[]];
  DEPatchAndValuesModel *oldModel = [DEPatchAndValuesModel modelWithPatch:patch andValues:oldValues];
  DEPatchAndValuesModel *newModel = [oldModel modelByAddingValues:additionalValues];

  XCTAssertEqualObjects(newModel.patch, oldModel.patch);
  XCTAssertEqualObjects(newModel.values, newValues);
}

- (void)testModelByAddingValuesThatOverwriteValues
{
  DIdentifierDictionary<DEValue *> *oldValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithBool:NO]
                                                                            forIdentifier:1001];
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{@1001 : [DEValue valueWithBool:YES]};
  NSDictionary<NSNumber *, DEValue *> *newValues = additionalValues;

  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[] andOutputs:@[]];
  DEPatchAndValuesModel *oldModel = [DEPatchAndValuesModel modelWithPatch:patch andValues:oldValues];
  DEPatchAndValuesModel *newModel = [oldModel modelByAddingValues:additionalValues];

  XCTAssertEqualObjects(newModel.patch, oldModel.patch);
  XCTAssertEqualObjects(newModel.values, newValues);
}

- (void)testModelByAddingValuesThatAddToValues
{
  DIdentifierDictionary<DEValue *> *oldValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithBool:NO]
                                                                            forIdentifier:1001];
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{@1002 : [DEValue valueWithBool:YES]};
  NSDictionary<NSNumber *, DEValue *> *newValues =
    @{@1001 : [DEValue valueWithBool:NO], @1002 : [DEValue valueWithBool:YES]};

  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[] andOutputs:@[]];
  DEPatchAndValuesModel *oldModel = [DEPatchAndValuesModel modelWithPatch:patch andValues:oldValues];
  DEPatchAndValuesModel *newModel = [oldModel modelByAddingValues:additionalValues];

  XCTAssertEqualObjects(newModel.patch, oldModel.patch);
  XCTAssertEqualObjects(newModel.values, newValues);
}

- (void)testModelByAddingValuesForTag
{
  DIdentifierDictionary<DEValue *> *oldValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithInteger:0]
                                                                            forIdentifier:1001];
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{
    @0 : [DEValue valueWithInteger:1],
  };
  NSDictionary<NSNumber *, DEValue *> *newValues = @{
    @1001 : [DEValue valueWithInteger:0],
    @2001 : [DEValue valueWithInteger:1],
  };
  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[ @2001 ] andOutputs:@[]];

  DIdentifierMutableDictionary<DEValue *> *endValues =
    [DIdentifierMutableDictionary identifierDictionaryFromNSDictionary:oldValues];
  [patch mapValuesFromPortTagToPortID:additionalValues addTo:endValues];
  XCTAssertEqualObjects(endValues.immutableCopy, newValues);
}

- (void)testModelByAddingValuesForTagEqualsToDefault
{
  DIdentifierDictionary<DEValue *> *oldValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithFloat:0]
                                                                            forIdentifier:1001];
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{
    @0 : [DEValue valueWithFloat:0],
  };
  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[ @2001 ] andOutputs:@[]];

  DIdentifierMutableDictionary<DEValue *> *endValues =
    [DIdentifierMutableDictionary identifierDictionaryFromNSDictionary:oldValues];
  [patch mapValuesFromPortTagToPortID:additionalValues addTo:endValues];
  XCTAssertEqualObjects(endValues.immutableCopy, oldValues);
}

- (void)testModelByAddingValuesForInexistentTag
{
  DIdentifierDictionary<DEValue *> *oldValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithFloat:0]
                                                                            forIdentifier:1001];
  NSDictionary<NSNumber *, DEValue *> *additionalValues = @{
    @7 : [DEValue valueWithFloat:7],
  };
  DEComponent *patch = [DEComponent _fakeComponent:1000 withInputs:@[ @2001 ] andOutputs:@[]];

  DIdentifierMutableDictionary<DEValue *> *endValues =
    [DIdentifierMutableDictionary identifierDictionaryFromNSDictionary:oldValues];
  [patch mapValuesFromPortTagToPortID:additionalValues addTo:endValues];
  XCTAssertEqualObjects(endValues.immutableCopy, oldValues);
}

@end
