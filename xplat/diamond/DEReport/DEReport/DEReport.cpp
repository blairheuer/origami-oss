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

#include <diamond/DEReport/DEReport.h>

#include <array>
#include <atomic>
#include <cstdarg>
#include <cstdio>
#include <vector>

#if __has_include(<fbsofterror/soft_error.h>)
#define DE_REPORT_HAS_SOFT_ERROR 1
#include <fbsofterror/soft_error.h>
#else
#define DE_REPORT_HAS_SOFT_ERROR 0
#endif

namespace {

std::atomic<DEReportHook> gHook{nullptr};
std::atomic<DEReportCrashReportHandler> gCrashReportHandler{nullptr};

#if !DE_REPORT_HAS_SOFT_ERROR
const char* severityName(DEReportSeverity severity) {
  switch (severity) {
    case DEReportSeverityWarning:
      return "warning";
    case DEReportSeverityMustFix:
      return "mustfix";
    case DEReportSeverityNotice:
      return "notice";
    default:
      return "unknown";
  }
}
#endif

void emitMessage(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* message) noexcept {
  if (const auto hook = gHook.load(std::memory_order_acquire)) {
    if (hook(fileName, functionName, lineNumber, severity, category, message)) {
      return;
    }
  }

#if DE_REPORT_HAS_SOFT_ERROR
  facebook::xplat::softerror::reportSoftError(
      fileName,
      functionName,
      lineNumber,
      severity == DEReportSeverityMustFix
          ? facebook::xplat::softerror::Severity::MUST_FIX
          : facebook::xplat::softerror::Severity::WARNING,
      category,
      message,
      1);
#else
  std::fprintf(
      stderr,
      "[DEReport][%s][%s] %s:%d %s: %s\n",
      severityName(severity),
      category,
      fileName,
      lineNumber,
      functionName,
      message);
#endif
}

} // namespace

void DEReportInstallHookForTesting(DEReportHook hook) noexcept {
  gHook.store(hook, std::memory_order_release);
}

void DEReportInstallCrashReportHandler(
    DEReportCrashReportHandler handler) noexcept {
  gCrashReportHandler.store(handler, std::memory_order_release);
}

bool DEReportInvokeCrashReportHandler(
    DEReportSeverity severity,
    DEReportThreadScope threadScope,
    const char* fileName,
    int lineNumber,
    const char* className,
    const char* functionName,
    const char* message) noexcept {
  if (const auto handler =
          gCrashReportHandler.load(std::memory_order_acquire)) {
    handler(
        severity,
        threadScope,
        fileName ? fileName : "",
        lineNumber,
        className ? className : "",
        functionName ? functionName : "",
        message ? message : "");
    return true;
  }
  return false;
}

void DEReportCString(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* format,
    ...) noexcept {
  if (format == nullptr) {
    emitMessage(
        fileName,
        functionName,
        lineNumber,
        severity,
        category,
        "Report format must not be null");
    return;
  }

  std::array<char, 512> stackBuffer;
  va_list arguments;
  va_start(arguments, format);
  va_list argumentsCopy;
  va_copy(argumentsCopy, arguments);
  const int requiredLength =
      std::vsnprintf(stackBuffer.data(), stackBuffer.size(), format, arguments);
  va_end(arguments);

  if (requiredLength < 0) {
    va_end(argumentsCopy);
    emitMessage(
        fileName,
        functionName,
        lineNumber,
        severity,
        category,
        "Unable to format report message");
    return;
  }

  if (static_cast<size_t>(requiredLength) < stackBuffer.size()) {
    va_end(argumentsCopy);
    emitMessage(
        fileName,
        functionName,
        lineNumber,
        severity,
        category,
        stackBuffer.data());
    return;
  }

  std::vector<char> buffer(static_cast<size_t>(requiredLength) + 1);
  std::vsnprintf(buffer.data(), buffer.size(), format, argumentsCopy);
  va_end(argumentsCopy);
  emitMessage(
      fileName, functionName, lineNumber, severity, category, buffer.data());
}

extern "C" bool DEReportInvokeHookForTesting(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* message) noexcept {
  if (const auto hook = gHook.load(std::memory_order_acquire)) {
    return hook(
        fileName, functionName, lineNumber, severity, category, message);
  }
  return false;
}
