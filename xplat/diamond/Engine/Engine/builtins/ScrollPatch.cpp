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

#include "ScrollPatch.h"

#include <algorithm>
#include <cmath>

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/animation.h>
#include <diamond/foundation/easing_functions.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/touch.h>
#include <diamond/utils/math.h>
#include <folly/MapUtil.h>
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"

/**
 NB: These were derived from (Spring Speed: 5, Spring Bounciness: 0, Mass: 1)
 using the Bouncy Converter Patch. Spring Speed 5 with no Bounciness is pretty
 much UIKit rubberbanding.
 */
const double UIKitScrollViewRubberBandingFriction = 26.70619f;
const double UIKitScrollViewRubberBandingTension = 193.41441f;
const double UIKitScrollViewRubberBandingMass = 1.0f;

namespace diamond::engine {
using namespace math;
using namespace shortcut;

enum TouchesState {
  TOUCHES_NONE,
  TOUCHES_BEGAN,
  TOUCHES_MOVED,
  TOUCHES_ENDED,
};

enum LockedDirection {
  LockedDirectionNone,
  LockedDirectionVertical,
  LockedDirectionHorizontal,
};

enum ScrollStyle {
  ScrollStyleNone,
  ScrollStyleFree,
  ScrollStylePaged,
};

enum JumpStyle {
  JumpStyleAnimated,
  JumpStyleInstant,
};

enum DecelerationRate {
  DecelerationRateNormal,
  DecelerationRateFast,
};

struct ScrollSettings {
  bool directionalLockEnabled = true;
  JumpStyle jumpStyleX = JumpStyleInstant;
  JumpStyle jumpStyleY = JumpStyleInstant;
  float jumpPositionX = 0.0f;
  float jumpPositionY = 0.0f;
  bool jumpX = false;
  bool jumpY = false;
  FloatVec2 pagePadding = FloatVec2Zero;
  FloatVec2 pageSize = FloatVec2Zero;
  FloatVec2 contentSize = FloatVec2Zero;
  DecelerationRate decelerationRate;
};

static std::vector<std::string> ScrollStyleStrings() {
  return {"Off", "Free", "Paging"};
}

static std::vector<std::string> JumpTypeStrings() {
  return {"Animated", "Instant"};
}

static std::vector<std::string> DecelerationRateStrings(void) {
  return {"Normal", "Fast"};
}

static const float kScrollPatchTolerance = 0.01f;
static const float kJumpAnimationDuration = 0.30f;
static const float kRubberBandConstant = 0.55f;

/**
 We were having some issues with momentum scrolling often not happening because
 we were determining if we should have it based on the delta between the last
 two touch points. But because we sample these at 60 fps, the last two might
 have been recorded at the same point but the user did have some momentum going.
 This resulted in the scrolling feeling very sticky relative to real scrolling.

 To make momentum MORE likely to happen, we now look at
 kPreviousTouchLocationCount touches before the last one take a weighted average
 of the velocity between those touches, weighting more recent velocities higher.
 This avoids just taking the velocity between the last two touches and ending up
 with them very close together and killing momentum. The value below for this
 was chosen based on what felt good, not based on any math.

 But we also want the momentum to stop when the user lifts after trying to stop
 moving, so to counter this had have it LESS likely to happen, we also have a
 threshold for velocity under which we will not trigger momentum scrolling. So
 if the computed velocity is less than
 kMinimumVelocityForPreviousTouchLocations, then it will clamp to zero to make
 it stop. The value for this also was chosen based on what felt good, not based
 on any math.
 */
static const size_t kPreviousTouchLocationCount = 6;
static const Float kMinimumVelocityForPreviousTouchLocations = 1.;

inline std::vector<Touch> filter_touches(
    std::vector<Touch> const& touches,
    const PatchIndexPath& layerPath,
    const FloatVec2 layerSize);

inline FloatVec4 scroll_boundaries(
    const FloatVec2 layerSize,
    const FloatVec2 pageSize,
    const FloatVec2 parentLayerSize,
    FloatVec2 containerSize,
    FloatVec2 anchorPoint,
    const FloatVec2 position,
    const FloatVec2 velocity,
    const float dt,
    const bool pagingEnabledX,
    const bool pagingEnabledY,
    const FloatVec2 pagePadding,
    const FloatVec2 edgePadding,
    int& currentPageX,
    int& currentPageY,
    bool& changedPage);

inline struct ScrollSettings scroll_settings_from_unstructured(
    const Unstructured& data);

struct ScrollPatchState : PatchState {
  FloatVec2 touchInitialPosition = FloatVec2Zero;
  FloatVec2 position = FloatVec2Zero;
  FloatVec2 translation = FloatVec2Zero;
  FloatVec2 velocity = FloatVec2Zero;
  std::vector<Touch> touches;
  TouchesState touchesState = TOUCHES_NONE;
  float touchTimestamp = 0.0f;
  Bool isRubberBanding = false;
  SpringSolver2d springSolver = SpringSolver2d(0.0f, 0.0f);
  LockedDirection lockedDirection = LockedDirectionNone;
  FloatVec2 jumpOffsetRemaining = FloatVec2Zero;
  FloatVec2 jumpOffset = FloatVec2Zero;
  FloatVec2 startingJumpPosition = FloatVec2Zero;
  int currentPageX = 0;
  int currentPageY = 0;

  bool changedPage = false;

  bool hasSetScrollPatchSettings = false;
  ScrollSettings scrollSettings = {
      .directionalLockEnabled = true,
  };

  void setTouchLocation(FloatVec2 updatedTouchLocation) {
    // Store the touch in our previous touches and only keep the number
    // of touches that we desire to track.
    previousTouchLocations_.push_back(updatedTouchLocation);
    if (previousTouchLocations_.size() > kPreviousTouchLocationCount) {
      previousTouchLocations_.pop_front();
    }

    touchLocation_ = std::move(updatedTouchLocation);
  }

  const FloatVec2& touchLocation(void) const {
    return touchLocation_;
  }

  void clearTouchLocation(void) {
    touchLocation_ = FloatVec2Zero;
    previousTouchLocations_.clear();
  }

  FloatVec2 velocityForPreviousTouchLocations(const Float dt) const {
    FloatVec2 result = FloatVec2Zero;

    // We will generate a weighted average of the last velocities between the
    // previous points, weighting newer samples more heavily. This avoids us
    // losing momentum when the last touches are close together (or the same)
    // but also avoids having too much momentum if older touches are very far.
    Float weightSum = 0.;
    if (const size_t touchCount = previousTouchLocations_.size();
        touchCount >= 2) {
      for (size_t idx = 1; idx < touchCount; ++idx) {
        const Float weight =
            static_cast<Float>(idx) / static_cast<Float>(touchCount - 1);
        const FloatVec2& previousTouch = previousTouchLocations_.at(idx - 1);
        const FloatVec2& currentTouch = previousTouchLocations_.at(idx);
        const FloatVec2 currentVelocity = (currentTouch - previousTouch) / dt;
        result.x += currentVelocity.x * weight;
        result.y += currentVelocity.y * weight;
        weightSum += weight;
      }
      result.x /= weightSum;
      result.y /= weightSum;
    }

    // If the velocity is small, we want to ignore it, to avoid a slight
    // shift when ending the scroll. Do this in x and y independently.
    if (fabs(result.x) < kMinimumVelocityForPreviousTouchLocations) {
      result.x = 0.;
    }
    if (fabs(result.y) < kMinimumVelocityForPreviousTouchLocations) {
      result.y = 0.;
    }

    return result;
  }

