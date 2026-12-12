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

#import <diamond/DEReport/DEReport.h>

#include <cstdarg>

#if __has_include(<FBReport/FBReportImpl.h>)
#define DE_REPORT_HAS_FB_REPORT 1
#import <FBReport/FBReportImpl.h>

namespace {

FBReportLevel FBReportLevelFromDEReportSeverity(DEReportSeverity severity) {
  switch (severity) {
    case DEReportSeverityNotice:
      return FBReportLevelNotice;
    case DEReportSeverityWarning:
      return FBReportLevelWarning;
    case DEReportSeverityMustFix:
      return FBReportLevelMustFix;
  }
  return FBReportLevelWarning;
}

} // namespace
#else
#define DE_REPORT_HAS_FB_REPORT 0
#endif

void DEReportNSString(
    id object,
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    NSString* format,
    ...) {
  va_list arguments;
  va_start(arguments, format);
  NSString* message = [[NSString alloc] initWithFormat:format
                                             arguments:arguments];
  va_end(arguments);

  if (DEReportInvokeHookForTesting(
          fileName,
          functionName,
          lineNumber,
          severity,
          "origami",
          message.UTF8String ?: "")) {
    return;
  }

#if DE_REPORT_HAS_FB_REPORT
  FBHandleFailedAssertInternal(
      FBReportThreadsCurrent,
      fileName,
      lineNumber,
      object,
      functionName,
      "false",
      FBReportLevelFromDEReportSeverity(severity),
      @"%@",
      message);
#else
  NSLog(
      @"[DEReport][%@] %s:%d %s: %@",
      severity == DEReportSeverityMustFix ? @"mustfix" : @"warning",
      fileName,
      lineNumber,
      functionName,
      message);
#endif
}

void DEReportMessageFromSwift(
    NSString* message,
    NSString* fileName,
    NSInteger lineNumber,
    NSString* functionName,
    DEReportSeverity severity) {
  DEReportNSString(
      nil,
      fileName.UTF8String ?: "",
      functionName.UTF8String ?: "",
      static_cast<int>(lineNumber),
      severity,
      @"%@",
      message);
}
