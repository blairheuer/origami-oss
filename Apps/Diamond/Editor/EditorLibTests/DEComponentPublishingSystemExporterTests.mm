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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <ComponentLibraryCommon/DESystemFileMakerConstants.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEComponentPublishingSystemExporter.h>
#import <EditorLib/DESystemBuilderLogLevel.h>

#pragma mark - Expose Private Methods for Testing

@interface DEComponentPublishingSystemExporter (Testing)
+ (void)saveExportDirectoryURL:(nullable NSURL *)directoryURL forSystemIdentifier:(NSString *)systemIdentifier;
@end

#pragma mark - Test Class

@interface DEComponentPublishingSystemExporterTests : XCTestCase
@end

@implementation DEComponentPublishingSystemExporterTests

- (void)setUp
{
  [super setUp];
  [[NSUserDefaults standardUserDefaults] removeObjectForKey:DESystemFileMakerLastSavedDirectoriesKey];
  [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)tearDown
{
  [[NSUserDefaults standardUserDefaults] removeObjectForKey:DESystemFileMakerLastSavedDirectoriesKey];
  [[NSUserDefaults standardUserDefaults] synchronize];
  [super tearDown];
}

#pragma mark - saveExportDirectoryURL:forSystemIdentifier:

- (void)testSaveExportDirectoryURL_WhenValidURLAndIdentifier_PersistsToUserDefaults
{
  NSURL *directoryURL = [NSURL URLWithString:@"file:///Users/test/exports"];
  NSString *systemID = @"system-123";

  [DEComponentPublishingSystemExporter saveExportDirectoryURL:directoryURL forSystemIdentifier:systemID];

  NSDictionary *saved =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  XCTAssertNotNil(saved, @"Should persist directory to user defaults");
  XCTAssertEqualObjects(
    saved[systemID], directoryURL.absoluteString, @"Should store the URL string for the system identifier");
}

- (void)testSaveExportDirectoryURL_WhenNilURL_DoesNotPersist
{
  [DEComponentPublishingSystemExporter saveExportDirectoryURL:nil forSystemIdentifier:@"system-123"];

  NSDictionary *saved =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  XCTAssertNil(saved, @"Should not persist when URL is nil");
}

- (void)testSaveExportDirectoryURL_WhenCalledMultipleTimes_PreservesAllEntries
{
  NSURL *url1 = [NSURL URLWithString:@"file:///Users/test/exports1"];
  NSURL *url2 = [NSURL URLWithString:@"file:///Users/test/exports2"];

  [DEComponentPublishingSystemExporter saveExportDirectoryURL:url1 forSystemIdentifier:@"system-A"];
  [DEComponentPublishingSystemExporter saveExportDirectoryURL:url2 forSystemIdentifier:@"system-B"];

  NSDictionary *saved =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  XCTAssertEqual(saved.count, 2u, @"Should store entries for both systems");
  XCTAssertEqualObjects(saved[@"system-A"], url1.absoluteString, @"Should preserve first entry");
  XCTAssertEqualObjects(saved[@"system-B"], url2.absoluteString, @"Should preserve second entry");
}

- (void)testSaveExportDirectoryURL_WhenSameIdentifierCalledTwice_OverwritesPreviousValue
{
  NSURL *url1 = [NSURL URLWithString:@"file:///Users/test/old"];
  NSURL *url2 = [NSURL URLWithString:@"file:///Users/test/new"];
  NSString *systemID = @"system-123";

  [DEComponentPublishingSystemExporter saveExportDirectoryURL:url1 forSystemIdentifier:systemID];
  [DEComponentPublishingSystemExporter saveExportDirectoryURL:url2 forSystemIdentifier:systemID];

  NSDictionary *saved =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  XCTAssertEqualObjects(saved[systemID], url2.absoluteString, @"Should overwrite with the latest URL");
}

- (void)testSaveExportDirectoryURL_WhenExistingEntriesPresent_MergesWithExisting
{
  NSDictionary *existing = @{@"existing-system" : @"file:///old/path"};
  [[NSUserDefaults standardUserDefaults] setObject:existing forKey:DESystemFileMakerLastSavedDirectoriesKey];

  NSURL *newURL = [NSURL URLWithString:@"file:///new/path"];
  [DEComponentPublishingSystemExporter saveExportDirectoryURL:newURL forSystemIdentifier:@"new-system"];

  NSDictionary *saved =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  XCTAssertEqual(saved.count, 2u, @"Should merge with existing entries");
  XCTAssertEqualObjects(saved[@"existing-system"], @"file:///old/path", @"Should preserve existing entry");
  XCTAssertEqualObjects(saved[@"new-system"], newURL.absoluteString, @"Should add new entry");
}

#pragma mark - lastExportDirectoryURLForSystemIdentifier:

- (void)testLastExportDirectoryURL_WhenPreviouslySaved_ReturnsCorrectURL
{
  NSString *systemID = @"system-456";
  NSString *urlString = @"file:///Users/test/exports";
  [[NSUserDefaults standardUserDefaults] setObject:@{systemID : urlString}
                                            forKey:DESystemFileMakerLastSavedDirectoriesKey];

  NSURL *result = [DEComponentPublishingSystemExporter lastExportDirectoryURLForSystemIdentifier:systemID];

  XCTAssertEqualObjects(result.absoluteString, urlString, @"Should return the previously saved URL");
}

- (void)testLastExportDirectoryURL_WhenNeverSaved_ReturnsNil
{
  NSURL *result = [DEComponentPublishingSystemExporter lastExportDirectoryURLForSystemIdentifier:@"nonexistent-system"];

  XCTAssertNil(result, @"Should return nil for a system that was never saved");
}

- (void)testLastExportDirectoryURL_WhenMultipleSystemsSaved_ReturnsCorrectOne
{
  NSDictionary *entries = @{
    @"system-A" : @"file:///Users/test/exports1",
    @"system-B" : @"file:///Users/test/exports2",
  };
  [[NSUserDefaults standardUserDefaults] setObject:entries forKey:DESystemFileMakerLastSavedDirectoriesKey];

  NSURL *resultA = [DEComponentPublishingSystemExporter lastExportDirectoryURLForSystemIdentifier:@"system-A"];
  NSURL *resultB = [DEComponentPublishingSystemExporter lastExportDirectoryURLForSystemIdentifier:@"system-B"];

  XCTAssertEqualObjects(
    resultA.absoluteString, @"file:///Users/test/exports1", @"Should return correct URL for system-A");
  XCTAssertEqualObjects(
    resultB.absoluteString, @"file:///Users/test/exports2", @"Should return correct URL for system-B");
}

#pragma mark - trackComponentSystemPublishingExport:entryPoint:succeeded:

- (void)testTrackPublishingExport_WhenPressedSaveSucceeded_LogsCorrectAnalytics
{
  // Arrange
  id mockAnalytics = OCMClassMock([DEFalcoAnalytics class]);
  OCMStub([mockAnalytics sharedAnalytics]).andReturn(mockAnalytics);

  // Act
  [DEComponentPublishingSystemExporter
    trackComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionResultPressedSave
                              entryPoint:DEComponentSystemPublishingExportEntrypointFlowContinuation
                               succeeded:YES];

  // Assert
  OCMVerify([mockAnalytics logComponentSystemPublishingExport:@"pressed_save"
                                                   entrypoint:@"continuation"
                                                    succeeded:YES]);
  [mockAnalytics stopMocking];
}

- (void)testTrackPublishingExport_WhenPressedCancel_LogsCancelInteraction
{
  // Arrange
  id mockAnalytics = OCMClassMock([DEFalcoAnalytics class]);
  OCMStub([mockAnalytics sharedAnalytics]).andReturn(mockAnalytics);

  // Act
  [DEComponentPublishingSystemExporter
    trackComponentSystemPublishingExport:DEComponentSystemPublishingExportInteractionResultPressedCancel
                              entryPoint:DEComponentSystemPublishingExportEntrypointFlowContinuation
                               succeeded:YES];

  // Assert
  OCMVerify([mockAnalytics logComponentSystemPublishingExport:@"pressed_cancel"
                                                   entrypoint:@"continuation"
                                                    succeeded:YES]);
  [mockAnalytics stopMocking];
}

#pragma mark - Save and Retrieve Round-Trip

- (void)testEmptyIdentifier_SaveSucceedsButRetrieveReturnsNil_DueToAsymmetricGuards
{
  // The save method guards with `systemIdentifier == 0` (nil check only),
  // while the retrieve method guards with `systemIdentifier.length == 0`.
  // This means an empty string identifier can be saved but never retrieved.
  NSURL *directoryURL = [NSURL URLWithString:@"file:///Users/test/exports"];

  [DEComponentPublishingSystemExporter saveExportDirectoryURL:directoryURL forSystemIdentifier:@""];

  NSDictionary *saved =
    [[NSUserDefaults standardUserDefaults] dictionaryForKey:DESystemFileMakerLastSavedDirectoriesKey];
  XCTAssertNotNil(saved, @"Save uses nil check (== 0), so empty string passes through and persists");
  XCTAssertEqualObjects(saved[@""], directoryURL.absoluteString, @"URL is stored under the empty string key");

  NSURL *result = [DEComponentPublishingSystemExporter lastExportDirectoryURLForSystemIdentifier:@""];
  XCTAssertNil(result, @"Retrieve uses .length == 0 guard, so empty string returns nil despite being saved");
}

- (void)testSaveAndRetrieve_RoundTrip_PreservesURLCorrectly
{
  NSURL *directoryURL = [NSURL URLWithString:@"file:///Users/test%20user/My%20Exports"];
  NSString *systemID = @"system-roundtrip";

  [DEComponentPublishingSystemExporter saveExportDirectoryURL:directoryURL forSystemIdentifier:systemID];
  NSURL *result = [DEComponentPublishingSystemExporter lastExportDirectoryURLForSystemIdentifier:systemID];

  XCTAssertEqualObjects(result.absoluteString,
                        directoryURL.absoluteString,
                        @"Should correctly round-trip URLs with percent-encoded characters");
}

@end