 private:
  FloatVec2 touchLocation_ = FloatVec2Zero;
  std::deque<FloatVec2> previousTouchLocations_;
};

std::unique_ptr<PatchState> ScrollPatch::initialState() const {
  auto initialState = std::make_unique<ScrollPatchState>();
  initialState->springSolver.setConstants(
      UIKitScrollViewRubberBandingTension,
      UIKitScrollViewRubberBandingFriction,
      UIKitScrollViewRubberBandingMass);
  initialState->springSolver.setThreshold(kScrollPatchTolerance);
  return initialState;
}

float ScrollPatch::rubberBand(
    float t,
    float dt,
    float p,
    float* v,
    SpringSolver2d* springSolver) {
  if (FloatsEqual(p, 0.0f) && FloatsEqual(*v, 0.0f)) {
    return 0.0f;
  }

  // POP's SpringSolver expects a positive value for p (distance) and a negative
  // value for v (velocity), so we flip p to positive and v to negative if
  // needed.
  const bool pIsNegative = (p < 0.0f);
  if (pIsNegative) {
    p *= -1.0f;
  } else {
    *v *= -1.0f;
  }

  SSState<FloatVec2> state;
  state.p = FloatVec2{p, 0.0f};
  state.v = FloatVec2{*v, 0.0f};
  springSolver->advance(state, t, dt);

  *v = state.v.x;
  p = state.p.x;

  // Make p negative again (if need be).
  if (pIsNegative) {
    p *= -1.0f;
  } else {
    *v *= -1.0f;
  }

  if (fabs(p) < 0.50f) {
    p = 0.0f;
    *v = 0.0f;
  }

  if (fabs(*v) < 0.50f) {
    *v = 0.0f;
  }

  if (isnan(*v)) {
    *v = 0.0f;
  }

  return p;
}

static float deceleration(const DecelerationRate decelerationRate) {
  switch (decelerationRate) {
    case DecelerationRateFast:
      return 0.99f; // Fast UIScrollView decay constant
    case DecelerationRateNormal:
    default:
      return 0.998f; // Normal UIScrollView decay constant
  }
}

// Sourced from POPDecayAnimationInternal.h.
float ScrollPatch::decayScroll(
    float dt,
    float p,
    float* v,
    const float deceleration) {
  dt *= 1000.0f;

  // Exponential decay.
  float kv = powf(deceleration, dt);
  float kx = deceleration * (1.0f - kv) / (1.0f - deceleration);

  // Decay the velocity and offset the position based on the amount of the time
  // has passed.
  float v0 = *v / 1000.0f; // Starting velocity.
  *v = v0 * kv * 1000.0f; // Decayed velocity.
  if (FloatsEqualWithTolerance(*v, 0.0f, kScrollPatchTolerance)) {
    *v = 0.0f;
  }

  // Decayed position.
  p = p + v0 * kx;

  return p;
}

inline static bool touchesHitLayerPath(
    const std::vector<Touch>& touches,
    const PatchIndexPath& layerPath) {
  for (const auto& t : touches) {
    if (t.doesHit(layerPath)) {
      return true;
    }
  }
  return false;
}

inline static bool scrollVec2IsNonZero(const FloatVec2& vec2) {
  return !FloatsEqualWithTolerance(
             static_cast<float>(vec2.x), 0.0f, kScrollPatchTolerance) ||
      !FloatsEqualWithTolerance(
          static_cast<float>(vec2.y), 0.0f, kScrollPatchTolerance);
}

static inline bool greaterThanSignificantZero(const Float v) {
  return (
      !FloatsEqualWithTolerance(
          static_cast<float>(v), 0.0f, kScrollPatchTolerance) &&
      v > 0.0f);
}

void ScrollPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const FrameNumber frameNumber = ctx.frameNumber();
  const Float dt =
      ctx.frameDeltaTime() / Animation::CurrentAnimationSlowingMultiplier();
  const Float time = ctx.frameTime();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopLayerID = ctx.readLoop(Ports::LayerID);
  const Loop& inputLoopScrollXStyle = ctx.readLoop(Ports::ScrollXStyle);
  const Loop& inputLoopScrollYStyle = ctx.readLoop(Ports::ScrollYStyle);
  const Loop& inputLoopScrollSettings = ctx.readLoop(Ports::ScrollSettings);

  Loop outputLoopPositionX =
      ctx.copyOutputLoop(Ports::PositionX, inputLoopCount);
  Loop outputLoopPositionY =
      ctx.copyOutputLoop(Ports::PositionY, inputLoopCount);
  Loop outputLoopPageX = ctx.copyOutputLoop(Ports::PageX, inputLoopCount);
  Loop outputLoopPageY = ctx.copyOutputLoop(Ports::PageY, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<ScrollPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
    const auto layerPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopLayerID, loopIndex);

    // If not enabled and not just disabled, clear the state and then bail.
    if (!enabled) {
      if (ctx.isDirtyAtLoopIndex(Ports::Enable, loopIndex)) {
        // Clear the state except the one regarding the current page.
        // The page should still be kept even after the scroll is disabled.
        ctx.clearObservedLayerPath(loopIndex);
        state->clearTouchLocation();
        state->touchInitialPosition = FloatVec2Zero;
        state->translation = FloatVec2Zero;
        state->velocity = FloatVec2Zero;
        state->touches = {};
        state->touchesState = TOUCHES_NONE;
        state->touchTimestamp = 0.0f;
        state->isRubberBanding = false;
        state->lockedDirection = LockedDirectionNone;
        state->jumpOffsetRemaining = FloatVec2Zero;
        state->jumpOffset = FloatVec2Zero;
        state->startingJumpPosition = FloatVec2Zero;
        state->springSolver.reset();
        outputLoopPositionX[loopIndex] = state->position.x;
        outputLoopPositionY[loopIndex] = state->position.y;
      }
      continue;
    }

    if (enabled) {
      ctx.setObservedLayerPath(layerPath, loopIndex);
    }

    // If we don't have a layer to scroll, there's no sense in evaluating the
    // scroll.
    if (layerPath.empty()) {
      continue;
    }

