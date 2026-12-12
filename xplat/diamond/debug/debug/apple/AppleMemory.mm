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

#if __APPLE__

#include "AppleMemory.h"

#import <Foundation/Foundation.h>
#import <mach/mach.h>

namespace diamond::debug {

MemoryInfo memorySnapshot(void) {
  task_vm_info_data_t info = {};
  mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
  if (task_info(
          mach_task_self(),
          TASK_VM_INFO,
          reinterpret_cast<task_info_t>(&info),
          &count) != KERN_SUCCESS) {
    return {.used = 0, .total = 0};
  }
  const uint64_t used = info.phys_footprint;
  const uint64_t total = info.limit_bytes_remaining > 0
      ? used + info.limit_bytes_remaining
      : [NSProcessInfo processInfo].physicalMemory;
  return {.used = used, .total = total};
}

} // namespace diamond::debug

#endif
