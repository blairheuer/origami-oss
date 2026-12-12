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

/**
 DEControls have an iOS-like multiple target-action API. These are the control events we've used so far.
 See DEControl and DEButton for usage.

 This API works nicely for buttons and such until keyboard control comes along (something iOS doesn't have).
 So DEControlEventKeyDown is a bit of a hack b/c it assumes a single key (e.g. spacebar for buttons) will suffice.
 */
typedef NS_OPTIONS(NSUInteger, DEControlEvents) {
  DEControlEventMouseDown = 1 << 0,
  DEControlEventMouseUpInside = 1 << 1, // Typically buttons should be selected in response to this event
  DEControlEventMouseUpOutside = 1 << 2,
  DEControlEventKeyDown = 1 << 3,
  DEControlEventKeyUp = 1 << 4,
  DEControlEventValueChanged = 1 << 5, // Sliders, anchor views
};