    // If we don't have a parent layer to contain the scroll, or it has a zero
    // height or zero width, there's no sense in evaluating the scroll.
    const auto& layerInfo = ctx.getLayerMustCheckIfValid(layerPath);
    if (layerInfo.isValid()) {
      const auto& parentLayerInfo =
          ctx.getLayerMustCheckIfValid(layerInfo.parentLayerPath);
      if (parentLayerInfo.isValid()) {
        const FloatVec2& containerSize = parentLayerInfo.size;
        if (FloatsEqualWithTolerance(
                static_cast<float>(containerSize.x),
                0.0f,
                kScrollPatchTolerance) ||
            FloatsEqualWithTolerance(
                static_cast<float>(containerSize.y),
                0.0f,
                kScrollPatchTolerance)) {
          continue;
        }
      }
    }

    // NOTE: We potentially update scroll settings here before checking below.
    if (ctx.isDirtyAtLoopIndex(Ports::ScrollSettings, loopIndex) ||
        !state->hasSetScrollPatchSettings) {
      const Value& scrollSettingsValue =
          valueAtLoopIndex(inputLoopScrollSettings, loopIndex);
      const auto uu = scrollSettingsValue.asUnstructuredRefOrCopy();
      const auto& scrollSettingsUnstructuredMap = uu.unstructured.asMap();
      // If we have settings, use them.
      if (scrollSettingsUnstructuredMap != Unstructured::emptyMap()) {
        state->scrollSettings =
            scroll_settings_from_unstructured(scrollSettingsUnstructuredMap);
        state->hasSetScrollPatchSettings = true;
      } else {
        // If we don't, reset things to their defaults.
        const ScrollPatchState initialState;
        state->scrollSettings = initialState.scrollSettings;
        state->hasSetScrollPatchSettings = false;
      }
    }

    const struct ScrollSettings& scrollSettings = state->scrollSettings;

    // Determine whether we need to evaluate.
    if (frameNumber <= 2) {
      // If this is the first frame, we configure the initial position of the
      // layer. If it's the second, we need to consult any layers that have been
      // laid out using layout.
    } else if (
        (scrollSettings.jumpX || scrollSettings.jumpY) ||
        scrollVec2IsNonZero(state->jumpOffsetRemaining)) {
      // If the patch is asked to jump, it should execute.
    } else if (touchesHitLayerPath(ctx.touches(), layerPath)) {
      // Evaluate when touches pertain the layer associated with the scroll.
    } else if (
        (state->touchesState == TOUCHES_MOVED) ||
        (state->touchesState == TOUCHES_ENDED) ||
        scrollVec2IsNonZero(state->velocity) || state->isRubberBanding) {
      // Evaluate if touches that were in a moved or ended state, velocity, or
      // rubberbanding left.
    } else {
      continue; // No reason to evaluate.
    }

    FloatVec2 layerSize = FloatVec2Zero;
    FloatVec2 containerSize = FloatVec2Zero;
    FloatVec2 anchorPoint = FloatVec2Zero;
    FloatVec2 edgePadding = FloatVec2Zero;
    if (layerInfo.isValid()) {
      layerSize = layerInfo.size;
      anchorPoint = layerInfo.relativeTo;
      if (layerInfo.yogaNode != nullptr) {
        edgePadding = (FloatVec2){
            YGNodeLayoutGetPadding(layerInfo.yogaNode, YGEdgeLeft) +
                YGNodeLayoutGetPadding(layerInfo.yogaNode, YGEdgeRight),
            YGNodeLayoutGetPadding(layerInfo.yogaNode, YGEdgeTop) +
                YGNodeLayoutGetPadding(layerInfo.yogaNode, YGEdgeBottom),
        };
      }

      const auto& parentLayerInfo =
          ctx.getLayerMustCheckIfValid(layerInfo.parentLayerPath);
      if (parentLayerInfo.isValid()) {
        containerSize = parentLayerInfo.size;
      }
    }
    FloatVec2 pageSize = containerSize;
    FloatVec2 originalContainerSize = containerSize;

    const std::vector<Touch> previousTouches = state->touches;
    const std::vector<Touch> touches =
        filter_touches(ctx.touches(), layerPath, layerSize);

    const size_t previousNumberOfTouches = previousTouches.size();
    const size_t numberOfTouches = touches.size();

