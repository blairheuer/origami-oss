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

#include <optional>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/PatchEvaluationCondition_generated.h>
#include <diamond/foundation/PatchObservedEvent_generated.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/render_state.h>
#include <diamond/foundation/type_info.h>
#include <folly/container/F14Set-fwd.h>
#include "../evaluator/IPatchEvaluationContext.h"

#define PATCH_PROTOTYPE_USES_STATE                                         \
  [[nodiscard]] std::unique_ptr<PatchState> initialState() const override; \
  [[nodiscard]] bool usesState() const override {                          \
    return true;                                                           \
  }

#define PATCH_PROTOTYPE_ALWAYS_NEEDS_EVALUATE                      \
  [[nodiscard]] PatchEvaluationCondition evaluationCondition(void) \
      const override {                                             \
    return PatchEvaluationCondition::Always;                       \
  }

namespace diamond::engine {
struct PatchState;

class PatchPrototype {
 public:
  virtual ~PatchPrototype();

  // If you want to run Always or Never, you need to override this method.
  [[nodiscard]] virtual PatchEvaluationCondition evaluationCondition(
      void) const {
    return PatchEvaluationCondition::Dynamic;
  }

  /// Returns the port tag for the layer port. A return value of 0 indicates
  /// that there is no port tag that loops this patch.
  [[nodiscard]] virtual PortTag loopedByLayerPortTag(void) const;

  /// Enumerates the events observed by this patch prototype.
  void enumerateObservedEvents(
      const std::function<void(const PatchObservedEvent observedEvent)>&
          callback) const;

  /// Returns whether this patch prototype observes the given event.
  [[nodiscard]] bool observesEvent(
      const PatchObservedEvent observedEvent) const;

  /// Returns whether this patch prototype returns a DataChannel connection.
  /// This is some type of Connect patch that we must clean up when deleted.
  /// Defaults to false.
  [[nodiscard]] virtual bool providesDataChannelConnection(void) const;

 private:
  // Returns the set of observed events for this patch.
  virtual const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const;

 public:
  // Implement this to do the execution of your patch
  virtual void evaluate(IPatchEvaluationContext& ctx) const = 0;

  // Returns the patches for this patch prototype.
  [[nodiscard]] const std::vector<Patch>& patches(void) const;

  // Returns the builtin for this patch prototype.
  [[nodiscard]] Builtin builtin(void) const;

 protected:
  // Implement this to describe your inputs and outputs
  [[nodiscard]] virtual std::vector<Patch> prototypePatches(void) const;

  // Legacy option: just define one prototype
  [[nodiscard]] virtual Patch prototypePatch(void) const;

 public:
  // If you need to have state, provide an initial state here.
  [[nodiscard]] virtual std::unique_ptr<PatchState> initialState() const;

  // If you need to have state, override to return true.
  [[nodiscard]] virtual bool usesState() const;

  // Conveniences

  // Build a binary operator patch prototype based on the given name
  static Patch binary_prototype(
      const Builtin builtin,
      const std::string& name,
      PortTag outputTag,
      Value defaultOutput,
      Type inputType,
      Subtype inputSubtype,
      Type outputType,
      const Array<std::string>& replaceable,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags,
      const std::string& category);
  static Patch unary_prototype(
      const Builtin builtin,
      const std::string& name,
      PortTag outputTag,
      Value defaultOutput,
      Type inputType,
      Subtype inputSubtype,
      Type outputType,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags,
      const std::string& category);

 private:
  /// Lazy loaded patches from subclass implementations of prototypePatches()
  /// with some cleanup/adjustments applied.
  mutable std::vector<Patch> patches_;
};

// A struct specialzed on the input type. The () operator resolves whether its
// first argument supports the given type and either executes it or does
// nothing.
template <enum Type T, Subtype S = 0>
struct call_if_type_supported {
  template <class Subclass>
  typename std::enable_if<Subclass::template supports<T, S>::value>::type
  operator()(Subclass& instance, IPatchEvaluationContext& ctx) {
    instance.template evaluateType<T, S>(ctx);
  }

