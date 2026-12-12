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

#pragma once

#include <chrono>
#include <map>
#include <string>

#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>

// See documentation in <Renderer/DRCTScan.h>. These are all proxied back to the
// renderer for logging to CTScan.

// Wrappers around calling methods on shared instance.
#define DECTScanEnabled() DECTScan::enabled()
#define DECTScanSetEnabled(e) DECTScan::setEnabled(e)
#define DECTScanLogEnabled() DECTScan::logEnabled()
#define DECTScanSetLogEnabled(e) DECTScan::setLogEnabled(e)

#define DECTScanCurrentTime() DECTScan::currentTime()

#define DECTScanFrameTimeMetricStart(m) DECTScan::frameTimeMetricStart(m)
#define DECTScanFrameTimeMetricEnd(m) DECTScan::frameTimeMetricEnd(m)
#define DECTScanFrameTimeMetric(m, d) DECTScan::frameTimeMetric(m, d)

namespace diamond::engine::DECTScan {
Float currentTime(void);
folly::F14FastMap<std::string, Float> getMetricsAndReset(void);

bool enabled(void);
void setEnabled(bool enabled);

bool logEnabled(void);
void setLogEnabled(bool enabled);

void frameTimeMetricStart(const std::string& metric);
void frameTimeMetricEnd(const std::string& metric);
void frameTimeMetric(const std::string& metric, Float duration);
} // namespace diamond::engine::DECTScan