    const enum ScrollStyle scrollXStyle =
        static_cast<enum ScrollStyle>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopScrollXStyle, loopIndex)));
    const enum ScrollStyle scrollYStyle =
        static_cast<enum ScrollStyle>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopScrollYStyle, loopIndex)));
    const bool directionalLockEnabled = scrollSettings.directionalLockEnabled;

    // Update the layer size to the specified content size (if needed).
    if (greaterThanSignificantZero(scrollSettings.contentSize.x)) {
      layerSize.x = scrollSettings.contentSize.x;
    }

    if (greaterThanSignificantZero(scrollSettings.contentSize.y)) {
      layerSize.y = scrollSettings.contentSize.y;
    }

    // Update the container size to account for page padding (if needed).
    if (scrollXStyle == ScrollStylePaged) {
      if (greaterThanSignificantZero(scrollSettings.pageSize.x)) {
        pageSize.x = scrollSettings.pageSize.x;
        containerSize.x = scrollSettings.pageSize.x;
      }

      if (scrollSettings.pagePadding.x > 0.0f) {
        containerSize.x += (scrollSettings.pagePadding.x * 2.0);
      }
    }

    if (scrollYStyle == ScrollStylePaged) {
      if (greaterThanSignificantZero(scrollSettings.pageSize.y)) {
        pageSize.y = scrollSettings.pageSize.y;
        containerSize.y = scrollSettings.pageSize.y;
      }

      if (scrollSettings.pagePadding.y > 0.0f) {
        containerSize.y += (scrollSettings.pagePadding.y * 2.0);
      }
    }

    const bool isJumpingX = scrollSettings.jumpX;
    const bool isJumpingY = scrollSettings.jumpY;
    const bool isJumping = (isJumpingX || isJumpingY);
    const FloatVec2 jumpPosition = {
        scrollSettings.jumpPositionX, scrollSettings.jumpPositionY};

    const TouchesState previousTouchesState = state->touchesState;
    TouchesState currentTouchesState = TOUCHES_NONE;

    FloatVec2 position = state->position;
    FloatVec2 velocity = state->velocity;

    LockedDirection lockedDirection = state->lockedDirection;

    int currentPageX = state->currentPageX;
    int currentPageY = state->currentPageY;

    FloatVec2 jumpOffsetRemaining = state->jumpOffsetRemaining;

    // If we're on the initial frame, highjack the layer position and set it to
    // the beginning of the scroll view. If we're on the second frame, we need
    // to also relayout based on any layers laid out by layout.
    if (frameNumber <= 2) {
      // Note that we do not need to factor in anchor as regardless of anchor,
      // zero is the start for whatever direction it is in.
      position = FloatVec2Zero;
    }

    // Convert to (0.0, 0.0) anchor point.
    position = {
        position.x -
            ((layerSize.x * anchorPoint.x) - (containerSize.x * anchorPoint.x)),
        position.y -
            ((layerSize.y * anchorPoint.y) - (containerSize.y * anchorPoint.y)),
    };

    FloatVec2 currentTouchLocation = FloatVec2Zero;
    FloatVec2 delta = FloatVec2Zero;

    if (numberOfTouches > 0) {
      currentTouchLocation = Centroid(touches);

      if (previousNumberOfTouches > 0) {
        delta = currentTouchLocation - state->touchLocation();
        velocity = delta / dt;
      }
    } else if (previousNumberOfTouches > 0) {
      // If we no longer have touches, but we did have touches, then this is
      // the first frame after the touch was released. We want to calculate
      // the scroll momentum using several previous touches to avoid getting
      // zero momentum if we had the last two touches at the final location.
      velocity = state->velocityForPreviousTouchLocations(dt);
    }

    FloatVec2 previousTouchInitialPosition = state->touchInitialPosition;
    switch (previousTouchesState) {
      case TOUCHES_NONE: {
        if (numberOfTouches > 0) {
          currentTouchesState = TOUCHES_BEGAN;
          state->touchInitialPosition = currentTouchLocation;
          state->clearTouchLocation();
          state->setTouchLocation(currentTouchLocation);
          velocity = FloatVec2Zero;
          jumpOffsetRemaining = FloatVec2Zero;

          // We only reset direction locking if we have no rubberbanding left to
          // do.
          if (!state->isRubberBanding) {
            lockedDirection = LockedDirectionNone;
          }
        }
        break;
      }
      case TOUCHES_BEGAN:
      case TOUCHES_MOVED: {
        if ((previousNumberOfTouches > 0) && (numberOfTouches > 0)) {
          state->setTouchLocation(currentTouchLocation);

          if ((previousTouchesState == TOUCHES_BEGAN) ||
              (previousTouchesState == TOUCHES_MOVED)) {
            currentTouchesState = TOUCHES_MOVED;
          }
        } else if (numberOfTouches == 0) {
          currentTouchesState = TOUCHES_ENDED;
        }
        break;
      }
      case TOUCHES_ENDED: {
        if (numberOfTouches > 0) {
          currentTouchesState = TOUCHES_NONE;
          state->setTouchLocation(currentTouchLocation);
          velocity = FloatVec2Zero;
        } else {
          currentTouchesState = TOUCHES_NONE;
          state->touchTimestamp = time;
          state->changedPage = false;
        }
        break;
      }
    }

    // Direction Locking
    if (directionalLockEnabled && (currentTouchesState == TOUCHES_MOVED)) {
      if (lockedDirection == LockedDirectionNone) {
        // We only really consider deltas of more than 8.0 to determine
        // direction locking, since deltas less than that aren't very accurate
        // for determining the scroll direction.
        const FloatVec2 absoluteDelta =
            (previousTouchInitialPosition - currentTouchLocation);
        if ((fabs(absoluteDelta.x) > 8.0) || (fabs(absoluteDelta.y) > 8.0)) {
          if (fabs(absoluteDelta.x) > fabs(absoluteDelta.y)) {
            lockedDirection = LockedDirectionHorizontal;
          } else {
            lockedDirection = LockedDirectionVertical;
          }
        } else {
          delta = FloatVec2Zero;
          velocity = FloatVec2Zero;
        }
      }
    }

    // We only account for paging when there aren't any touches, since paging
    // requires free scrolling during drags.
    const bool pagingEnabledX = (scrollXStyle == ScrollStylePaged);
    const bool pagingEnabledY = (scrollYStyle == ScrollStylePaged);
    const bool considerPagingForScrollBoundariesX =
        (pagingEnabledX && (currentTouchesState == TOUCHES_NONE));
    const bool considerPagingForScrollBoundariesY =
        (pagingEnabledY && (currentTouchesState == TOUCHES_NONE));

    FloatVec4 scrollBoundaries = scroll_boundaries(
        layerSize,
        pageSize,
        containerSize,
        originalContainerSize,
        anchorPoint,
        position,
        velocity,
        dt,
        considerPagingForScrollBoundariesX,
        considerPagingForScrollBoundariesY,
        scrollSettings.pagePadding,
        edgePadding,
        currentPageX,
        currentPageY,
        state->changedPage);
    bool isRubberBandingLeft = false;
    bool isRubberBandingRight = false;
    bool isRubberBandingTop = false;
    bool isRubberBandingBottom = false;

    // We set the target scroll boundary to how much we've overscrolled past any
    // edges on the scroll boundaries. We use this to compute the rubberbanding
    // on the edges (when needed).
    FloatVec2 targetScrollBoundary = FloatVec2Zero;

    if (((scrollXStyle != ScrollStyleNone) &&
         (lockedDirection != LockedDirectionVertical)) ||
        (state->isRubberBanding && numberOfTouches == 0)) {
      // Left
      if ((position.x > scrollBoundaries.x) &&
          (fabs(position.x - scrollBoundaries.x) > kScrollPatchTolerance)) {
        delta.x = (delta.x * kRubberBandConstant * containerSize.x) /
            (delta.x * kRubberBandConstant + containerSize.x);
        if (isnan(delta.x)) {
          delta.x = 0.0f;
        }
        isRubberBandingLeft = true;
        targetScrollBoundary.x = (scrollBoundaries.x - position.x);
      }
      // Right
      if ((position.x + containerSize.x < scrollBoundaries.z) &&
          (fabs(position.x + containerSize.x - scrollBoundaries.z) >
           kScrollPatchTolerance)) {
        delta.x = (delta.x * kRubberBandConstant * containerSize.x) /
            (delta.x * kRubberBandConstant + containerSize.x);
        if (isnan(delta.x)) {
          delta.x = 0.0f;
        }
        isRubberBandingRight = true;
        targetScrollBoundary.x =
            (scrollBoundaries.z - containerSize.x - position.x);
      }
    } else {
      delta.x = 0.0f;
      velocity.x = 0.0f;
    }

    if (((scrollYStyle != ScrollStyleNone) &&
         (lockedDirection != LockedDirectionHorizontal)) ||
        (state->isRubberBanding && numberOfTouches == 0)) {
      // Top
      if ((position.y > scrollBoundaries.y) &&
          (fabs(position.y - scrollBoundaries.y) > kScrollPatchTolerance)) {
        delta.y = (delta.y * kRubberBandConstant * containerSize.y) /
            (delta.y * kRubberBandConstant + containerSize.y);
        if (isnan(delta.y)) {
          delta.y = 0.0f;
        }
        isRubberBandingTop = true;
        targetScrollBoundary.y = (scrollBoundaries.y - position.y);
      }
      // Bottom
      if ((position.y + containerSize.y < scrollBoundaries.w) &&
          (fabs(position.y + containerSize.y - scrollBoundaries.w) >
           kScrollPatchTolerance)) {
        delta.y = (delta.y * kRubberBandConstant * containerSize.y) /
            (delta.y * kRubberBandConstant + containerSize.y);
        if (isnan(delta.y)) {
          delta.y = 0.0f;
        }
        isRubberBandingBottom = true;
        targetScrollBoundary.y =
            (scrollBoundaries.w - containerSize.y - position.y);
      }
    } else {
      delta.y = 0.0f;
      velocity.y = 0.0f;
    }

    const bool isRubberBanding =
        (isRubberBandingLeft || isRubberBandingRight || isRubberBandingTop ||
         isRubberBandingBottom);

    /**
     If we're jumping, set the position to the jump target.
     If there's no touches and we have some velocity left to decay, or
     rubberbanding to... rubberband, then scroll. Otherwise add the delta of the
     scroll dragged.
     */
    if (isJumping) {
      FloatVec2 jumpOffset = FloatVec2Zero;

      state->startingJumpPosition = position;

      if (isJumpingX) {
        const JumpStyle jumpStyleX = scrollSettings.jumpStyleX;
        if (jumpStyleX == JumpStyle::JumpStyleInstant) {
          // If it's instant, the jump position is in the layer's anchor point
          // coordinate space, so convert the supplied jump position back to a
          // (0.0, 0.0) anchor point and set the position directly (it'll be
          // converted to the layer's anchor point below).
          position.x = jumpPosition.x -
              ((layerSize.x * anchorPoint.x) -
               (containerSize.x * anchorPoint.x));
        } else {
          // If the jump is animated we first convert the current position to
          // the layer's anchor point coordinate space, and then determine how
          // much we need to scroll the layer to reach the supplied jump
          // position.
          const float adjustedPositionX = position.x +
              ((layerSize.x * anchorPoint.x) -
               (containerSize.x * anchorPoint.x));
          jumpOffset.x = (jumpPosition.x - adjustedPositionX);
          jumpOffsetRemaining.x = jumpOffset.x;
        }
      }

      if (isJumpingY) {
        const JumpStyle jumpStyleY = scrollSettings.jumpStyleY;
        if (jumpStyleY == JumpStyle::JumpStyleInstant) {
          // If it's instant, the jump position is in the layer's anchor point
          // coordinate space, so convert the supplied jump position back to a
          // (0.0, 0.0) anchor point and set the position directly (it'll be
          // converted to the layer's anchor point below).
          position.y = jumpPosition.y -
              ((layerSize.y * anchorPoint.y) -
               (containerSize.y * anchorPoint.y));
        } else {
          // If the jump is animated we first convert the current position to
          // the layer's anchor point coordinate space, and then determine how
          // much we need to scroll the layer to reach the supplied jump
          // position.
          const float adjustedPositionY = position.y +
              ((layerSize.y * anchorPoint.y) -
               (containerSize.y * anchorPoint.y));
          jumpOffset.y = (jumpPosition.y - adjustedPositionY);
          jumpOffsetRemaining.y = jumpOffset.y;
        }
      }

      currentPageX = roundf(fabs(position.x) / containerSize.x);
      currentPageY = roundf(fabs(position.y) / containerSize.y);

      // Reset touches state.
      delta = FloatVec2Zero;
      velocity = FloatVec2Zero;
      lockedDirection = LockedDirectionNone;
      state->touchTimestamp = time;
      state->touchesState = TOUCHES_NONE;
      state->changedPage = false;
      state->jumpOffset = jumpOffset;
    } else if (scrollVec2IsNonZero(jumpOffsetRemaining)) {
      // We animate the jump by translating by a given amount per frame that
      // equates to an animation that takes 0.5s.
      FloatVec2 jumpOffsetDelta = {
          state->jumpOffset.x / (kJumpAnimationDuration / dt),
          state->jumpOffset.y / (kJumpAnimationDuration / dt),
      };

      // Constrain the remaining jump x and y to zero, such that we don't
      // continue animating the jump until infinity.
      if ((fabs(jumpOffsetRemaining.x) - fabs(jumpOffsetDelta.x)) < 0.0f) {
        jumpOffsetDelta.x = jumpOffsetRemaining.x;
      }

      if ((fabs(jumpOffsetRemaining.y) - fabs(jumpOffsetDelta.y)) < 0.0f) {
        jumpOffsetDelta.y = jumpOffsetRemaining.y;
      }

      jumpOffsetRemaining -= jumpOffsetDelta;

      // Only modify the position if we need to (i.e. the percent to scroll move
      // isn't 1).
      const float percentX =
          ((state->jumpOffset.x - jumpOffsetRemaining.x) / state->jumpOffset.x);
      if (!isnan(percentX) && !isinf(percentX)) {
        position.x = easeSinusoidalInOut(
            state->startingJumpPosition.x,
            state->startingJumpPosition.x + state->jumpOffset.x,
            percentX);
      }

      const float percentY =
          ((state->jumpOffset.y - jumpOffsetRemaining.y) / state->jumpOffset.y);
      if (!isnan(percentY) && !isinf(percentY)) {
        position.y = easeSinusoidalInOut(
            state->startingJumpPosition.y,
            state->startingJumpPosition.y + state->jumpOffset.y,
            percentY);
      }

      // If animation is stable:
      // snap the value to the target value so we aren't off by the threshold,
      // which can be seen when the value is used downstream.
      if (!scrollVec2IsNonZero(jumpOffsetRemaining)) {
        position.x = state->startingJumpPosition.x + state->jumpOffset.x;
        position.y = state->startingJumpPosition.y + state->jumpOffset.y;
      }

      // Reset touches state.
      delta = FloatVec2Zero;
      velocity = FloatVec2Zero;
      lockedDirection = LockedDirectionNone;
      state->touchTimestamp = time;
      state->touchesState = TOUCHES_NONE;
      state->changedPage = false;
    } else if (
        (numberOfTouches == 0) && (currentTouchesState == TOUCHES_NONE) &&
        (scrollVec2IsNonZero(velocity) || isRubberBandingLeft ||
         isRubberBandingRight || isRubberBandingTop || isRubberBandingBottom)) {
      float vx = velocity.x;
      float vy = velocity.y;

      if (previousTouchesState == TOUCHES_ENDED) {
        state->springSolver.reset();
      }

      // If we're rubberbanding apply rubberbanding, otherwise decay the scroll
      // view's velocity as it scrolls each frame and update the position
      // accordingly.
      if (isRubberBandingLeft) {
        position.x = scrollBoundaries.x -
            rubberBand(time - state->touchTimestamp,
                       dt,
                       targetScrollBoundary.x,
                       &vx,
                       &state->springSolver);
      } else if (isRubberBandingRight) {
        position.x = scrollBoundaries.z - containerSize.x -
            rubberBand(time - state->touchTimestamp,
                       dt,
                       targetScrollBoundary.x,
                       &vx,
                       &state->springSolver);
      } else {
        if (scrollXStyle != ScrollStyleNone) {
          position.x = decayScroll(
              dt,
              position.x,
              &vx,
              deceleration(scrollSettings.decelerationRate));
        }
      }

      if (isRubberBandingTop) {
        position.y = scrollBoundaries.y -
            rubberBand(time - state->touchTimestamp,
                       dt,
                       targetScrollBoundary.y,
                       &vy,
                       &state->springSolver);
      } else if (isRubberBandingBottom) {
        position.y = scrollBoundaries.w - containerSize.y -
            rubberBand(time - state->touchTimestamp,
                       dt,
                       targetScrollBoundary.y,
                       &vy,
                       &state->springSolver);
      } else {
        if (scrollYStyle != ScrollStyleNone) {
          position.y = decayScroll(
              dt,
              position.y,
              &vy,
              deceleration(scrollSettings.decelerationRate));
        }
      }

      velocity.x = vx;
      velocity.y = vy;
    } else {
      position += delta;
    }

    // Convert back to layer's anchor point.
    position = {
        position.x +
            ((layerSize.x * anchorPoint.x) - (containerSize.x * anchorPoint.x)),
        position.y +
            ((layerSize.y * anchorPoint.y) - (containerSize.y * anchorPoint.y)),
    };

    // Lastly if we have no touches, no velocity, and no jumping, round the
    // position to half pixels.
    // TODO: Support @3x devices.
    if ((numberOfTouches == 0) &&
        ((FloatsEqual(static_cast<float>(velocity.x), 0.0f) &&
          FloatsEqual(static_cast<float>(velocity.y), 0.0f)) &&
         (FloatsEqual(static_cast<float>(jumpOffsetRemaining.x), 0.0f) &&
          FloatsEqual(static_cast<float>(jumpOffsetRemaining.y), 0.0f))) &&
        !isRubberBanding) {
      position = {roundf(position.x * 2) / 2.0f, roundf(position.y * 2) / 2.0f};
    }

    state->touchesState = currentTouchesState;
    state->touches = touches;
    state->velocity = velocity;
    state->position = position;
    state->isRubberBanding = isRubberBanding;
    state->lockedDirection = lockedDirection;
    state->jumpOffsetRemaining = jumpOffsetRemaining;
    state->currentPageX = currentPageX;
    state->currentPageY = currentPageY;

    outputLoopPositionX[loopIndex] = position.x;
    outputLoopPositionY[loopIndex] = position.y;

    outputLoopPageX[loopIndex] = currentPageX;
    outputLoopPageY[loopIndex] = currentPageY;

    // Schedule for next run loop if anything still resolving.
    if (scrollVec2IsNonZero(state->velocity)
        // Has remaining jump offset
        || scrollVec2IsNonZero(state->jumpOffsetRemaining)
        // Is still rubber banding
        || state->isRubberBanding
        // Has touches
        || state->touchesState != TOUCHES_NONE
        // First two frames need to always run
        || frameNumber == 1) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::PositionX, std::move(outputLoopPositionX));
  ctx.writeLoop(Ports::PositionY, std::move(outputLoopPositionY));
  ctx.writeLoop(Ports::PageX, std::move(outputLoopPageX));
  ctx.writeLoop(Ports::PageY, std::move(outputLoopPageY));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

