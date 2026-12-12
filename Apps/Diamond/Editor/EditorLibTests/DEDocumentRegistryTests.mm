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

#import <AppKit/AppKit.h>
#import <EditorLib/DEDocumentRegistry.h>

@interface DEDocumentRegistryTests : XCTestCase
@end

@implementation DEDocumentRegistryTests

- (DEDocumentRegistry *)_registryIssuing:(NSArray<NSString *> *)identifiers
{
  NSMutableArray<NSString *> *const remaining = [identifiers mutableCopy];
  return [[DEDocumentRegistry alloc] initWithSessionIdentifierGenerator:^NSString * {
    NSString *const identifier = remaining.firstObject;
    [remaining removeObjectAtIndex:0];
    return identifier;
  }];
}

- (void)test_randomSessionIdentifier_hasFiveUnambiguousCharacters
{
  NSCharacterSet *const allowed =
    [NSCharacterSet characterSetWithCharactersInString:@"23456789abcdefghjkmnpqrstuvwxyz"];
  for (NSUInteger i = 0; i < 100; i++) {
    NSString *const identifier = [DEDocumentRegistry randomSessionIdentifier];
    XCTAssertEqual(identifier.length, 5);
    XCTAssertEqual([identifier rangeOfCharacterFromSet:allowed.invertedSet].location,
                   NSNotFound,
                   @"Unexpected character in %@",
                   identifier);
  }
}

- (void)test_registeringADocument_resolvesInBothDirections_andIsIdempotent
{
  DEDocumentRegistry *const registry = [self _registryIssuing:@[ @"aaaaa", @"bbbbb" ]];
  NSDocument *const document = [NSDocument new];

  XCTAssertEqualObjects([registry registerDocument:document], @"aaaaa");
  XCTAssertEqualObjects([registry registerDocument:document], @"aaaaa");
  XCTAssertEqualObjects([registry sessionIdentifierForDocument:document], @"aaaaa");
  XCTAssertEqual([registry documentForSessionIdentifier:@"aaaaa"], document);
}

- (void)test_identifiersAlreadyIssued_areNeverReused_evenAfterTheirDocumentIsUnregistered
{
  DEDocumentRegistry *const registry =
    [self _registryIssuing:@[ @"aaaaa", @"aaaaa", @"bbbbb", @"aaaaa", @"bbbbb", @"ccccc" ]];
  NSDocument *const first = [NSDocument new];
  NSDocument *const second = [NSDocument new];
  NSDocument *const third = [NSDocument new];

  XCTAssertEqualObjects([registry registerDocument:first], @"aaaaa");
  XCTAssertEqualObjects([registry registerDocument:second], @"bbbbb");

  [registry unregisterDocument:first];

  XCTAssertNil([registry documentForSessionIdentifier:@"aaaaa"]);
  XCTAssertEqualObjects([registry registerDocument:third], @"ccccc");
}

@end
