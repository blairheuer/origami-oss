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

#include "ImageInfoPatch.h"

#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void ImageInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopImage = ctx.readLoop(Ports::ImageID);

  Loop outputLoopSize;
  outputLoopSize.reserve(inputLoopCount);
  Loop outputLoopScale;
  outputLoopScale.reserve(inputLoopCount);
  Loop outputLoopName;
  outputLoopName.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Value& imgIdVal = valueAtLoopIndex(inputLoopImage, loopIndex);
    const auto& resource = ctx.getResource(imgIdVal);

    if (resourceIsImage(resource)) {
      const auto image = resourceAsImage(resource);
      const Float scale = image->scale();

      // Return the point size of the image and the scale
      outputLoopSize.emplace_back(
          (FloatVec2){image->width() / scale, image->height() / scale});
      outputLoopScale.emplace_back(scale);
      outputLoopName.emplace_back(image->name());
    } else {
      outputLoopSize.emplace_back(FloatVec2Zero);
      outputLoopScale.emplace_back(1.);
      outputLoopName.emplace_back("");
    }
  }

  ctx.writeLoop(Ports::Size, std::move(outputLoopSize));
  ctx.writeLoop(Ports::Scale, std::move(outputLoopScale));
  ctx.writeLoop(Ports::Name, std::move(outputLoopName));
}

Patch ImageInfoPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::IMAGE_INFO,
      .name = "Image Info",
      .prototype = "builtin.layer.imageInfo",
      .inputs =
          {
              // This port is for the editor to provide us with which layer to
              // hit {"id" : <ident>}
              // We would use an integer, but we don't support a 64-bit unsigned
              // integer in Value / DEValue
              Port{
                  .name = "Image",
                  .tag = ImageID,
                  .typeInfo = TypeInfo{Type::IMAGE},
                  .defaultValue = Unstructured(IDInvalid),
              },
          },
      .outputs =
          {Port{
               .name = "Size",
               .tag = Size,
               .typeInfo = {Type::VEC2, SubtypeFloat::Size},
               .defaultValue = 0,
           },
           Port{
               .name = "Scale",
               .tag = Scale,
               .typeInfo = {Type::FLOAT},
               .defaultValue = 0,
           },
           Port{
               .name = "Name",
               .tag = Name,
               .typeInfo = {Type::STRING},
               .defaultValue = "",
           }},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagImportant},
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  };
}
} // namespace diamond::engine
