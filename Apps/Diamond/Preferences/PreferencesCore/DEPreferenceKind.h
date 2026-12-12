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

#import <TargetConditionals.h>

/// Defines the kind of preference so we can treat them differently in the app.
typedef NS_ENUM(NSUInteger, DEPreferenceKind) {
  /// This is the default kind and really has nothing special associated with it.
  DEPreferenceKindSetting,
  /// Experiments are meant to be short-lived and you can reset them all to defaults.
  DEPreferenceKindExperiment,
  /// State is meant to be used in the app to store, well, state and it is not something
  /// we should expose to users to modify directly
  DEPreferenceKindState,
};
