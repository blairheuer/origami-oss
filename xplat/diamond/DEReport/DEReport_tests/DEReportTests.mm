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

#import <diamond/DEReport/DEReport.h>

#include <array>
#include <cstdio>
#include <string_view>

namespace {

struct CapturedReport {
  std::array<char, 512> fileName;
  std::array<char, 512> functionName;
  int lineNumber;
  DEReportSeverity severity;
  std::array<char, 512> category;
  std::array<char, 512> message;
};

CapturedReport gCapturedReport{};
NSUInteger gReportCount;

struct CapturedCrashReport {
  DEReportSeverity severity;
  DEReportThreadScope threadScope;
  std::array<char, 512> fileName;
  int lineNumber;
  std::array<char, 512> className;
  std::array<char, 512> functionName;
  std::array<char, 512> message;
};

CapturedCrashReport gCapturedCrashReport{};
NSUInteger gCrashReportCount;

void copyString(std::array<char, 512>& destination, const char* source) {
  std::snprintf(destination.data(), destination.size(), "%s", source);
}

bool captureReport(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* message) {
  copyString(gCapturedReport.fileName, fileName);
  copyString(gCapturedReport.functionName, functionName);
  gCapturedReport.lineNumber = lineNumber;
  gCapturedReport.severity = severity;
  copyString(gCapturedReport.category, category);
  copyString(gCapturedReport.message, message);
  ++gReportCount;
  return true;
}

void captureCrashReport(
    DEReportSeverity severity,
    DEReportThreadScope threadScope,
    const char* fileName,
    int lineNumber,
    const char* className,
    const char* functionName,
    const char* message) {
  gCapturedCrashReport.severity = severity;
  gCapturedCrashReport.threadScope = threadScope;
  copyString(gCapturedCrashReport.fileName, fileName);
  gCapturedCrashReport.lineNumber = lineNumber;
  copyString(gCapturedCrashReport.className, className);
  copyString(gCapturedCrashReport.functionName, functionName);
  copyString(gCapturedCrashReport.message, message);
  ++gCrashReportCount;
}

} // namespace

@interface DEReportTests : XCTestCase
@end

@implementation DEReportTests

- (void)setUp {
  [super setUp];
  gCapturedReport = {};
  gReportCount = 0;
  gCapturedCrashReport = {};
  gCrashReportCount = 0;
  DEReportInstallHookForTesting(captureReport);
  DEReportInstallCrashReportHandler(nullptr);
}

- (void)tearDown {
  DEReportInstallHookForTesting(nullptr);
  DEReportInstallCrashReportHandler(nullptr);
  [super tearDown];
}

- (void)testObjectiveCReportPreservesMetadataAndFormatting {
  const int expectedLine = __LINE__ + 1;
  DEReportMustFix(@"Value: %@", @"test");

  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(gCapturedReport.lineNumber, expectedLine);
  XCTAssertEqual(gCapturedReport.severity, DEReportSeverityMustFix);
  XCTAssertEqual(std::string_view(gCapturedReport.category.data()), "origami");
  XCTAssertEqual(
      std::string_view(gCapturedReport.message.data()), "Value: test");
  XCTAssertFalse(std::string_view(gCapturedReport.fileName.data()).empty());
  XCTAssertFalse(std::string_view(gCapturedReport.functionName.data()).empty());
}

- (void)testCStringReportPreservesFormatting {
  DEReportCString(
      __FILE__,
      __func__,
      __LINE__,
      DEReportSeverityWarning,
      "engine",
      "Value: %d",
      42);

  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(gCapturedReport.severity, DEReportSeverityWarning);
  XCTAssertEqual(std::string_view(gCapturedReport.category.data()), "engine");
  XCTAssertEqual(std::string_view(gCapturedReport.message.data()), "Value: 42");
}

- (void)testCStringMacroWorksFromObjectiveCPlusPlus {
  DEReportCStringMustFixIf(YES, "Value: %d", 42);

  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(gCapturedReport.severity, DEReportSeverityMustFix);
  XCTAssertEqual(std::string_view(gCapturedReport.category.data()), "origami");
  XCTAssertEqual(std::string_view(gCapturedReport.message.data()), "Value: 42");
}

