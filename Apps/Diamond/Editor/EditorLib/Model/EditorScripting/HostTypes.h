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

#import <optional>

#import <Foundation/Foundation.h>

#import <EditorUtils/DEProspectiveResource.h>
#import <Model/DEIdentifier.h>
#import <Model/DEValue.h>
#import <diamond/foundation/types.h>
#include <diamond/jsiconsole/LoggableHostObject.h>
#include <hermes/hermes.h>

@class DEResourceInfo;

namespace diamond::editor::scripting {
#pragma mark - Resource

/// Class that represents an Origami resource in JS Scripting.
class Resource final : public diamond::js::LoggableHostObject {
public:
  Resource(NSURL *_Nonnull url)
    : prospectiveResource_([DEProspectiveResource resourceWithURL:url liveResource:NO])
    , resourceInfo_(nil) { };

  Resource(NSData *_Nonnull data, NSString *_Nonnull fileName, const DEResourceType type)
    : prospectiveResource_([DEProspectiveResource resourceWithData:data fileName:fileName ofType:type])
    , resourceInfo_(nil) { };

  Resource(DEResourceInfo *_Nonnull info)
    : prospectiveResource_(nil)
    , resourceInfo_(info) { };

  DEProspectiveResource *_Nullable asProspectiveResource() const;

  void promoteToUploadedResource(DEResourceInfo *);

  NSURL *_Nullable getURL() const;

  DEValue *_Nullable asValue() const;

  DEIdentifier opaque() const;

  facebook::jsi::Value get(facebook::jsi::Runtime &, const facebook::jsi::PropNameID &name) override;

  std::vector<facebook::jsi::PropNameID> getPropertyNames(facebook::jsi::Runtime &rt) override;

  std::string jsClassName() const override;

private:
  DEProspectiveResource *_Nullable prospectiveResource_;
  DEResourceInfo *_Nullable resourceInfo_;
};

#pragma mark - Vector

/// Class that represents an Vector value such as Position, Color, etc in JS. It directly interfaces with the vector counterparts in Origami.
class Vector final : public diamond::js::LoggableHostObject {
public:
  Vector(const diamond::engine::Float x, const diamond::engine::Float y)
    : x_(x)
    , y_(y)
    , z_(std::nullopt)
    , w_(std::nullopt) { };

  Vector(const diamond::engine::Float x, const diamond::engine::Float y, const diamond::engine::Float z)
    : x_(x)
    , y_(y)
    , z_(z)
    , w_(std::nullopt) { };

  Vector(const diamond::engine::Float x,
         const diamond::engine::Float y,
         const diamond::engine::Float z,
         const diamond::engine::Float w)
    : x_(x)
    , y_(y)
    , z_(z)
    , w_(w) { };

  DEValue *asValue() const;

  facebook::jsi::Value get(facebook::jsi::Runtime &, const facebook::jsi::PropNameID &name) override;

  std::vector<facebook::jsi::PropNameID> getPropertyNames(facebook::jsi::Runtime &rt) override;

  std::string jsClassName() const override;

  static void installAsGlobalCtor(facebook::jsi::Runtime &rt);
  static std::string wrapperConstructorCode();

private:
  const diamond::engine::Float x_;
  const diamond::engine::Float y_;
  const std::optional<diamond::engine::Float> z_;
  const std::optional<diamond::engine::Float> w_;
};

#pragma mark - Size

/// Class that represents a Size JS. It directly interfaces with the its counterpart in Origami.
class Size final : public diamond::js::LoggableHostObject {
public:
  Size(const diamond::engine::Dimension width, const diamond::engine::Dimension height)
    : width_(width)
    , height_(height) { };

  DEValue *asValue() const;

  facebook::jsi::Value get(facebook::jsi::Runtime &, const facebook::jsi::PropNameID &name) override;

  std::vector<facebook::jsi::PropNameID> getPropertyNames(facebook::jsi::Runtime &rt) override;

  std::string jsClassName() const override;

  static void installAsGlobalCtor(facebook::jsi::Runtime &rt);
  static std::string wrapperConstructorCode();

private:
  const diamond::engine::Dimension width_;
  const diamond::engine::Dimension height_;
};

#pragma mark - OrigamiType

/// Temporarily a catch-all for all the unimplemented types in the bridge between JS Scripting and Origami.
class OrigamiType final : public diamond::js::LoggableHostObject {
public:
  OrigamiType(DEValue *v)
    : value_(v) { };

  DEValue *asValue() const;

  facebook::jsi::Value get(facebook::jsi::Runtime &, const facebook::jsi::PropNameID &name) override;

  std::vector<facebook::jsi::PropNameID> getPropertyNames(facebook::jsi::Runtime &rt) override;

  std::string jsClassName() const override;

private:
  DEValue *value_;
};
} // namespace diamond::editor::scripting
