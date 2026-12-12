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

#include "LocationPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/location_info_generated.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
namespace {
struct DefaultLocation {
  std::string name;
  float latitude;
  float longitude;
};
} // namespace

static const Integer CurrentLocationIndex = 0;

// Taken from Xcode using `+[IDELocationScenario defaultScenarios]`
std::vector<DefaultLocation> defaultLocations = {
    {
        .name = "None",
        .latitude = 0.0f,
        .longitude = 0.0f,
    },
    {
        .name = "London, England",
        .latitude = 51.50998f,
        .longitude = -0.1337f,
    },
    {
        .name = "Johannesburg, South Africa",
        .latitude = -26.2041028f,
        .longitude = 28.0473051f,
    },
    {
        .name = "Moscow, Russia",
        .latitude = 55.755786f,
        .longitude = 37.617633f,
    },
    {
        .name = "Mumbai, India",
        .latitude = 19.0176147f,
        .longitude = 72.8561644f,
    },
    {
        .name = "Tokyo, Japan",
        .latitude = 35.7020691f,
        .longitude = 139.7753269f,
    },
    {
        .name = "Sydney, Australia",
        .latitude = -33.8634f,
        .longitude = 151.211f,
    },
    {
        .name = "Hong Kong, China",
        .latitude = 22.284681f,
        .longitude = 114.158177f,
    },
    {
        .name = "Honolulu, HI, USA",
        .latitude = 21.2827778f,
        .longitude = -157.8294444f,
    },
    {
        .name = "San Francisco, CA, USA",
        .latitude = 37.7873589f,
        .longitude = -122.408227f,
    },
    {
        .name = "Menlo Park, CA, USA",
        .latitude = 37.4846f,
        .longitude = -122.1495f,
    },
    {
        .name = "Mexico City, Mexico",
        .latitude = 19.4354778f,
        .longitude = -99.1364789f,
    },
    {
        .name = "New York, NY",
        .latitude = 40.759211f,
        .longitude = -73.984638f,
    },
    {
        .name = "Rio de Janeiro, Brazil",
        .latitude = -22.9035393f,
        .longitude = -43.2095869f,
    },
};

std::vector<std::string> defaultLocationNames =
    []() -> std::vector<std::string> {
  std::vector<std::string> locationNames;
  locationNames.reserve(defaultLocations.size());
  for (const auto& location : defaultLocations) {
    locationNames.push_back(location.name);
  }
  return locationNames;
}();

void LocationPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LocationInfo currentLocationInfo = ctx.locationInfo();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopLocationOverride = ctx.readLoop(Ports::LocationOverride);

  Loop outputLoopLatitude = ctx.copyOutputLoop(Ports::Latitude, inputLoopCount);
  Loop outputLoopLongitude =
      ctx.copyOutputLoop(Ports::Longitude, inputLoopCount);
  Loop outputLoopLocationName =
      ctx.copyOutputLoop(Ports::LocationName, inputLoopCount);

  bool anyUsingRealData = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    Float latitude = 0.;
    Float longitude = 0.;
    std::string locationName;

    const Integer locationIndex =
        valueAtLoopIndex(inputLoopLocationOverride, loopIndex);
    if (locationIndex == CurrentLocationIndex) {
      // Mark that we need real data so that we will request it.
      anyUsingRealData = true;
      // Can only use information if authorized, may be waiting for
      // authorization.
      if (currentLocationInfo.authorized) {
        latitude = currentLocationInfo.latitude;
        longitude = currentLocationInfo.longitude;
        locationName = currentLocationInfo.currentLocationName;
      }
    } else {
      // Default location specified, so use specified information.
      const DefaultLocation& location = defaultLocations[locationIndex];
      latitude = location.latitude;
      longitude = location.longitude;
      locationName = location.name;
    }

    outputLoopLatitude[loopIndex] = latitude;
    outputLoopLongitude[loopIndex] = longitude;
    outputLoopLocationName[loopIndex] = std::move(locationName);
  }

  ctx.writeLoop(Ports::Latitude, std::move(outputLoopLatitude));
  ctx.writeLoop(Ports::Longitude, std::move(outputLoopLongitude));
  ctx.writeLoop(Ports::LocationName, std::move(outputLoopLocationName));

  if (anyUsingRealData) {
    ctx.setNeedsGPS();
    ctx.scheduleOnRunLoopNextFrame(); // We need to keep updating
  }
}

Patch LocationPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::GPS,
      .name = "Location",
      .prototype = "builtin.gps",
      .inputs =
          {
              Port{
                  .name = "Override",
                  .tag = Ports::LocationOverride,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = 0,
                  .editorData =
                      PortEditorData{
                          .enumOptions = defaultLocationNames,
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Latitude",
                  .tag = Ports::Latitude,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::MapCenter},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Longitude",
                  .tag = Ports::Longitude,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::MapCenter},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Name",
                  .tag = Ports::LocationName,
                  .typeInfo = {Type::STRING},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"GPS", "Compass", "Map"},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};
} // namespace diamond::engine