inline std::vector<Touch> filter_touches(
    std::vector<Touch> const& touches,
    const PatchIndexPath& layerPath,
    const FloatVec2 layerSize) {
  std::vector<Touch> filteredTouches;
  std::copy_if(
      touches.begin(),
      touches.end(),
      std::back_inserter(filteredTouches),
      [&layerPath, &layerSize](Touch touch) {
        if (!touch.doesHit(layerPath)) {
          return false;
        }

        FloatVec2 touchLocation = touch.locationInLayer(layerPath);

        touchLocation += (layerSize / 2.0f);

        return ((touchLocation.x >= 0.0f) &&
                (touchLocation.x <= layerSize.x)) &&
            ((touchLocation.y >= 0.0f) && (touchLocation.y <= layerSize.y));
      });

  return filteredTouches;
}

static inline int computeTargetPage(
    const int currentPage,
    const bool pagingEnabled,
    const int totalNumberPages,
    const bool pageChanged,
    const Float position,
    const Float velocity,
    const Float parentSize,
    const float delta) {
  const float accelerationRequiredForPageChange = 4.0f;
  int targetPage = currentPage;

  if (pagingEnabled && !pageChanged) {
    const float accelerationX = (velocity * delta);

    if (accelerationX > accelerationRequiredForPageChange) {
      // Go back one page.
      targetPage -= 1;
    } else if (accelerationX < -accelerationRequiredForPageChange) {
      // Go forwards one page.
      targetPage += 1;
    } else {
      // Go to whatever page is mostly onscreen.
      if (position < 0.0) {
        // We don't compute anything if we're shooting for the wrong direction
        // for example from page 0 to an hypothetical page -1.
        targetPage = roundf(fabs(position) / parentSize);
      }
    }

    // Constrain page number to the range of allowed pages.
    // The page number should be from 0..n, so subtract one.
    const int indexOfTotalNumberPages = totalNumberPages - 1;
    targetPage = std::min(std::max(0, targetPage), indexOfTotalNumberPages);
  }

  return targetPage;
}

