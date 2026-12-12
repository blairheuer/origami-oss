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

#include "bezier_curve.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/bezier_functions.h>
#include <diamond/foundation/easing_functions.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/utils/dflags.h>
#include <diamond/utils/math.h>
#include "PatchState.h"

namespace diamond::engine {
namespace defaults {
struct ControlPoint {
  static constexpr float _0 = 0.17f;
  static constexpr float _1 = 0.17f;
  static constexpr float _2 = 0.0f;
  static constexpr float _3 = 1.0f;
};

static Port controlPort(PortTag t, float defaultValue) {
  return {
      .tag = t,
      .typeInfo = TypeInfo{Type::FLOAT},
      .defaultValue = defaultValue};
}
} // namespace defaults

#pragma mark - Curve

void BezierCurvePatch::evaluate(IPatchEvaluationContext& ctx) const {
  using diamond::math::epsilonRound;

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopProgress = ctx.readLoop(Ports::VALUE);
  const Loop& inputLoopControl1 = ctx.readLoop(Ports::CONTROL1);
  const Loop& inputLoopControl2 = ctx.readLoop(Ports::CONTROL2);
  const Loop& inputLoopControl3 = ctx.readLoop(Ports::CONTROL3);
  const Loop& inputLoopControl4 = ctx.readLoop(Ports::CONTROL4);

  Loop outputLoop1D;
  Loop outputLoop2D;
  outputLoop1D.reserve(inputLoopCount);
  outputLoop2D.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Float progress = valueAtLoopIndex(inputLoopProgress, loopIndex);

    const BezierCurve c{
        .controlPoint1 =
            {
                valueAtLoopIndex(inputLoopControl1, loopIndex),
                valueAtLoopIndex(inputLoopControl2, loopIndex),
            },
        .controlPoint2 = {
            valueAtLoopIndex(inputLoopControl3, loopIndex),
            valueAtLoopIndex(inputLoopControl4, loopIndex),
        }};

    // 1D
    const auto oneD = c.resolve1DimensionalProgress(progress);
    outputLoop1D.emplace_back(epsilonRound(epsilonRound(oneD, 0.), 1.));

    // 2D
    const auto twoD = c.resolve2DimensionalProgress(progress);
    outputLoop2D.emplace_back(
        (FloatVec2){epsilonRound(epsilonRound(twoD.x, 0.), 1.),
                    epsilonRound(epsilonRound(twoD.y, 0.), 1.)});
  }

  ctx.writeLoop(Ports::ONEDOUTPUT, std::move(outputLoop1D));
  ctx.writeLoop(Ports::TWODOUTPUT, std::move(outputLoop2D));
}

Patch BezierCurvePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CUBIC_BEZIER,
      .name = "Cubic Bezier Curve",
      .prototype = "builtin.cubicBezier",
      .inputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::VALUE,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              defaults::controlPort(
                  Ports::CONTROL1, defaults::ControlPoint::_0),
              defaults::controlPort(
                  Ports::CONTROL2, defaults::ControlPoint::_1),
              defaults::controlPort(
                  Ports::CONTROL3, defaults::ControlPoint::_2),
              defaults::controlPort(
                  Ports::CONTROL4, defaults::ControlPoint::_3),
          },
      .outputs =
          {
              Port{
                  .name = "Progress",
                  .tag = Ports::ONEDOUTPUT,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "2D Progress",
                  .tag = Ports::TWODOUTPUT,
                  .typeInfo = TypeInfo{Type::VEC2},
                  .defaultValue = 0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Cubic", "Bezier", "Animation"},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                  },
          },
  };
};

#pragma mark - Animation

namespace {
struct BezierCurveAnimationPatchState : PatchState {
  bool existedLastFrame_ = false;
  bool smoothing_ = false;
  Value startValue_ = {0};
  Float startTime_ = 0.0;
  Value lastValue_ = {0};
  bool animationsSlowed_ = false;
};
} // namespace

std::unique_ptr<PatchState> BezierCurveAnimationPatch::initialState() const {
  return std::make_unique<BezierCurveAnimationPatchState>();
}

void BezierCurveAnimationPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Float now = ctx.frameTime();
  const Float minimumEpsilon = std::numeric_limits<Float>::epsilon();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);
  const Loop& inputLoopDuration = ctx.readLoop(Ports::DURATION);
  const Loop& inputLoopControl1 = ctx.readLoop(Ports::CONTROL1);
  const Loop& inputLoopControl2 = ctx.readLoop(Ports::CONTROL2);
  const Loop& inputLoopControl3 = ctx.readLoop(Ports::CONTROL3);
  const Loop& inputLoopControl4 = ctx.readLoop(Ports::CONTROL4);

  Loop outputLoop1D = ctx.copyOutputLoop(Ports::ONEDOUTPUT, inputLoopCount);
  Loop outputLoop2D = ctx.copyOutputLoop(Ports::TWODOUTPUT, inputLoopCount);

  bool anySmoothing = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<BezierCurveAnimationPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    const auto existedLastFrame = state->existedLastFrame_;
    state->existedLastFrame_ = true;

    // If we didn't exist on the last frame, then we just jump straight to the
    // end value. This happens on the first frame or when the loop count
    // increases.
    if (!existedLastFrame) {
      const Value& endValue = valueAtLoopIndex(inputLoopValue, loopIndex);
      outputLoop1D[loopIndex] = endValue;
      outputLoop2D[loopIndex] = (FloatVec2){endValue, endValue};
      state->lastValue_ = endValue;
      continue;
    }

    Value startValue;
    Float startTime;
    if (!state->smoothing_ || ctx.anyInputDirty()) {
      startValue = state->lastValue_;
      startTime = now;
    } else {
      startValue = state->startValue_;
      startTime = state->startTime_;
    }

    const Float ctrl1 = valueAtLoopIndex(inputLoopControl1, loopIndex);
    const Float ctrl2 = valueAtLoopIndex(inputLoopControl2, loopIndex);
    const Float ctrl3 = valueAtLoopIndex(inputLoopControl3, loopIndex);
    const Float ctrl4 = valueAtLoopIndex(inputLoopControl4, loopIndex);

    const BezierCurve c{
        .controlPoint1 = {ctrl1, ctrl2}, .controlPoint2 = {ctrl3, ctrl4}};

    const Value& valuePort = valueAtLoopIndex(inputLoopValue, loopIndex);
    const Float endValue = valuePort;
    const Float duration = valueAtLoopIndex(inputLoopDuration, loopIndex);

    Float elapsedTime = now - startTime;

    // If we're switching from not slowed animations, to slowed animations, or
    // the reverse, we reset the start time to what it would've been without the
    // animation slowing applied. This ensures that the animation doesn't jump
    // or look super weird when toggling between the two timespaces.
    if (!state->animationsSlowed_ && Animation::AnimationsSlowed()) {
      startTime =
          (now -
           (elapsedTime * Animation::CurrentAnimationSlowingMultiplier()));
      state->animationsSlowed_ = true;
    } else if (state->animationsSlowed_ && !Animation::AnimationsSlowed()) {
      startTime = (now - (elapsedTime / Animation::AnimationSlowFactor()));
      state->animationsSlowed_ = false;
    }

    // To make animations run slower, we just slow down the elapsed time (or the
    // delta time) depending on the implementation. Here we opt for slowing the
    // elapsed time.
    elapsedTime =
        (now - startTime) / Animation::CurrentAnimationSlowingMultiplier();

    const Float percent =
        duration > minimumEpsilon ? std::min(elapsedTime / duration, 1.0) : 1.0;

    const bool smoothing = (percent < 1.0);
    if (smoothing) {
      // Compute 1D output
      const Float oneDimensionalPercent =
          c.resolve1DimensionalProgress(percent);
      const Float output = ease(
          EasingFunction::Linear, startValue, endValue, oneDimensionalPercent);
      outputLoop1D[loopIndex] = output;
      state->lastValue_ = output;

      // Write 2D output
      const FloatVec2 twoDimensionalPercent =
          c.resolve2DimensionalProgress(percent);
      FloatVec2 twoDimensionalOutput = {
          ease(
              EasingFunction::Linear,
              startValue,
              endValue,
              twoDimensionalPercent.x),
          ease(
              EasingFunction::Linear,
              startValue,
              endValue,
              twoDimensionalPercent.y),
      };
      outputLoop2D[loopIndex] = twoDimensionalOutput;
    } else {
      // Write input directly to 1D output.
      const Value& outputWithSource = valuePort;
      outputLoop1D[loopIndex] = outputWithSource;
      state->lastValue_ = outputWithSource;

      // Write input directly to 2D output.
      Value vectorOutput = Value((FloatVec2){
          (Float)valuePort,
          (Float)outputWithSource,
      });
      if (diamond::flags::trackValueSourcePorts()) {
        vectorOutput.setSourcePortID(valuePort.sourcePortID());
      }
      outputLoop2D[loopIndex] = std::move(vectorOutput);
    }

    state->startValue_ = startValue;
    state->startTime_ = startTime;
    state->smoothing_ = smoothing;

    if (!anySmoothing && state->smoothing_) {
      anySmoothing = true;
    }
  }

  ctx.writeLoop(Ports::ONEDOUTPUT, std::move(outputLoop1D));
  ctx.writeLoop(Ports::TWODOUTPUT, std::move(outputLoop2D));

  // If any still smoothing, then schedule on the next frame to keep running.
  if (anySmoothing) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch BezierCurveAnimationPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CUBIC_BEZIER_ANIMATION,
      .name = "Cubic Bezier Animation",
      .prototype = "builtin.cubicAnimation",
      .inputs =
          {
              Port{
                  .name = "Number",
                  .tag = Ports::VALUE,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Duration",
                  .tag = Ports::DURATION,
                  .typeInfo = TypeInfo{Type::FLOAT, SubtypeFloat::Duration},
                  .defaultValue = 0.4,
              },
              defaults::controlPort(
                  Ports::CONTROL1, defaults::ControlPoint::_0),
              defaults::controlPort(
                  Ports::CONTROL2, defaults::ControlPoint::_1),
              defaults::controlPort(
                  Ports::CONTROL3, defaults::ControlPoint::_2),
              defaults::controlPort(
                  Ports::CONTROL4, defaults::ControlPoint::_3),
          },
      .outputs =
          {
              Port{
                  .tag = Ports::ONEDOUTPUT,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Path",
                  .tag = Ports::TWODOUTPUT,
                  .typeInfo = TypeInfo{Type::VEC2},
                  .defaultValue = 0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Cubic", "Bezier", "Animation"},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                  },
          },
  };
};
} // namespace diamond::engine
