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

#import <EditorLib/DEPatchUpgradeOperation.h>

/**
 This operation upgrades the scroll settings patch to fix the ordering of the enum for Jump Style. It used to be [Instant, Animated], but now its [Animated, Instant].
 */
D_FINAL_CLASS
@interface DEPatchUpgradeScrollSettingsJumpStyleOperation : DEPatchUpgradeOperation

@end