- (void)testConditionalReportOnlyEvaluatesMessageOnFailure {
  __block NSUInteger messageEvaluationCount = 0;
  NSString* (^message)(void) = ^{
    ++messageEvaluationCount;
    return @"failure";
  };

  DEReportMustFixIf(NO, @"%@", message());
  XCTAssertEqual(gReportCount, 0);
  XCTAssertEqual(messageEvaluationCount, 0);

  DEReportMustFixIf(YES, @"%@", message());
  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(messageEvaluationCount, 1);
}

- (void)testEmptyStringConditionalReport {
  DEReportMustFixIfEmptyString(@"value", @"failure");
  XCTAssertEqual(gReportCount, 0);

  DEReportMustFixIfEmptyString(@"", @"empty");
  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(std::string_view(gCapturedReport.message.data()), "empty");
}

- (void)testUnexpectedSwitchValueReport {
  DE_SWITCH_UNEXPECTED_VALUE_REPORT(NSInteger, 42);

  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(
      std::string_view(gCapturedReport.message.data()),
      "Unexpected NSInteger value: 42");
}

- (void)testNonnullCastWarning {
  NSObject* nullableObject = nil;
  NSObject* nonnullObject = DECCastNonnullOrReportWarning(nullableObject);

  XCTAssertNil(nonnullObject);
  XCTAssertEqual(gReportCount, 1);
}

- (void)testNonnullCastMustFix {
  NSObject* nullableObject = nil;
  NSObject* nonnullObject = DECastNonnullOrReportMustFix(nullableObject);

  XCTAssertNil(nonnullObject);
  XCTAssertEqual(gReportCount, 1);
  XCTAssertEqual(gCapturedReport.severity, DEReportSeverityMustFix);
}

- (void)testMarkedQueueHelpers {
  dispatch_queue_t queue = dispatch_queue_create(
      "com.meta.origami.DEReportTests", DISPATCH_QUEUE_SERIAL);
  DEMarkQueue(queue);

  XCTAssertFalse(DEIsOnMarkedQueue(queue));
  dispatch_sync(queue, ^{
    XCTAssertTrue(DEIsOnMarkedQueue(queue));
  });
}

- (void)testCrashReportHandlerPreservesMetadata {
  DEReportInstallCrashReportHandler(captureCrashReport);

  XCTAssertTrue(DEReportInvokeCrashReportHandler(
      DEReportSeverityNotice,
      DEReportThreadScopeAll,
      "File.mm",
      42,
      "ClassName",
      "functionName",
      "message"));

  XCTAssertEqual(gCrashReportCount, 1);
  XCTAssertEqual(gCapturedCrashReport.severity, DEReportSeverityNotice);
  XCTAssertEqual(gCapturedCrashReport.threadScope, DEReportThreadScopeAll);
  XCTAssertEqual(
      std::string_view(gCapturedCrashReport.fileName.data()), "File.mm");
  XCTAssertEqual(gCapturedCrashReport.lineNumber, 42);
  XCTAssertEqual(
      std::string_view(gCapturedCrashReport.className.data()), "ClassName");
  XCTAssertEqual(
      std::string_view(gCapturedCrashReport.functionName.data()),
      "functionName");
  XCTAssertEqual(
      std::string_view(gCapturedCrashReport.message.data()), "message");
}

- (void)testCrashReportHandlerCanBeRemoved {
  DEReportInstallCrashReportHandler(captureCrashReport);
  DEReportInstallCrashReportHandler(nullptr);

  XCTAssertFalse(DEReportInvokeCrashReportHandler(
      DEReportSeverityWarning,
      DEReportThreadScopeCurrent,
      "File.mm",
      42,
      "ClassName",
      "functionName",
      "message"));
  XCTAssertEqual(gCrashReportCount, 0);
}

- (void)testCrashReportHandlerNormalizesNullMetadata {
  DEReportInstallCrashReportHandler(captureCrashReport);

  XCTAssertTrue(DEReportInvokeCrashReportHandler(
      DEReportSeverityWarning,
      DEReportThreadScopeCurrent,
      nullptr,
      42,
      nullptr,
      nullptr,
      nullptr));

  XCTAssertEqual(gCrashReportCount, 1);
  XCTAssertEqual(std::string_view(gCapturedCrashReport.fileName.data()), "");
  XCTAssertEqual(std::string_view(gCapturedCrashReport.className.data()), "");
  XCTAssertEqual(
      std::string_view(gCapturedCrashReport.functionName.data()), "");
  XCTAssertEqual(std::string_view(gCapturedCrashReport.message.data()), "");
}

@end
