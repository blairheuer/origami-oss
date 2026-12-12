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

#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
class PhotoLibraryPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Index = 201,
    Photos = 202,
    Error = 203,

    Sort = 301,
    Order = 302,
    MediaType = 303,
    Album = 304,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify client photo library observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

class PhotoAlbumsPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Index = 201,
    Albums = 202,
    Preview = 203,
    Count = 204,
    Error = 205,

    Sort = 301,
    Order = 302,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify client photo library observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

class PhotoMediaInfoPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Asset = 100,

    Image = 204,
    Video = 205,
    NaturalSize = 201,
    isPlayable = 202,
    isFavorite = 203,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify client photo library observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