  template <class Subclass>
  typename std::enable_if<!(Subclass::template supports<T, S>::value)>::type
  operator()(Subclass& /* instance */, IPatchEvaluationContext& /* ctx */) {
    // Do nothing
  }
};

// Unforturtunate boilerplate for now. Figure out how to remove.
#define SUPPORTS_TYPE_VARIANCE(supportsStruct)                      \
  template <enum Type T, Subtype S = 0>                             \
  using supports = supportsStruct<T, S>;                            \
  template <enum Type T, Subtype S = 0>                             \
  using if_supported = typename std::                               \
      enable_if<supports<T, S>::value, std::optional<Patch>>::type; \
  template <enum Type T, Subtype S = 0>                             \
  using not_supported = typename std::                              \
      enable_if<!supports<T, S>::value, std::optional<Patch>>::type

template <class Subclass>
class PatchMultiPrototype : public PatchPrototype {
 public:
  // Expect clients to override Patches instead
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override {
    std::vector<Patch> patches;
    auto push_if = [&patches](std::optional<Patch> p) {
      if (p.has_value()) {
        patches.push_back(*p);
      }
    };

    const Subclass* s = static_cast<const Subclass*>(this);

    push_if(s->template prototypeByType<Type::FLOAT>());
    push_if(s->template prototypeByType<
            Type::FLOAT,
            to_underlying(SubtypeFloat::Percent)>());
    push_if(s->template prototypeByType<Type::VEC2>());
    push_if(s->template prototypeByType<
            Type::VEC2,
            to_underlying(SubtypeFloat::Anchor)>());
    push_if(s->template prototypeByType<
            Type::VEC2,
            to_underlying(SubtypeFloat::Position)>());
    push_if(s->template prototypeByType<
            Type::VEC2,
            to_underlying(SubtypeFloat::Size)>());
    push_if(s->template prototypeByType<
            Type::VEC2,
            to_underlying(SubtypeFloat::MapCenter)>());
    push_if(s->template prototypeByType<
            Type::VEC2,
            to_underlying(SubtypeFloat::MapSpan)>());
    push_if(s->template prototypeByType<Type::VEC3>());
    push_if(s->template prototypeByType<Type::VEC4>());
    push_if(s->template prototypeByType<
            Type::VEC4,
            to_underlying(SubtypeFloat::Edges)>());
    push_if(s->template prototypeByType<
            Type::VEC4,
            to_underlying(SubtypeFloat::CornerRadius)>());
    push_if(s->template prototypeByType<Type::BOOLEAN>());
    push_if(s->template prototypeByType<
            Type::BOOLEAN,
            to_underlying(SubtypeBool::Pulse)>());
    push_if(s->template prototypeByType<Type::INTEGER>());
    push_if(s->template prototypeByType<Type::IMAGE>());
    push_if(s->template prototypeByType<Type::VIDEO>());
    push_if(s->template prototypeByType<Type::SOUND>());
    push_if(s->template prototypeByType<Type::PATH>());
    push_if(s->template prototypeByType<Type::UNSTRUCTURED>());
    push_if(s->template prototypeByType<
            Type::UNSTRUCTURED,
            to_underlying(SubtypeUnstructured::LayerID)>());
    push_if(s->template prototypeByType<Type::STRING>());
    push_if(s->template prototypeByType<Type::DATAFILE>());
    push_if(s->template prototypeByType<Type::SCRIPT>());
    push_if(s->template prototypeByType<Type::TEXT_ATTRIBUTES>());
    push_if(s->template prototypeByType<Type::DIMENSION>());
    push_if(s->template prototypeByType<Type::DIMENSION_VEC2>());
    push_if(s->template prototypeByType<Type::SPACING>());
    push_if(s->template prototypeByType<Type::SPACING_VEC2>());
    push_if(s->template prototypeByType<Type::KEYFRAMES>());
    push_if(s->template prototypeByType<Type::PHOTO_LIBRARY_ASSET>());
    push_if(s->template prototypeByType<Type::SPARK_EFFECT>());
    push_if(s->template prototypeByType<Type::LAYER_EFFECTS>());
    push_if(s->template prototypeByType<Type::LOTTIE_ANIMATION>());
    push_if(s->template prototypeByType<Type::MODEL_3D>());
    push_if(s->template prototypeByType<
            Type::PATCH_INDEX_PATH,
            to_underlying(SubtypePatchIndexPath::Connection)>());
    push_if(s->template prototypeByType<Type::RAW_DATA>());
    push_if(s->template prototypeByType<
            Type::COLOR,
            to_underlying(SubtypeColor::SolidOnly)>());
    push_if(s->template prototypeByType<Type::COLOR>());

    return patches;
  }

