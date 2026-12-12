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

#include <diamond/foundation/DataChannel_generated.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {

using DataChannelRequestMap = folly::F14FastMap<
    diamond::engine::PatchIndexPath,
    folly::F14FastMap<
        diamond::engine::DataChannelEvent,
        std::vector<diamond::engine::DataChannelRequest>>>;
using DataChannelResponseMap = folly::F14FastMap<
    diamond::engine::PatchIndexPath,
    folly::F14FastMap<
        diamond::engine::DataChannelEvent,
        std::vector<diamond::engine::DataChannelResponse>>>;

/// Inserts a DataChannelRequest or DataChannelResponse into a
/// DataChannelRequestMap or DataChannelResponseMap.
template <typename Map, typename R>
static void DataChannelMapInsert(Map& m, R r) {
  const auto event = r.context.event;

  auto connectionIt = m.find(r.context.connectionID);
  if (connectionIt == m.end()) {
    // Nothing exists for the connection, so just create the map/vector for it.
    auto connectionID = r.context.connectionID;
    m[std::move(connectionID)] = {{event, {std::move(r)}}};
    return;
  }

  auto& eventToRsMap = connectionIt->second;
  auto eventIt = eventToRsMap.find(event);
  if (eventIt == eventToRsMap.end()) {
    // Map exists for connection, but not for event, so add vector for it.
    eventToRsMap[event] = {std::move(r)};
    return;
  }

  // Map exists for connection and vector for event, so just add it.
  auto& rs = eventIt->second;
  rs.emplace_back(std::move(r));
}

/// Copies the values from m2 into m1.
/// Works with either a DataChannelRequestMap or DataChannelResponseMap.
template <typename Map>
static void DataChannelMapMerge(Map& m1, const Map& m2) {
  if (m2.empty()) {
    // Nothing to merge in.
    return;
  } else if (m1.empty()) {
    // Nothing to merge into, so just copy all.
    m1.insert(m2.begin(), m2.end());
    return;
  }

  for (const auto& [m2_connectionID, m2_eventToRsMap] : m2) {
    auto m1_connectionIt = m1.find(m2_connectionID);
    if (m1_connectionIt == m1.end()) {
      // Nothing already for this, so just copy it over.
      m1[m2_connectionID] = m2_eventToRsMap;
      continue;
    }

    auto& m1_eventToRsMap = m1_connectionIt->second;
    for (const auto& [m2_event, m2_rs] : m2_eventToRsMap) {
      auto m1_eventIt = m1_eventToRsMap.find(m2_event);
      if (m1_eventIt == m1_eventToRsMap.end()) {
        // Nothing already for this, so just copy it over.
        m1_eventToRsMap[m2_event] = m2_rs;
        continue;
      }

      // Already exists, so merge.
      auto& m1_rs = m1_eventIt->second;
      m1_rs.insert(m1_rs.end(), m2_rs.begin(), m2_rs.end());
    }
  }
}

} // namespace diamond::engine