inline FloatVec4 scroll_boundaries(
    const FloatVec2 layerSize,
    const FloatVec2 pageSize,
    const FloatVec2 parentLayerSize,
    FloatVec2 containerSize,
    FloatVec2 anchorPoint,
    const FloatVec2 position,
    const FloatVec2 velocity,
    const float dt,
    const bool pagingEnabledX,
    const bool pagingEnabledY,
    const FloatVec2 pagePadding,
    const FloatVec2 edgePadding,
    int& currentPageX,
    int& currentPageY,
    bool& changedPage) {
  /**
   To calculate the scroll boundaries, we need to take into account whether or
   not paging is enabled on a particular axis. If paging isn't enabled, then the
   scroll boundaries are that of the layer being contained. If paging is
   enabled, we then need to consider the velocity of the touch during paging, as
   well as the current page the scroll view is focussed on. Basically, velocity
   takes priority, and if the velocity (in this case acceleration) is sufficient
   to allow for a page change, we change pages in the direction of the
   acceleration. Otherwise, we target the page that is mostly visible onscreen.
   Lastly, this function will zero out the velocity provided if a page change
   happens as a result of it (so as to mitigate multiple page traversals).
   */

  const FloatVec2 size = max(layerSize, parentLayerSize);

  FloatVec4 scrollBoundaries = {0.0f, 0.0f, size.x, size.y};

  // Doing scroll math with non-zero anchor points just makes everything more
  // compilicated, so we only work with a (0.0, 0.0) anchor point and convert
  // everything to a (0.0, 0.0) anchor point. We still use the original anchor
  // to calculate page bounds
  FloatVec2 originalAnchor = anchorPoint;
  anchorPoint = FloatVec2Zero;

  int totalNumberPagesX = std::max(
      1,
      (int)roundf(
          (layerSize.x - edgePadding.x) / (pageSize.x + pagePadding.x)));
  int totalNumberPagesY = std::max(
      1,
      (int)roundf(
          (layerSize.y - edgePadding.y) / (pageSize.y + pagePadding.y)));

  int targetPageX = computeTargetPage(
      currentPageX,
      pagingEnabledX,
      totalNumberPagesX,
      changedPage,
      position.x,
      velocity.x,
      parentLayerSize.x,
      dt);

  int targetPageY = computeTargetPage(
      currentPageY,
      pagingEnabledY,
      totalNumberPagesY,
      changedPage,
      position.y,
      velocity.y,
      parentLayerSize.y,
      dt);

  if (!changedPage && (pagingEnabledX || pagingEnabledY)) {
    currentPageX = targetPageX;
    currentPageY = targetPageY;
    changedPage = true;
  }

  // The origin of the container at
  const FloatVec2 origin{
      (layerSize.x * anchorPoint.x) - (containerSize.x * anchorPoint.x),
      (layerSize.y * anchorPoint.y) - (containerSize.y * anchorPoint.y)};

  // Helper function to work out where we should align pages
  const auto calculateScrollBoundary = [](int targetPage,
                                          int pageCount,
                                          float layerSize,
                                          float origin,
                                          float parentSize,
                                          float containerSize,
                                          float pageSize,
                                          float pagePadding,
                                          float edgePadding,
                                          float anchor) {
    float anchorOffset =
        (containerSize - (pageSize + pagePadding * 2)) * anchor;
    float boundary = origin - (targetPage * (parentSize - pagePadding));
    if (targetPage <= 0) {
      // Left align
      boundary -= anchorOffset;
    } else if (targetPage > 0 && targetPage < pageCount) {
      // Center
      boundary +=
          -anchorOffset + ((containerSize - pageSize - edgePadding) / 2.0f);
    } else if (targetPage >= pageCount - 1) {
      // Right align
      boundary += -anchorOffset + (containerSize - (pageSize + pagePadding)) +
          pagePadding + edgePadding;
    }

    // Finally we want to ensure we don't move the layer too far that there is
    // extra space a the end
    if (pageCount > 1) {
      const float maxEdge =
          -(((pageSize * pageCount) + (pagePadding * (pageCount - 1)) +
             edgePadding) -
            containerSize);
      return std::max(boundary, maxEdge);
    } else {
      return 0.0f;
    }
  };

  if (!pagingEnabledX) {
    scrollBoundaries.x -= (layerSize.x * anchorPoint.x); // left
    scrollBoundaries.z = (scrollBoundaries.z * -1.0f) +
        (parentLayerSize.x - (layerSize.x * anchorPoint.x)) +
        parentLayerSize.x; // right
  } else {
    // The parentLayerSize includes the page padding, so we manually remove that
    // for bounds calculations.
    scrollBoundaries.x = calculateScrollBoundary(
        targetPageX,
        totalNumberPagesX,
        size.x,
        origin.x,
        parentLayerSize.x,
        containerSize.x,
        pageSize.x,
        pagePadding.x,
        edgePadding.x,
        originalAnchor.x);
    scrollBoundaries.z = (scrollBoundaries.x + parentLayerSize.x);
  }

  if (!pagingEnabledY) {
    scrollBoundaries.y -= (layerSize.y * anchorPoint.y); // top
    scrollBoundaries.w = (scrollBoundaries.w * -1.0f) +
        (parentLayerSize.y - (layerSize.y * anchorPoint.y)) +
        parentLayerSize.y; // bottom
  } else {
    scrollBoundaries.y = calculateScrollBoundary(
        targetPageY,
        totalNumberPagesY,
        size.y,
        origin.y,
        parentLayerSize.y,
        containerSize.y,
        pageSize.y,
        pagePadding.y,
        edgePadding.y,
        originalAnchor.y);
    scrollBoundaries.w = (scrollBoundaries.y + parentLayerSize.y);
  }

  // Lastly, align the scroll boundary on proper pixel boundaries.
  scrollBoundaries.x = roundf(scrollBoundaries.x * 2) / 2.0f;
  scrollBoundaries.y = roundf(scrollBoundaries.y * 2) / 2.0f;
  scrollBoundaries.z = roundf(scrollBoundaries.z * 2) / 2.0f;
  scrollBoundaries.w = roundf(scrollBoundaries.w * 2) / 2.0f;

  return scrollBoundaries;
}

