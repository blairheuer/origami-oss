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

#import <random>

#import <XCTest/XCTest.h>

#import <Model/DECompactIdentifierEntry.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DECompactIdentifierResolution.h>

static const DEIdentifier kContainer = 0x0123456789ABCDEF;
static const DEIdentifier kPatchA = 0x2D44B8C9E481034E;
static const DEIdentifier kPatchB = 0x2D44B8C1000000AA;
static const DEIdentifier kPatchC = 0x2D44B1000000000A;

static DECompactIdentifierEntry *_Patch(DEIdentifier identifier)
{
  return [DECompactIdentifierEntry patchWithIdentifier:identifier container:kContainer];
}

static DECompactIdentifierResolution *_Resolved(DECompactIdentifierEntry *entry)
{
  return [DECompactIdentifierResolution resolvedWithEntry:entry];
}

@interface DECompactIdentifierRegistryTests : XCTestCase
@end

@implementation DECompactIdentifierRegistryTests

- (void)test_singleIdentifier_isAbbreviatedToMinimumLengthInLowercase
{
  NSArray<DECompactIdentifierEntry *> *entries =
    @[ [DECompactIdentifierEntry containerWithIdentifier:kContainer], _Patch(kPatchA) ];
  DECompactIdentifierRegistry *registry = [DECompactIdentifierRegistry newWithEntries:entries];

  XCTAssertEqualObjects(@"2d44b", [registry compactStringForIdentifier:kPatchA]);
  XCTAssertEqualObjects(@"01234", [registry compactStringForIdentifier:kContainer]);
}

- (void)test_identifiersSharingThePrefix_areLengthenedUntilUnique
{
  DECompactIdentifierRegistry *registry =
    [DECompactIdentifierRegistry newWithEntries:@[ _Patch(kPatchA), _Patch(kPatchB), _Patch(kPatchC) ]];

  XCTAssertEqualObjects(@"2d44b8c9", [registry compactStringForIdentifier:kPatchA]);
  XCTAssertEqualObjects(@"2d44b8c1", [registry compactStringForIdentifier:kPatchB]);
  XCTAssertEqualObjects(@"2d44b1", [registry compactStringForIdentifier:kPatchC]);
}

- (void)test_prefixMatchingSeveralIdentifiers_isAmbiguousWithSortedCandidates
{
  DECompactIdentifierRegistry *registry =
    [DECompactIdentifierRegistry newWithEntries:@[ _Patch(kPatchA), _Patch(kPatchC) ]];

  NSArray<DECompactIdentifierEntry *> *candidates = @[ _Patch(kPatchC), _Patch(kPatchA) ];
  XCTAssertEqualObjects([registry resolveCompactString:@"2d44b"],
                        [DECompactIdentifierResolution ambiguousWithCandidates:candidates]);
}

- (void)test_patchAndPortSharingThePrefix_shareOneNamespaceAndKeepTheirKind
{
  const DEIdentifier patch = 0xAAAAA10000000001;
  const DEIdentifier port = 0xAAAAA20000000002;
  DECompactIdentifierEntry *patchEntry = _Patch(patch);
  DECompactIdentifierEntry *portEntry = [DECompactIdentifierEntry portWithIdentifier:port owner:patch];
  DECompactIdentifierRegistry *registry = [DECompactIdentifierRegistry newWithEntries:@[ patchEntry, portEntry ]];

  XCTAssertEqualObjects(@"aaaaa1", [registry compactStringForIdentifier:patch]);
  XCTAssertEqualObjects(@"aaaaa2", [registry compactStringForIdentifier:port]);
  XCTAssertEqualObjects([registry resolveCompactString:@"aaaaa1"], _Resolved(patchEntry));
  XCTAssertEqualObjects([registry resolveCompactString:@"aaaaa2"], _Resolved(portEntry));
  XCTAssertEqualObjects([registry entryForIdentifier:port], portEntry);
}

- (void)test_resolution_isCaseInsensitiveAndAcceptsLongerPrefixes
{
  DECompactIdentifierRegistry *registry =
    [DECompactIdentifierRegistry newWithEntries:@[ _Patch(kPatchA), _Patch(kPatchC) ]];
  DECompactIdentifierResolution *expected = _Resolved(_Patch(kPatchA));

  for (NSString *compactString in
       @[ @"2d44b8", @"2D44B8", @"2d44B8", @"2d44b8c9e4", @"2d44b8c9e481034e", @"2D44B8C9E481034E", @" 2d44b8\n" ]) {
    XCTAssertEqualObjects([registry resolveCompactString:compactString], expected, @"%@", compactString);
  }
}

- (void)test_unknownPrefix_isNotFound
{
  DECompactIdentifierRegistry *registry = [DECompactIdentifierRegistry newWithEntries:@[ _Patch(kPatchA) ]];

  XCTAssertEqualObjects([registry resolveCompactString:@"fffff"], [DECompactIdentifierResolution notFound]);
}

