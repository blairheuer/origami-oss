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

namespace diamond {
/****************************************************************************************************
 * NOTE: You must bump this version number if you change anything in any wire
 * API to make sure that * the editor and viewers can know whether they can talk
 * to each other.
 ****************************************************************************************************/

// * 134 => 135: Start of changes to remove legacy instance identifier in favor
// of PatchIndexPath and remove all other deprecated items in flatbuffers.
// * 135 => 136: End of changes to remove legacy instance identifier in favor of
// PatchIndexPath and remove all other deprecated items in flatbuffers.
// * 136 => 137: Addition of the RenderLayerType::IMAGE for image layers, so
// newer clients will send unknown layers to older clients.
// * 137 => 138: Fixing type of latitude and longitude in LocationInfo to be
// double instead of float.
// * 138 => 139: Bump because we changed the order of fields in
// ObserveExecutionResponse, not thinking that this ever went across the wire,
// but it does when mirroring.
// * 139 => 140: Adding support for Lottie animations.
// * 140 => 141: Adding support for
// WireRendererRequestType::GET_NEEDS_MOTION_DATA.
// * 141 => 142: Extend support for
// WireRendererRequestType::GET_MOTION_DATA_INFO to return needsDeviceMotionData
// and needsHeadphoneMotionData in the response.
// * 142 => 143: Changed scale from Float to FloatVec3.
// * 143 => 144: Changed format of DataChannel requests.
// * 144 => 145: Changed order and types of AudioStreamingFormat.
// * 145 => 146: Added support for mirroring on HN as well.
// * 146 => 147: Added masked layer property to RenderLayer.
// * 147 => 148: Changed color type from FloatVec4 to GradientColor.
// * 148 => 149: Removed Spark.

const long WireAPIVersion = 149;
} // namespace diamond