  // Implement this to do the execution of your patch
  void evaluate(IPatchEvaluationContext& ctx) const override {
    // Branch based on the type of the port we're interested in
    const TypeInfo& typeInfo = ctx.typeInfo();

    const Subclass& derived = *static_cast<const Subclass*>(this);

    switch (typeInfo.type) {
      case Type::FLOAT: {
        const SubtypeFloat subtype =
            static_cast<SubtypeFloat>(typeInfo.subtype);
        switch (subtype) {
          case SubtypeFloat::Percent:
            return call_if_type_supported<
                Type::FLOAT,
                to_underlying(SubtypeFloat::Percent)>()(derived, ctx);
          case SubtypeFloat::Position:
            return call_if_type_supported<
                Type::FLOAT,
                to_underlying(SubtypeFloat::Position)>()(derived, ctx);
          case SubtypeFloat::Size:
            return call_if_type_supported<
                Type::FLOAT,
                to_underlying(SubtypeFloat::Size)>()(derived, ctx);
          case SubtypeFloat::Generic:
          case SubtypeFloat::Rotation:
          case SubtypeFloat::Anchor:
          case SubtypeFloat::Duration:
          case SubtypeFloat::Angle:
          case SubtypeFloat::Pitch:
          case SubtypeFloat::Pan:
          case SubtypeFloat::CharacterSpacing:
          case SubtypeFloat::Edges:
          case SubtypeFloat::CornerRadius:
          case SubtypeFloat::MapCenter:
          case SubtypeFloat::MapSpan:
          case SubtypeFloat::Color:
          default:
            return call_if_type_supported<Type::FLOAT>()(derived, ctx);
        }
      } break;
      case Type::VEC2: {
        const SubtypeFloat subtype =
            static_cast<SubtypeFloat>(typeInfo.subtype);
        switch (subtype) {
          case SubtypeFloat::Anchor:
            return call_if_type_supported<
                Type::VEC2,
                to_underlying(SubtypeFloat::Anchor)>()(derived, ctx);
          case SubtypeFloat::Size:
            return call_if_type_supported<
                Type::VEC2,
                to_underlying(SubtypeFloat::Size)>()(derived, ctx);
          case SubtypeFloat::Position:
            return call_if_type_supported<
                Type::VEC2,
                to_underlying(SubtypeFloat::Position)>()(derived, ctx);
          case SubtypeFloat::MapCenter:
            return call_if_type_supported<
                Type::VEC2,
                to_underlying(SubtypeFloat::MapCenter)>()(derived, ctx);
          case SubtypeFloat::MapSpan:
            return call_if_type_supported<
                Type::VEC2,
                to_underlying(SubtypeFloat::MapSpan)>()(derived, ctx);
          case SubtypeFloat::Generic:
          case SubtypeFloat::Rotation:
          case SubtypeFloat::Percent:
          case SubtypeFloat::Duration:
          case SubtypeFloat::Angle:
          case SubtypeFloat::Pitch:
          case SubtypeFloat::Pan:
          case SubtypeFloat::CharacterSpacing:
          case SubtypeFloat::Edges:
          case SubtypeFloat::CornerRadius:
          case SubtypeFloat::Color:
          default:
            return call_if_type_supported<Type::VEC2>()(derived, ctx);
        }
      } break;
      case Type::VEC3:
        return call_if_type_supported<Type::VEC3>()(derived, ctx);
      case Type::VEC4: {
        const SubtypeFloat subtype =
            static_cast<SubtypeFloat>(typeInfo.subtype);
        switch (subtype) {
          case SubtypeFloat::Position:
            return call_if_type_supported<
                Type::VEC4,
                to_underlying(SubtypeFloat::Position)>()(derived, ctx);
          case SubtypeFloat::Edges:
            return call_if_type_supported<
                Type::VEC4,
                to_underlying(SubtypeFloat::Edges)>()(derived, ctx);
          case SubtypeFloat::CornerRadius:
            return call_if_type_supported<
                Type::VEC4,
                to_underlying(SubtypeFloat::CornerRadius)>()(derived, ctx);
          case SubtypeFloat::Generic:
          case SubtypeFloat::Size:
          case SubtypeFloat::Rotation:
          case SubtypeFloat::Anchor:
          case SubtypeFloat::Percent:
          case SubtypeFloat::Duration:
          case SubtypeFloat::Angle:
          case SubtypeFloat::Pitch:
          case SubtypeFloat::Pan:
          case SubtypeFloat::CharacterSpacing:
          case SubtypeFloat::MapCenter:
          case SubtypeFloat::MapSpan:
          case SubtypeFloat::Color:
          default:
            return call_if_type_supported<Type::VEC4>()(derived, ctx);
        }
      } break;
      case Type::BOOLEAN: {
        const SubtypeBool subtype = static_cast<SubtypeBool>(typeInfo.subtype);
        switch (subtype) {
          case SubtypeBool::Pulse:
            return call_if_type_supported<
                Type::BOOLEAN,
                to_underlying(SubtypeBool::Pulse)>()(derived, ctx);
          case SubtypeBool::Generic:
          default:
            return call_if_type_supported<Type::BOOLEAN>()(derived, ctx);
        }
      } break;
      case Type::INTEGER:
        return call_if_type_supported<Type::INTEGER>()(derived, ctx);
      case Type::IMAGE:
        return call_if_type_supported<Type::IMAGE>()(derived, ctx);
      case Type::VIDEO:
        return call_if_type_supported<Type::VIDEO>()(derived, ctx);
      case Type::SOUND:
        return call_if_type_supported<Type::SOUND>()(derived, ctx);
      case Type::MODEL_3D:
        return call_if_type_supported<Type::MODEL_3D>()(derived, ctx);
      case Type::PATH:
        return call_if_type_supported<Type::PATH>()(derived, ctx);
      case Type::PATCH_INDEX_PATH: {
        const SubtypePatchIndexPath subtype =
            static_cast<SubtypePatchIndexPath>(typeInfo.subtype);
        switch (subtype) {
          case SubtypePatchIndexPath::Connection:
            return call_if_type_supported<
                Type::PATCH_INDEX_PATH,
                to_underlying(SubtypePatchIndexPath::Connection)>()(
                derived, ctx);
          case SubtypePatchIndexPath::Generic:
          default:
            return call_if_type_supported<Type::PATCH_INDEX_PATH>()(
                derived, ctx);
        }
      } break;
      case Type::STRING:
        return call_if_type_supported<Type::STRING>()(derived, ctx);
      case Type::DATAFILE:
        return call_if_type_supported<Type::DATAFILE>()(derived, ctx);
      case Type::SCRIPT:
        return call_if_type_supported<Type::SCRIPT>()(derived, ctx);
      case Type::KEYFRAMES:
        return call_if_type_supported<Type::KEYFRAMES>()(derived, ctx);
      case Type::PHOTO_LIBRARY_ASSET:
        return call_if_type_supported<Type::PHOTO_LIBRARY_ASSET>()(
            derived, ctx);
      case Type::SPARK_EFFECT:
        return call_if_type_supported<Type::SPARK_EFFECT>()(derived, ctx);
      case Type::LOTTIE_ANIMATION:
        return call_if_type_supported<Type::LOTTIE_ANIMATION>()(derived, ctx);
      case Type::LAYER_EFFECTS:
        return call_if_type_supported<Type::LAYER_EFFECTS>()(derived, ctx);
      case Type::UNSTRUCTURED: {
        const SubtypeUnstructured subtype =
            static_cast<SubtypeUnstructured>(typeInfo.subtype);
        switch (subtype) {
          case SubtypeUnstructured::LayerID:
            return call_if_type_supported<
                Type::UNSTRUCTURED,
                to_underlying(SubtypeUnstructured::LayerID)>()(derived, ctx);
          case SubtypeUnstructured::Font:
          case SubtypeUnstructured::Generic:
          default:
            return call_if_type_supported<Type::UNSTRUCTURED>()(derived, ctx);
        }
      } break;
      case Type::DIMENSION:
        return call_if_type_supported<Type::DIMENSION>()(derived, ctx);
      case Type::DIMENSION_VEC2:
        return call_if_type_supported<Type::DIMENSION_VEC2>()(derived, ctx);
      case Type::SPACING:
        return call_if_type_supported<Type::SPACING>()(derived, ctx);
      case Type::SPACING_VEC2:
        return call_if_type_supported<Type::SPACING_VEC2>()(derived, ctx);
      case Type::TEXT_ATTRIBUTES:
        return call_if_type_supported<Type::TEXT_ATTRIBUTES>()(derived, ctx);
      case Type::RAW_DATA:
        return call_if_type_supported<Type::RAW_DATA>()(derived, ctx);
      case Type::COLOR: {
        const SubtypeColor subtype =
            static_cast<SubtypeColor>(typeInfo.subtype);
        switch (subtype) {
          case SubtypeColor::SolidOnly:
            return call_if_type_supported<
                Type::COLOR,
                to_underlying(SubtypeColor::SolidOnly)>()(derived, ctx);
          case SubtypeColor::Generic:
          default:
            return call_if_type_supported<Type::COLOR>()(derived, ctx);
        }
      } break;
      default:
        // Unknown or unhandled type/subtype.
        DEReportCStringMustFix(
            "Builtins:prototype: Unrecognized type: %hhu.", typeInfo.type);
        return;
    }
  }
};
} // namespace diamond::engine