- (void)test_invalidStrings_areMalformed
{
  DECompactIdentifierRegistry *registry = [DECompactIdentifierRegistry newWithEntries:@[ _Patch(kPatchA) ]];

  for (NSString *compactString in @[ @"", @"2d4", @"2d44", @"2d44g", @"0x2d44b", @"2d44b8c9e481034e0" ]) {
    XCTAssertEqualObjects(
      [registry resolveCompactString:compactString], [DECompactIdentifierResolution malformed], @"%@", compactString);
  }
}

- (void)test_unregisteredInvalidAndDuplicateIdentifiers_areNotRegistered
{
  DECompactIdentifierEntry *duplicate = [DECompactIdentifierEntry portWithIdentifier:kPatchA owner:kPatchC];
  NSArray<DECompactIdentifierEntry *> *entries = @[ _Patch(kPatchA), _Patch(DEIdentifierInvalid), duplicate ];
  DECompactIdentifierRegistry *registry = [DECompactIdentifierRegistry newWithEntries:entries];

  XCTAssertEqual(1, registry.count);
  XCTAssertEqualObjects([registry entryForIdentifier:kPatchA], _Patch(kPatchA));
  XCTAssertNil([registry compactStringForIdentifier:kPatchC]);
  XCTAssertNil([registry entryForIdentifier:kPatchC]);
}

- (void)test_randomIdentifiers_roundTripThroughTheirShortestUniqueCompactString
{
  std::mt19937_64 generator(20260929);
  NSMutableArray<DECompactIdentifierEntry *> *entries = [NSMutableArray array];
  for (NSUInteger i = 0; i < 10000; i++) {
    [entries addObject:[DECompactIdentifierEntry portWithIdentifier:generator() owner:kContainer]];
  }
  DECompactIdentifierRegistry *registry = [DECompactIdentifierRegistry newWithEntries:entries];

  NSMutableSet<NSNumber *> *visited = [NSMutableSet set];
  [registry enumerateEntries:^(DECompactIdentifierEntry *entry, NSString *compactString) {
    [visited addObject:@(entry.identifier)];
    XCTAssertGreaterThanOrEqual(compactString.length, kDECompactIdentifierMinimumLength);
    XCTAssertLessThanOrEqual(compactString.length, 16);
    XCTAssertEqualObjects([registry compactStringForIdentifier:entry.identifier], compactString);
    XCTAssertEqualObjects([registry resolveCompactString:compactString], _Resolved(entry));
    if (compactString.length > kDECompactIdentifierMinimumLength) {
      NSString *shorter = [compactString substringToIndex:compactString.length - 1];
      XCTAssertNotEqualObjects([registry resolveCompactString:shorter],
                               _Resolved(entry),
                               @"%@ is not the shortest unique prefix",
                               compactString);
    }
  }];

  XCTAssertEqual(entries.count, registry.count);
  XCTAssertEqual(entries.count, visited.count);
}

- (void)test_resources_haveTheResourcePrefix_whichResolutionRequires
{
  DECompactIdentifierRegistry *registry =
    [DECompactIdentifierRegistry newWithResourceIdentifiers:@[ @(kPatchA), @(kPatchC) ]];

  XCTAssertEqualObjects(@"r2d44b8", [registry compactStringForIdentifier:kPatchA]);
  XCTAssertEqualObjects([registry entryForIdentifier:kPatchA],
                        [DECompactIdentifierEntry resourceWithIdentifier:kPatchA]);
  XCTAssertEqualObjects([registry resolveCompactString:@"r2d44b8"],
                        _Resolved([DECompactIdentifierEntry resourceWithIdentifier:kPatchA]));
  XCTAssertEqualObjects([registry resolveCompactString:@" R2D44B8 "],
                        _Resolved([DECompactIdentifierEntry resourceWithIdentifier:kPatchA]));
  XCTAssertEqualObjects([registry resolveCompactString:@"2d44b8"], [DECompactIdentifierResolution malformed]);
  XCTAssertEqualObjects([registry resolveCompactString:@"r"], [DECompactIdentifierResolution malformed]);
}

- (void)test_resourceAndPatchWithTheSameIdentifier_cannotBeMistakenForEachOther
{
  DECompactIdentifierRegistry *patches = [DECompactIdentifierRegistry newWithEntries:@[ _Patch(kPatchA) ]];
  DECompactIdentifierRegistry *resources = [DECompactIdentifierRegistry newWithResourceIdentifiers:@[ @(kPatchA) ]];

  NSString *const resourceString = [resources compactStringForIdentifier:kPatchA];
  NSString *const patchString = [patches compactStringForIdentifier:kPatchA];
  if (resourceString == nil || patchString == nil) {
    XCTFail(@"Missing compact string for the resource or the patch");
    return;
  }

  XCTAssertEqualObjects([patches resolveCompactString:resourceString], [DECompactIdentifierResolution malformed]);
  XCTAssertEqualObjects([resources resolveCompactString:patchString], [DECompactIdentifierResolution malformed]);
}

@end
