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

#include "ctscan.h"

#include <iostream>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/current_time.h>

#define DECTScanLog(...) printf(__VA_ARGS__)

namespace diamond::engine::DECTScan {
using time_point = std::chrono::high_resolution_clock::time_point;

static bool enabled_ = false;
static bool enabled_logging_ = false;

static folly::F14FastMap<std::string, Float> metrics_;
static std::mutex metricsLock_;

static folly::F14FastMap<std::string, time_point> pending_;
static std::mutex pendingLock_;

Float currentTime(void) {
  return diamond::currentTime();
}

bool enabled(void) {
  return enabled_;
}

void setEnabled(bool enabled) {
  enabled_ = enabled;
}

bool logEnabled(void) {
  return enabled_logging_;
}

void setLogEnabled(bool enabled) {
  enabled_logging_ = enabled;
}

void frameTimeMetricStart(const std::string& metric) {
  if (!enabled_) {
    return;
  }

  std::lock_guard<decltype(pendingLock_)> lock(pendingLock_);

  if (enabled_logging_) {
    DECTScanLog("[DECTScan] Start measuring metric: %s", metric.c_str());
  }
  auto startTime = std::chrono::high_resolution_clock::now();

  auto it = pending_.find(metric);
  if (it != pending_.end()) {
    DEReportWarning(
        "CTScan starting measuring a new frame when it hasn't completed measuring previous frame");
  }

  pending_.insert({metric, startTime});
}

void frameTimeMetricEnd(const std::string& metric) {
  if (!enabled_) {
    return;
  }

  std::lock_guard<decltype(pendingLock_)> lock(pendingLock_);

  if (enabled_logging_) {
    DECTScanLog("[DECTScan] End measuring metric: %s", metric.c_str());
  }

  auto endTime = std::chrono::high_resolution_clock::now();

  auto it = pending_.find(metric);

  if (it == pending_.end()) {
    DEReportWarning("CTScan ended measuring a frame, but requested a start");
    return;
  }

  auto startTime = it->second;
  pending_.erase(it);

  Float duration =
      std::chrono::duration_cast<std::chrono::microseconds>(endTime - startTime)
          .count() /
      1000.0;
  frameTimeMetric(metric, duration);
}

void frameTimeMetric(const std::string& metric, Float duration) {
  if (!enabled_) {
    return;
  }

  std::lock_guard<decltype(metricsLock_)> lock(metricsLock_);

  metrics_.insert({metric, duration});
}

folly::F14FastMap<std::string, Float> getMetricsAndReset(void) {
  if (enabled_logging_) {
    DECTScanLog("[DECTScan] Get metrics");
  }

  if (!pending_.empty()) {
    DEReportWarning(
        "Trying to get metrics, when we haven't completed measuring");
  }

  std::lock_guard<decltype(metricsLock_)> lock(metricsLock_);

  folly::F14FastMap<std::string, Float> metrics;
  std::swap(metrics_, metrics);
  return metrics;
}
} // namespace diamond::engine::DECTScan
