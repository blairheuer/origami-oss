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

#include "DeviceOrientationPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void DeviceOrientationPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const auto& inputLoopDefaultInterfaceOrientation =
      ctx.readLoop(Ports::DefaultInterfaceOrientation);
  const auto& inputLoopPortrait = ctx.readLoop(Ports::Portrait);
  const auto& inputLoopLandscapeRight = ctx.readLoop(Ports::LandscapeRight);
  const auto& inputLoopLandscapeLeft = ctx.readLoop(Ports::LandscapeLeft);
  const auto& inputLoopPortraitUpsideDown =
      ctx.readLoop(Ports::PortraitUpsideDown);

  // The last instance of this to run takes precendence, so if this is looped,
  // we only care about the last loop index. So just always set with the last
  // loop index and ignore anything else.
  const LoopIndex loopIndex = inputLoopCount - 1;

  const InterfaceOrientationMask supportedInterfaceOrientations =
      InterfaceOrientationMask(
          (valueAtLoopIndex(inputLoopPortrait, loopIndex)
               ? to_underlying(InterfaceOrientationMask::InterfacePortraitMask)
               : 0) |
          (valueAtLoopIndex(inputLoopLandscapeRight, loopIndex)
               ? to_underlying(
                     InterfaceOrientationMask::InterfaceLandscapeRightMask)
               : 0) |
          (valueAtLoopIndex(inputLoopLandscapeLeft, loopIndex)
               ? to_underlying(
                     InterfaceOrientationMask::InterfaceLandscapeLeftMask)
               : 0) |
          (valueAtLoopIndex(inputLoopPortraitUpsideDown, loopIndex)
               ? to_underlying(
                     InterfaceOrientationMask::InterfacePortraitUpsideDownMask)
               : 0));

  const InterfaceOrientation defaultInterfaceOrientation =
      InterfaceOrientation(Integer(
          valueAtLoopIndex(inputLoopDefaultInterfaceOrientation, loopIndex)));

  ctx.setInterfaceOrientationInfo(
      defaultInterfaceOrientation, supportedInterfaceOrientations);
}

Patch DeviceOrientationPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DEVICE_ORIENTATION,
      .name = "Interface Orientation",
      .prototype = "builtin.deviceOrientation",
      .inputs =
          {
              Port{
                  .name = "Start In",
                  .tag = Ports::DefaultInterfaceOrientation,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue =
                      to_underlying(InterfaceOrientation::InterfacePortrait),
                  .editorData =
                      PortEditorData{
                          .enumOptions = interfaceOrientationNames(),
                      },
              },
              Port{
                  .name = "Portrait",
                  .tag = Ports::Portrait,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Landscape Left",
                  .tag = Ports::LandscapeLeft,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Landscape Right",
                  .tag = Ports::LandscapeRight,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Upside Down",
                  .tag = Ports::PortraitUpsideDown,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
};
} // namespace diamond::engine
