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

#include "MomentumScrollingPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/editor_data.h>
#include "PatchState.h"

namespace diamond::engine {
static const Float velocityTolerance = 0.0001;
static const Float forceTolerance = 0.001;

static const Float inputHisterisis = 0.5;

struct MomentumScrollingPatchState : PatchState {
  Float tension_ = 0.0;
  Float friction_ = 0.0;

  Integer inputSamplesCount_ = 0;
  bool firstFrame_ = true;
  Float inputValue_ = 0.0;

  Float value_ = 0.0;
  Float velocity_ = 0.0;

  // If we're bouncing, then we are attached to a spring at the targetValue_
  bool bouncingStart_ = false;
  bool bouncingEnd_ = true;
  Float targetValue_ = 0.0;

  Float force() const {
    if (bouncingStart_ || bouncingEnd_) {
      return tension_ * (targetValue_ - value_);
    } else {
      return 0.0;
    }
  };

  bool isDone() const {
    return std::abs(force()) < forceTolerance &&
        std::abs(velocity_) < velocityTolerance;
  }
};

std::unique_ptr<PatchState> MomentumScrollingPatch::initialState() const {
  return std::make_unique<MomentumScrollingPatchState>();
};

void MomentumScrollingPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopSampleValue = ctx.readLoop(Ports::SampleValue);
  const Loop& inputLoopInputValue = ctx.readLoop(Ports::InputValue);
  const Loop& inputLoopStartBoundary = ctx.readLoop(Ports::StartBoundary);
  const Loop& inputLoopEndBoundary = ctx.readLoop(Ports::EndBoundary);
  const Loop& inputLoopScrollFriction = ctx.readLoop(Ports::ScrollFriction);
  const Loop& inputLoopRubberBandFriction =
      ctx.readLoop(Ports::RubberBandFriction);
  const Loop& inputLoopRubberBandTension =
      ctx.readLoop(Ports::RubberBandTension);
  const Loop& inputLoopStickToBoundaries =
      ctx.readLoop(Ports::StickToBoundaries);

  Loop outputLoop = ctx.copyOutputLoop(Ports::OutputValue, inputLoopCount);

  const Float dt =
      ctx.frameDeltaTime() / Animation::CurrentAnimationSlowingMultiplier();

  bool anyRunning = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state = static_cast<MomentumScrollingPatchState*>(
        ctx.stateAtLoopIndex(loopIndex));

    const Bool sample = valueAtLoopIndex(inputLoopSampleValue, loopIndex);

    Float currentVelocity = state->velocity_;
    Float currentValue = state->value_;

    Integer inputSamplesCount = state->inputSamplesCount_;
    const bool firstFrame = state->firstFrame_;

    const Float startBoundary =
        valueAtLoopIndex(inputLoopStartBoundary, loopIndex);
    const Float endBoundary = valueAtLoopIndex(inputLoopEndBoundary, loopIndex);

    Float inputValue = valueAtLoopIndex(inputLoopInputValue, loopIndex);
    if (std::isnan(inputValue)) {
      inputValue = 0.0;
    }

    if (firstFrame) {
      // Logical start of scrolling is the endBoundary
      currentValue = endBoundary;
      currentVelocity = 0.0;
    } else if (sample) {
      // TODO: use dirty state here after port lookup diff lands
      if (inputSamplesCount > 0) {
        const Float inputDelta = inputValue - state->inputValue_;
        const Float inputVelocity = inputDelta / dt;
        if (inputSamplesCount == 1) {
          currentVelocity = inputVelocity;
        } else if (inputSamplesCount > 1) {
          currentVelocity = inputHisterisis * currentVelocity +
              (1.0 - inputHisterisis) * inputVelocity;
        }
      } else {
        // Allow tap to stop scrolling
        currentVelocity = 0;
      }
      currentValue = inputValue;
      inputSamplesCount++;
    } else {
      // Really crap integration. Todo: make this legit.

      Float mass = 1.0;
      int n = 8;
      for (int i = 0; i < n; i++) {
        Float force = 0.0;
        if (state->bouncingStart_ || state->bouncingEnd_) {
          force = state->tension_ * (state->targetValue_ - currentValue);
        }

        const Float acceleration =
            force / mass - (state->friction_ / mass) * currentVelocity;
        currentValue += dt / n * currentVelocity;
        currentVelocity += acceleration * dt / n;
      }

      inputSamplesCount = 0;
    }

    const bool inStartBoundary = currentValue <= startBoundary;
    const bool inEndBoundary = currentValue >= endBoundary;

    const bool stickToBoundaries =
        valueAtLoopIndex(inputLoopStickToBoundaries, loopIndex);
    const bool bouncingEnd = !sample &&
        ((state->bouncingEnd_ && stickToBoundaries) || inEndBoundary);
    const bool bouncingStart = !sample && !bouncingEnd &&
        ((state->bouncingStart_ && stickToBoundaries) || inStartBoundary);

    const bool bouncing = bouncingStart || bouncingEnd;

    state->bouncingStart_ = bouncingStart;
    state->bouncingEnd_ = bouncingEnd;
    state->friction_ = bouncing
        ? valueAtLoopIndex(inputLoopRubberBandFriction, loopIndex)
        : valueAtLoopIndex(inputLoopScrollFriction, loopIndex);
    state->tension_ = bouncing ? static_cast<Float>(valueAtLoopIndex(
                                     inputLoopRubberBandTension, loopIndex))
                               : 0.0;
    state->velocity_ = currentVelocity;
    state->value_ = currentValue;
    state->targetValue_ =
        bouncing ? (bouncingStart ? startBoundary : endBoundary) : 0.0;
    state->inputValue_ = inputValue;
    state->inputSamplesCount_ = inputSamplesCount;
    state->firstFrame_ = false;

    const bool done = !sample && state->isDone();
    if (done) {
      state->velocity_ = 0.0;
      // Quiesce to the actual start or end boundary instead of being really
      // close
      if (bouncingStart) {
        state->value_ = startBoundary;
      } else if (bouncingEnd) {
        state->value_ = endBoundary;
      }
    }

    // Write the current value to the output if we don't have a previous value
    outputLoop[loopIndex] = currentValue;

    if (!anyRunning && (sample || !state->isDone())) {
      anyRunning = true;
    }
  }

  ctx.writeLoop(Ports::OutputValue, std::move(outputLoop));

  // Schedule if sampling or not done with momentum.
  if (anyRunning) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch MomentumScrollingPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MOMENTUM_SCROLLING,
      .name = "Momentum Scrolling Engine",
      .prototype = "builtin.momentumScrolling",
      .inputs =
          {
              Port{
                  .name = "Sample Value",
                  .tag = SampleValue,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Value",
                  .tag = InputValue,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Scrolling Friction",
                  .tag = ScrollFriction,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 4.0,
              },
              Port{
                  .name = "Rubber Band Friction",
                  .tag = RubberBandFriction,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 8.0,
              },
              Port{
                  .name = "Start Boundary",
                  .tag = StartBoundary,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = -1.0,
              },
              Port{
                  .name = "End Boundary",
                  .tag = EndBoundary,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = -1.0,
              },
              Port{
                  .name = "Rubber Band Tension",
                  .tag = RubberBandTension,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 100.0,
              },
              Port{
                  .name = "Stick To Boundaries",
                  .tag = StickToBoundaries,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .tag = OutputValue,
                  .typeInfo = TypeInfo{Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagHidden,
                              kEditorDataLibraryInfoTagUnimportant,
                          },
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
};
} // namespace diamond::engine
