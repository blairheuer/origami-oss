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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

/*
 This is a convenience for being able to read out of two dictionaries but pretending that it is one dictionary.
 This should be very sparingly used, because it has some flaws:
 - The "count" might be too large if the same key is in first and second.
 - Enumerating keys / values might go over duplicate keys twice.

 TODO: Delete this whole class
 This class is a shim we will use until we move off of the NSDictionary API. Then it is probably best to delete
 this class.
 */
@interface DTemporaryCombinedDictionary : NSDictionary

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)combineFirstDictionary:(NSDictionary *)firstDictionary
                      secondDictionary:(NSDictionary *)secondDictionary;

@end