Patch ScrollPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SCROLL,
      .name = "Scroll",
      .prototype = "builtin.layer.scroll",
      .inputs =
          {
              Port{
                  .name = "Content Layer",
                  .tag = Ports::LayerID,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Scroll X",
                  .tag = Ports::ScrollXStyle,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = ScrollStyleFree,
                  .editorData =
                      PortEditorData{
                          .enumOptions = ScrollStyleStrings(),
                      },
              },
              Port{
                  .name = "Scroll Y",
                  .tag = Ports::ScrollYStyle,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = ScrollStyleFree,
                  .editorData =
                      PortEditorData{
                          .enumOptions = ScrollStyleStrings(),
                      },
              },
              Port{
                  .name = "Settings",
                  .tag = Ports::ScrollSettings,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .editorData =
                      PortEditorData{
                          .doNotCopyValueAcrossDeletedConnection = true,
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "X",
                  .tag = Ports::PositionX,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0f,
              },
              Port{
                  .name = "Y",
                  .tag = Ports::PositionY,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0f,
              },
              Port{
                  .name = "Page X",
                  .tag = Ports::PageX,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Page Y",
                  .tag = Ports::PageY,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {ScrollShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
}

// Constants for scroll settings unstructured map keys
static const std::string kScrollSettingDirectionalLockEnabled =
    "DirectionalLockEnabled";
static const std::string kScrollSettingDecelerationRate = "DecelerationRate";
static const std::string kScrollSettingJumpStyleX = "JumpStyleX";
static const std::string kScrollSettingJumpStyleY = "JumpStyleY";
static const std::string kScrollSettingJumpPositionX = "JumpPositionX";
static const std::string kScrollSettingJumpPositionY = "JumpPositionY";
static const std::string kScrollSettingJumpX = "JumpX";
static const std::string kScrollSettingJumpY = "JumpY";
static const std::string kScrollSettingPagePadding = "PagePadding";
static const std::string kScrollSettingPageSize = "PageSize";
static const std::string kScrollSettingContentSize = "ContentSize";

inline struct ScrollSettings scroll_settings_from_unstructured(
    const Unstructured& data) {
  const auto& map = data.asMap();

  ScrollSettings settings;

  // DirectionalLockEnabled
  if (const auto it = map.find(kScrollSettingDirectionalLockEnabled);
      it != map.cend()) {
    settings.directionalLockEnabled = it->second.asBool();
  }
  // DecelerationRate
  if (const auto it = map.find(kScrollSettingDecelerationRate);
      it != map.cend()) {
    settings.decelerationRate = (DecelerationRate)it->second.asInteger();
  }
  // JumpStyleX
  if (const auto it = map.find(kScrollSettingJumpStyleX); it != map.cend()) {
    settings.jumpStyleX = (JumpStyle)it->second.asInteger();
  }
  // JumpStyleY
  if (const auto it = map.find(kScrollSettingJumpStyleY); it != map.cend()) {
    settings.jumpStyleY = (JumpStyle)it->second.asInteger();
  }
  // JumpPositionX
  if (const auto it = map.find(kScrollSettingJumpPositionX); it != map.cend()) {
    settings.jumpPositionX = it->second.asFloat();
  }
  // JumpPositionY
  if (const auto it = map.find(kScrollSettingJumpPositionY); it != map.cend()) {
    settings.jumpPositionY = it->second.asFloat();
  }
  // JumpX
  if (const auto it = map.find(kScrollSettingJumpX); it != map.cend()) {
    settings.jumpX = it->second.asBool();
  }
  // JumpY
  if (const auto it = map.find(kScrollSettingJumpY); it != map.cend()) {
    settings.jumpY = it->second.asBool();
  }
  // PagePadding
  if (const auto it = map.find(kScrollSettingPagePadding); it != map.cend()) {
    settings.pagePadding = (FloatVec2)it->second;
  }
  // PageSize
  if (const auto it = map.find(kScrollSettingPageSize); it != map.cend()) {
    settings.pageSize = (FloatVec2)it->second;
  }
  // ContentSize
  if (const auto it = map.find(kScrollSettingContentSize); it != map.cend()) {
    settings.contentSize = (FloatVec2)it->second;
  }
  return settings;
}

void ScrollSettingsPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopDirectionLocking = ctx.readLoop(Ports::DirectionLocking);
  const Loop& inputLoopDecelerationRate = ctx.readLoop(Ports::DecelerationRate);
  const Loop& inputLoopJumpStyleX = ctx.readLoop(Ports::JumpStyleX);
  const Loop& inputLoopJumpStyleY = ctx.readLoop(Ports::JumpStyleY);
  const Loop& inputLoopJumpPositionX = ctx.readLoop(Ports::JumpPositionX);
  const Loop& inputLoopJumpPositionY = ctx.readLoop(Ports::JumpPositionY);
  const Loop& inputLoopJumpX = ctx.readLoop(Ports::JumpX);
  const Loop& inputLoopJumpY = ctx.readLoop(Ports::JumpY);
  const Loop& inputLoopPagePadding = ctx.readLoop(Ports::PagePadding);
  const Loop& inputLoopPageSize = ctx.readLoop(Ports::PageSize);
  const Loop& inputLoopContentSize = ctx.readLoop(Ports::ContentSize);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    Unstructured::Map scrollSettingsMap = {
        {kScrollSettingDirectionalLockEnabled,
         Unstructured(valueAtLoopIndex(inputLoopDirectionLocking, loopIndex))},
        {kScrollSettingDecelerationRate,
         Unstructured(valueAtLoopIndex(inputLoopDecelerationRate, loopIndex))},
        {kScrollSettingJumpStyleX,
         Unstructured(valueAtLoopIndex(inputLoopJumpStyleX, loopIndex))},
        {kScrollSettingJumpStyleY,
         Unstructured(valueAtLoopIndex(inputLoopJumpStyleY, loopIndex))},
        {kScrollSettingJumpPositionX,
         Unstructured(valueAtLoopIndex(inputLoopJumpPositionX, loopIndex))},
        {kScrollSettingJumpPositionY,
         Unstructured(valueAtLoopIndex(inputLoopJumpPositionY, loopIndex))},
        {kScrollSettingJumpX,
         Unstructured(valueAtLoopIndex(inputLoopJumpX, loopIndex))},
        {kScrollSettingJumpY,
         Unstructured(valueAtLoopIndex(inputLoopJumpY, loopIndex))},
        {kScrollSettingPagePadding,
         Unstructured(valueAtLoopIndex(inputLoopPagePadding, loopIndex))},
        {kScrollSettingPageSize,
         Unstructured(valueAtLoopIndex(inputLoopPageSize, loopIndex))},
        {kScrollSettingContentSize,
         Unstructured(valueAtLoopIndex(inputLoopContentSize, loopIndex))},
    };

    outputLoop.emplace_back(Value(std::move(scrollSettingsMap)));
  }

  ctx.writeLoop(Ports::ScrollSettings, std::move(outputLoop));
}

Patch ScrollSettingsPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SCROLL_SETTINGS,
      .name = "Scroll Settings",
      .prototype = "builtin.layer.scroll.settings",
      .inputs =
          {
              Port{
                  .name = "Content Size",
                  .tag = Ports::ContentSize,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
              },
              Port{
                  .name = "Direction Locking",
                  .tag = Ports::DirectionLocking,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Page Size",
                  .tag = Ports::PageSize,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
              },
              Port{
                  .name = "Page Padding",
                  .tag = Ports::PagePadding,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
              },
              Port{
                  .name = "Jump Style X",
                  .tag = Ports::JumpStyleX,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)JumpStyle::JumpStyleInstant,
                  .editorData =
                      PortEditorData{
                          .enumOptions = JumpTypeStrings(),
                      },
              },
              Port{
                  .name = "Jump to X",
                  .tag = Ports::JumpX,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
              },
              Port{
                  .name = "Jump Position X",
                  .tag = Ports::JumpPositionX,
                  .typeInfo = {Type::FLOAT},
              },
              Port{
                  .name = "Jump Style Y",
                  .tag = Ports::JumpStyleY,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)JumpStyle::JumpStyleInstant,
                  .editorData =
                      PortEditorData{
                          .enumOptions = JumpTypeStrings(),
                      },
              },
              Port{
                  .name = "Jump to Y",
                  .tag = Ports::JumpY,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
              },
              Port{
                  .name = "Jump Position Y",
                  .tag = Ports::JumpPositionY,
                  .typeInfo = {Type::FLOAT},
              },
              Port{
                  .name = "Deceleration Rate",
                  .tag = Ports::DecelerationRate,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue =
                      (Integer)DecelerationRate::DecelerationRateNormal,
                  .editorData =
                      PortEditorData{
                          .enumOptions = DecelerationRateStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::ScrollSettings,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .editorData =
                      PortEditorData{
                          .hiddenValue = true,
                      },
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .hotkeys = {ScrollSettingsShortcut},
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryInteraction,
                  },
          },
  };
}
} // namespace diamond::engine
